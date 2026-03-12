#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
检查 Colab 中的文件是否存在
"""

import os

print("="*70)
print("检查 Colab 中的文件")
print("="*70)

# 检查多个可能的位置
paths_to_check = [
    "/content/gguf_models",
    "/content/llama.cpp/gguf_models",
    "/content",
]

for path in paths_to_check:
    print(f"\n检查: {path}")
    if os.path.exists(path):
        files = os.listdir(path)
        print(f"  内容: {files}")
        
        # 查找 gguf 文件
        for f in files:
            if f.endswith('.gguf'):
                full_path = os.path.join(path, f)
                size_mb = os.path.getsize(full_path) / (1024 * 1024)
                print(f"  ✅ GGUF: {f} ({size_mb:.1f} MB)")
    else:
        print(f"  ❌ 路径不存在")

# 检查 Google Drive 挂载
print(f"\n检查 Google Drive:")
drive_path = "/content/drive/MyDrive"
if os.path.exists(drive_path):
    print(f"  ✅ Drive 已挂载")
    print(f"  内容: {os.listdir(drive_path)[:10]}")  # 前10个
else:
    print(f"  ❌ Drive 未挂载")
