#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
第四步修复版：先克隆 llama.cpp，再检查模型路径
"""

import os
import glob

print("="*70)
print("第四步修复：克隆 llama.cpp 并查找模型")
print("="*70)

# 1. 克隆 llama.cpp
print("\n1. 克隆 llama.cpp...")
%cd /content
!rm -rf llama.cpp  # 删除旧的（如果有）
!git clone --depth 1 https://github.com/ggerganov/llama.cpp.git

if os.path.exists("llama.cpp"):
    print("✅ llama.cpp 克隆成功")
    %cd llama.cpp
else:
    print("❌ 克隆失败")
    raise Exception("无法克隆 llama.cpp")

# 2. 安装依赖
print("\n2. 安装依赖...")
!pip install -q -r requirements.txt
!pip install -q gguf

# 3. 查找模型（尝试多个可能的路径）
print("\n3. 查找模型...")

possible_paths = [
    "/content/drive/MyDrive/voice_assistant/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged",
    "/content/drive/MyDrive/voice_assistant/models/qwen_finetuned_v3",
    "/content/drive/MyDrive/models/qwen_finetuned_v3",
    "/content/v3_model",
    "/content/model",
]

model_path = None
for path in possible_paths:
    print(f"   检查: {path}")
    if os.path.exists(path):
        print(f"   ✅ 找到!")
        model_path = path
        break

if not model_path:
    print("\n❌ 未找到模型，列出 MyDrive 内容:")
    mydrive = "/content/drive/MyDrive"
    if os.path.exists(mydrive):
        for item in os.listdir(mydrive):
            print(f"   - {item}")
    raise FileNotFoundError("模型未找到，请检查上传路径")

print(f"\n✅ 使用模型路径: {model_path}")
print(f"模型内容:")
for f in os.listdir(model_path):
    print(f"  - {f}")

# 4. 创建输出目录
output_dir = "/content/gguf_models"
os.makedirs(output_dir, exist_ok=True)
print(f"\n4. 输出目录: {output_dir}")

# 5. 转换
print("\n5. 开始转换...")
formats = [
    ("q8_0", "voice_assistant_v3_q8.gguf"),
    ("f16", "voice_assistant_v3_f16.gguf"),
]

for quant, filename in formats:
    print(f"\n{'='*70}")
    print(f"转换: {quant}")
    print(f"{'='*70}")
    
    output_file = f"{output_dir}/{filename}"
    !python convert_hf_to_gguf.py '{model_path}' --outfile '{output_file}' --outtype {quant}
    
    if os.path.exists(output_file):
        size_mb = os.path.getsize(output_file) / (1024 * 1024)
        print(f"✅ 成功: {size_mb:.1f} MB")
    else:
        print(f"❌ 失败")

# 6. 结果
print("\n" + "="*70)
print("转换完成")
print("="*70)
for f in os.listdir(output_dir):
    if f.endswith('.gguf'):
        path = os.path.join(output_dir, f)
        size_mb = os.path.getsize(path) / (1024 * 1024)
        print(f"✅ {f}: {size_mb:.1f} MB")
