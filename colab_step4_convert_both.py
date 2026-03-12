#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
第四步：转换模型为 GGUF 格式（q8_0 + f16）
"""

import os

print("="*70)
print("第四步：转换模型为 GGUF 格式")
print("="*70)

# 1. 确保在 llama.cpp 目录
%cd /content/llama.cpp

# 2. 模型路径（从 Google Drive）
model_path = "/content/drive/MyDrive/voice_assistant/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"

# 3. 检查模型是否存在
print(f"\n检查模型路径: {model_path}")
if os.path.exists(model_path):
    print(f"✅ 模型存在")
    print(f"模型文件:")
    for f in os.listdir(model_path):
        print(f"  - {f}")
else:
    print(f"❌ 模型不存在，请检查上传路径")
    exit(1)

# 4. 创建输出目录
output_dir = "/content/gguf_models"
os.makedirs(output_dir, exist_ok=True)
print(f"\n输出目录: {output_dir}")

# 5. 转换两种格式
quantizations = [
    ("q8_0", "voice_assistant_v3_q8.gguf"),   # 8-bit 量化（推荐，平衡大小）
    ("f16", "voice_assistant_v3_f16.gguf"),   # 半精度（无损，文件较大）
]

print("\n开始转换...")
for quant, filename in quantizations:
    output_path = os.path.join(output_dir, filename)
    print(f"\n{'='*70}")
    print(f"转换: {quant} -> {filename}")
    print(f"{'='*70}")
    
    cmd = f"python convert_hf_to_gguf.py '{model_path}' --outfile '{output_path}' --outtype {quant}"
    print(f"执行: {cmd}\n")
    
    # 执行转换
    result = os.system(cmd)
    
    # 检查结果
    if os.path.exists(output_path):
        size_mb = os.path.getsize(output_path) / (1024 * 1024)
        print(f"\n✅ 转换成功: {size_mb:.1f} MB")
    else:
        print(f"\n❌ 转换失败")

# 6. 显示结果
print("\n" + "="*70)
print("转换完成")
print("="*70)

print(f"\n生成的文件:")
for f in os.listdir(output_dir):
    if f.endswith('.gguf'):
        path = os.path.join(output_dir, f)
        size_mb = os.path.getsize(path) / (1024 * 1024)
        print(f"  ✅ {f}: {size_mb:.1f} MB")

print("\n下一步：下载 GGUF 文件到本地")
print("\n推荐使用手机端:")
print("  - voice_assistant_v3_q8.gguf: 平衡大小和质量 ⭐推荐")
print("  - voice_assistant_v3_f16.gguf: 无损质量，文件较大")
