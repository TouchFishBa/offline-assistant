#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
修复 Colab 转换 - 使用新支持的格式
"""

import os

print("="*70)
print("修复转换 - 使用新版 llama.cpp 支持的格式")
print("="*70)

# 切换到 llama.cpp 目录
%cd /content/llama.cpp

# 安装依赖
!pip install -q -r requirements.txt
!pip install -q gguf

# 模型路径
model_path = "/content/drive/MyDrive/voice_assistant/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
output_dir = "/content/gguf_models"
!mkdir -p {output_dir}

# 新版支持的格式
quantizations = [
    ("q8_0", "voice_assistant_v3_q8.gguf"),  # 8-bit 量化（推荐）
    ("f16", "voice_assistant_v3_f16.gguf"),   # 半精度（无压缩）
    ("f32", "voice_assistant_v3_f32.gguf"),   # 全精度（无压缩）
]

print("\n开始转换...")
for quant, filename in quantizations:
    output_path = f"{output_dir}/{filename}"
    print(f"\n转换: {quant} -> {filename}")
    
    cmd = f"python convert_hf_to_gguf.py '{model_path}' --outfile '{output_path}' --outtype {quant}"
    print(f"命令: {cmd}")
    
    result = os.system(cmd)
    
    if os.path.exists(output_path):
        size_mb = os.path.getsize(output_path) / (1024 * 1024)
        print(f"✅ 成功: {size_mb:.1f} MB")
    else:
        print(f"❌ 失败")

print("\n" + "="*70)
print("转换完成")
print("="*70)

# 列出结果
print(f"\n生成的文件:")
for f in os.listdir(output_dir):
    if f.endswith('.gguf'):
        path = os.path.join(output_dir, f)
        size_mb = os.path.getsize(path) / (1024 * 1024)
        print(f"  - {f}: {size_mb:.1f} MB")
