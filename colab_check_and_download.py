#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
检查并重新下载 GGUF 文件
"""

import os
from google.colab import files

print("="*70)
print("检查并下载 GGUF 文件")
print("="*70)

output_dir = "/content/gguf_models"

# 1. 检查文件是否存在
print(f"\n1. 检查生成的文件...")
if os.path.exists(output_dir):
    files_list = os.listdir(output_dir)
    print(f"   目录内容: {files_list}")
    
    gguf_files = [f for f in files_list if f.endswith('.gguf')]
    print(f"\n   GGUF 文件: {gguf_files}")
    
    if gguf_files:
        print(f"\n2. 文件信息:")
        for f in gguf_files:
            path = os.path.join(output_dir, f)
            size_mb = os.path.getsize(path) / (1024 * 1024)
            print(f"   ✅ {f}: {size_mb:.1f} MB")
        
        print(f"\n3. 逐个下载...")
        print(f"   注意：如果下载没有开始，请检查浏览器弹窗是否被拦截")
        
        for i, f in enumerate(gguf_files, 1):
            filepath = os.path.join(output_dir, f)
            print(f"\n   [{i}/{len(gguf_files)}] 准备下载: {f}")
            print(f"   文件大小: {os.path.getsize(filepath) / (1024*1024):.1f} MB")
            print(f"   正在触发下载...")
            
            try:
                files.download(filepath)
                print(f"   ✅ 下载已触发")
            except Exception as e:
                print(f"   ❌ 下载失败: {e}")
        
        print(f"\n" + "="*70)
        print("下载完成！")
        print("="*70)
        print("\n如果文件没有自动下载：")
        print("  1. 检查浏览器下载栏")
        print("  2. 检查是否有弹窗被拦截")
        print("  3. 手动从左侧文件浏览器下载")
        
    else:
        print(f"\n   ❌ 没有找到 GGUF 文件")
        print(f"   请重新运行转换步骤")
else:
    print(f"\n   ❌ 输出目录不存在: {output_dir}")
