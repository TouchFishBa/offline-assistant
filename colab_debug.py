#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Colab 转换调试脚本 - 用于排查转换失败原因
"""

import os
import sys

# 检查模型路径
model_path = "/content/drive/MyDrive/voice_assistant/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"

print("="*70)
print("Colab 转换调试")
print("="*70)

print(f"\n1. 检查模型路径: {model_path}")
print(f"   存在: {os.path.exists(model_path)}")

if os.path.exists(model_path):
    print(f"\n2. 模型目录内容:")
    for item in os.listdir(model_path):
        item_path = os.path.join(model_path, item)
        size = os.path.getsize(item_path) if os.path.isfile(item_path) else "DIR"
        print(f"   - {item} ({size})")

# 检查转换脚本
convert_script = "convert_hf_to_gguf.py"
print(f"\n3. 检查转换脚本: {convert_script}")
print(f"   存在: {os.path.exists(convert_script)}")

# 检查输出目录
output_dir = "/content/gguf_models"
print(f"\n4. 检查输出目录: {output_dir}")
print(f"   存在: {os.path.exists(output_dir)}")
if not os.path.exists(output_dir):
    print("   创建目录...")
    os.makedirs(output_dir, exist_ok=True)

# 尝试运行转换并捕获详细错误
print(f"\n5. 尝试转换 (Q4_K_M)...")
import subprocess

cmd = [
    sys.executable,
    convert_script,
    model_path,
    "--outfile", os.path.join(output_dir, "test.gguf"),
    "--outtype", "Q4_K_M",
]

print(f"   命令: {' '.join(cmd)}")
print(f"   运行中...")

result = subprocess.run(cmd, capture_output=True, text=True)

print(f"\n   返回码: {result.returncode}")
print(f"\n   标准输出:\n{result.stdout}")
print(f"\n   错误输出:\n{result.stderr}")

print("\n" + "="*70)
print("调试完成")
print("="*70)
