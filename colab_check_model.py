#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
检查模型路径并修复
"""

import os

print("="*70)
print("检查模型路径")
print("="*70)

# 检查路径
model_path = "/content/drive/MyDrive/voice_assistant/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"

print(f"\n1. 检查路径: {model_path}")
print(f"   存在: {os.path.exists(model_path)}")
print(f"   是目录: {os.path.isdir(model_path) if os.path.exists(model_path) else 'N/A'}")

# 检查父目录
parent_path = "/content/drive/MyDrive/voice_assistant/models"
print(f"\n2. 检查父目录: {parent_path}")
if os.path.exists(parent_path):
    print(f"   内容:")
    for item in os.listdir(parent_path):
        item_path = os.path.join(parent_path, item)
        is_dir = os.path.isdir(item_path)
        print(f"     - {item} {'(目录)' if is_dir else '(文件)'}")
else:
    print(f"   父目录不存在")

# 检查 Google Drive 挂载
print(f"\n3. 检查 Google Drive 挂载:")
drive_path = "/content/drive"
if os.path.exists(drive_path):
    print(f"   Drive 已挂载")
    mydrive_path = "/content/drive/MyDrive"
    if os.path.exists(mydrive_path):
        print(f"   MyDrive 存在")
    else:
        print(f"   MyDrive 不存在，尝试重新挂载...")
        from google.colab import drive
        drive.mount('/content/drive')
else:
    print(f"   Drive 未挂载，正在挂载...")
    from google.colab import drive
    drive.mount('/content/drive')

# 再次检查
print(f"\n4. 重新检查模型路径...")
if os.path.exists(model_path):
    print(f"   ✅ 模型路径现在存在")
    print(f"   内容:")
    for item in os.listdir(model_path):
        item_path = os.path.join(model_path, item)
        size = os.path.getsize(item_path) if os.path.isfile(item_path) else "DIR"
        print(f"     - {item} ({size})")
else:
    print(f"   ❌ 模型路径仍然不存在")
    print(f"\n   可能的原因:")
    print(f"   1. 模型没有上传到 Google Drive")
    print(f"   2. 上传路径不正确")
    print(f"   3. 文件夹名称不匹配")
