#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
下载完整的 gguf 模块（所有文件）
"""

import os
import urllib.request

BASE_URL = "https://raw.githubusercontent.com/ggerganov/llama.cpp/master/gguf-py/gguf"

# 所有需要的文件
files = [
    "__init__.py",
    "constants.py",
    "gguf.py",
    "gguf_reader.py",
    "gguf_writer.py",
    "lazy.py",
    "metadata.py",
    "parsing.py",
    "quants.py",
    "tensor_mapping.py",
    "vocab.py",
]

gguf_dir = "gguf"
os.makedirs(gguf_dir, exist_ok=True)

print("下载完整的 gguf 模块...")
print("="*60)

for filename in files:
    url = f"{BASE_URL}/{filename}"
    filepath = os.path.join(gguf_dir, filename)
    
    # 如果文件已存在，跳过
    if os.path.exists(filepath):
        print(f"✓ {filename} (已存在)")
        continue
    
    try:
        urllib.request.urlretrieve(url, filepath)
        print(f"✓ {filename}")
    except Exception as e:
        print(f"✗ {filename}: {e}")

print("\n" + "="*60)
print("下载完成!")
print("\n文件列表:")
for f in sorted(os.listdir(gguf_dir)):
    if f.endswith('.py'):
        print(f"  - {f}")
