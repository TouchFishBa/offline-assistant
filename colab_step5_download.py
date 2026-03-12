#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
第五步：下载 GGUF 文件到本地
"""

import os
from google.colab import files

print("="*70)
print("第五步：下载 GGUF 文件")
print("="*70)

output_dir = "/content/gguf_models"

# 检查生成的文件
print(f"\n生成的 GGUF 文件:")
gguf_files = [f for f in os.listdir(output_dir) if f.endswith('.gguf')]

if not gguf_files:
    print("❌ 没有找到 GGUF 文件")
else:
    for f in gguf_files:
        path = os.path.join(output_dir, f)
        size_mb = os.path.getsize(path) / (1024 * 1024)
        print(f"  ✅ {f}: {size_mb:.1f} MB")
    
    print(f"\n开始下载...")
    for f in gguf_files:
        filepath = os.path.join(output_dir, f)
        print(f"\n下载: {f}")
        files.download(filepath)
    
    print("\n" + "="*70)
    print("下载完成！")
    print("="*70)
    print("\n文件保存位置：")
    print("  - 浏览器默认下载文件夹（通常是'下载'文件夹）")
    print("\n建议操作：")
    print("  1. 将下载的 .gguf 文件移动到：d:\\temp\\pojie\\models\\")
    print("  2. 在 Web Demo 中使用这些模型文件")
