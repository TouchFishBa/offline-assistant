#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
修复 Colab 环境 - 重新克隆 llama.cpp 并转换
"""

import os
import subprocess
import glob

print("="*70)
print("修复 Colab 环境")
print("="*70)

# 1. 检查当前目录
print(f"\n1. 当前目录: {os.getcwd()}")
print(f"   内容: {os.listdir('.')}")

# 2. 克隆 llama.cpp
print("\n2. 克隆 llama.cpp...")
os.system("git clone --depth 1 https://github.com/ggerganov/llama.cpp.git")

# 3. 检查克隆结果
if os.path.exists("llama.cpp"):
    print("✅ llama.cpp 克隆成功")
    os.chdir("llama.cpp")
    print(f"   进入目录: {os.getcwd()}")
else:
    print("❌ 克隆失败")
    exit(1)

# 4. 安装依赖
print("\n3. 安装依赖...")
os.system("pip install -q -r requirements.txt")
os.system("pip install -q gguf")

# 5. 查找转换脚本
print("\n4. 查找转换脚本...")
convert_scripts = glob.glob("**/convert_hf_to_gguf.py", recursive=True)
print(f"   找到: {convert_scripts}")

if not convert_scripts:
    print("   尝试直接下载转换脚本...")
    os.system("curl -o convert_hf_to_gguf.py https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py")
    convert_scripts = ["convert_hf_to_gguf.py"]

# 6. 创建输出目录
output_dir = "/content/gguf_models"
os.makedirs(output_dir, exist_ok=True)
print(f"\n5. 输出目录: {output_dir}")

# 7. 运行转换
if convert_scripts:
    convert_script = convert_scripts[0]
    model_path = "/content/drive/MyDrive/voice_assistant/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
    
    quantizations = [
        ("Q4_K_M", "voice_assistant_v3_q4.gguf"),
        ("Q5_K_M", "voice_assistant_v3_q5.gguf"),
        ("Q8_0", "voice_assistant_v3_q8.gguf"),
    ]
    
    print("\n6. 开始转换...")
    for quant, filename in quantizations:
        output_path = os.path.join(output_dir, filename)
        cmd = f"python {convert_script} '{model_path}' --outfile '{output_path}' --outtype {quant}"
        print(f"\n   转换: {quant}")
        print(f"   命令: {cmd}")
        result = os.system(cmd)
        if result == 0 and os.path.exists(output_path):
            size_mb = os.path.getsize(output_path) / (1024 * 1024)
            print(f"   ✅ 成功: {size_mb:.1f} MB")
        else:
            print(f"   ❌ 失败")

print("\n" + "="*70)
print("转换完成")
print("="*70)

# 8. 列出结果
print(f"\n生成的文件:")
for f in os.listdir(output_dir):
    if f.endswith('.gguf'):
        path = os.path.join(output_dir, f)
        size_mb = os.path.getsize(path) / (1024 * 1024)
        print(f"   - {f}: {size_mb:.1f} MB")
