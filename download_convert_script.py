#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
下载兼容版本的 llama.cpp 转换脚本
"""

import urllib.request
import os

# llama.cpp 的特定版本（与 gguf 0.6.0 兼容）
COMMIT_HASH = "b1891"  # 较旧的稳定版本

scripts = [
    (f"https://github.com/ggerganov/llama.cpp/raw/{COMMIT_HASH}/convert_hf_to_gguf.py", "convert_hf_to_gguf.py"),
    (f"https://github.com/ggerganov/llama.cpp/raw/{COMMIT_HASH}/gguf-py/gguf/__init__.py", "gguf/__init__.py"),
    (f"https://github.com/ggerganov/llama.cpp/raw/{COMMIT_HASH}/gguf-py/gguf/gguf.py", "gguf/gguf.py"),
    (f"https://github.com/ggerganov/llama.cpp/raw/{COMMIT_HASH}/gguf-py/gguf/vocab.py", "gguf/vocab.py"),
]

print("下载 llama.cpp 转换脚本...")
print(f"版本: {COMMIT_HASH}")
print()

# 创建 gguf 目录
os.makedirs("gguf", exist_ok=True)

for url, path in scripts:
    print(f"下载: {path}")
    try:
        urllib.request.urlretrieve(url, path)
        print(f"  ✓ 完成")
    except Exception as e:
        print(f"  ✗ 失败: {e}")

print("\n下载完成!")
print("\n现在可以运行: python convert_v3_using_script.py")
