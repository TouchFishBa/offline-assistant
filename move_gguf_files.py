#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
移动下载的 GGUF 文件到项目目录
"""

import os
import shutil
from pathlib import Path

print("="*70)
print("移动 GGUF 文件到项目目录")
print("="*70)

# 常见的下载文件夹路径
download_paths = [
    Path.home() / "Downloads",  # Windows/Linux 默认下载
    Path.home() / "下载",       # 中文 Windows
    Path("D:/Downloads"),
    Path("C:/Users/Administrator/Downloads"),
]

# 目标目录
target_dir = Path("d:/temp/pojie/models")
target_dir.mkdir(parents=True, exist_ok=True)

print(f"\n目标目录: {target_dir}")
print(f"目标目录存在: {target_dir.exists()}")

# 查找下载的 GGUF 文件
print(f"\n查找 GGUF 文件...")
found_files = []

for download_path in download_paths:
    if download_path.exists():
        print(f"\n检查: {download_path}")
        for file in download_path.glob("*.gguf"):
            if "voice_assistant" in file.name or "v3" in file.name:
                found_files.append(file)
                print(f"  ✅ 找到: {file.name} ({file.stat().st_size / (1024*1024):.1f} MB)")

if not found_files:
    print("\n❌ 未找到 GGUF 文件")
    print("\n请手动查找下载的 .gguf 文件，通常位于:")
    print("  - Windows: C:\\Users\\你的用户名\\Downloads\\")
    print("  - 或: 浏览器设置中查看下载位置")
else:
    print(f"\n找到 {len(found_files)} 个文件")
    print(f"\n开始移动...")
    
    for file_path in found_files:
        target_file = target_dir / file_path.name
        try:
            shutil.move(str(file_path), str(target_file))
            print(f"  ✅ 已移动: {file_path.name}")
        except Exception as e:
            print(f"  ❌ 移动失败: {file_path.name} - {e}")
    
    print(f"\n" + "="*70)
    print("移动完成!")
    print("="*70)
    print(f"\n文件位置: {target_dir}")
    print(f"\n当前模型文件:")
    for f in target_dir.glob("*.gguf"):
        size_mb = f.stat().st_size / (1024 * 1024)
        print(f"  - {f.name}: {size_mb:.1f} MB")
