#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
复制 GGUF 文件到 Google Drive，方便下载
"""

import os
import shutil

print("="*70)
print("复制 GGUF 文件到 Google Drive")
print("="*70)

# 源文件目录
source_dir = "/content/gguf_models"

# 目标目录（Google Drive）
drive_dir = "/content/drive/MyDrive/voice_assistant/gguf_models"
os.makedirs(drive_dir, exist_ok=True)

print(f"\n源目录: {source_dir}")
print(f"目标目录: {drive_dir}")

# 检查源文件
if not os.path.exists(source_dir):
    print(f"\n❌ 源目录不存在")
else:
    files = os.listdir(source_dir)
    gguf_files = [f for f in files if f.endswith('.gguf')]
    
    print(f"\n找到 {len(gguf_files)} 个 GGUF 文件:")
    for f in gguf_files:
        src_path = os.path.join(source_dir, f)
        size_mb = os.path.getsize(src_path) / (1024 * 1024)
        print(f"  - {f}: {size_mb:.1f} MB")
    
    # 复制文件
    print(f"\n开始复制到 Google Drive...")
    for f in gguf_files:
        src_path = os.path.join(source_dir, f)
        dst_path = os.path.join(drive_dir, f)
        
        print(f"\n  复制: {f}")
        shutil.copy2(src_path, dst_path)
        
        if os.path.exists(dst_path):
            size_mb = os.path.getsize(dst_path) / (1024 * 1024)
            print(f"  ✅ 成功: {size_mb:.1f} MB")
        else:
            print(f"  ❌ 失败")
    
    print("\n" + "="*70)
    print("复制完成！")
    print("="*70)
    print(f"\n文件位置: {drive_dir}")
    print(f"\n下载方式:")
    print(f"  1. 打开 https://drive.google.com")
    print(f"  2. 进入 voice_assistant/ggufmodels/ 文件夹")
    print(f"  3. 右键点击文件 → 下载")
    print(f"\n或直接访问:")
    for f in gguf_files:
        print(f"  - {f}")
