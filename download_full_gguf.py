#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
下载完整的 gguf 模块文件
"""

import os
import urllib.request

# gguf 模块的基础 URL
BASE_URL = "https://raw.githubusercontent.com/ggerganov/llama.cpp/master/gguf-py/gguf"

# 需要下载的文件
files = [
    "__init__.py",
    "constants.py",
    "gguf.py",
    "gguf_reader.py",
    "gguf_writer.py",
    "lazy.py",
    "numpy.py",
    "tensor.py",
    "utility.py",
    "vocab.py",
]

# 创建 gguf 目录
gguf_dir = "gguf"
os.makedirs(gguf_dir, exist_ok=True)

print("下载 gguf 模块文件...")
print("="*60)

for filename in files:
    url = f"{BASE_URL}/{filename}"
    filepath = os.path.join(gguf_dir, filename)
    
    try:
        print(f"下载 {filename}...")
        urllib.request.urlretrieve(url, filepath)
        print(f"  ✓ 完成")
    except Exception as e:
        print(f"  ✗ 失败: {e}")

print("\n" + "="*60)
print("下载完成!")
print(f"文件保存在: {os.path.abspath(gguf_dir)}")

# 列出下载的文件
print("\n文件列表:")
for f in os.listdir(gguf_dir):
    print(f"  - {f}")
