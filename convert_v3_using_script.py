#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
使用 llama.cpp 的转换脚本将 V3 模型转换为 GGUF 格式
需要先下载 llama.cpp 仓库
"""

import os
import sys
import subprocess
import urllib.request

def download_convert_script():
    """下载 llama.cpp 的转换脚本"""
    script_url = "https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py"
    script_path = "convert_hf_to_gguf.py"
    
    if not os.path.exists(script_path):
        print(f"下载转换脚本: {script_url}")
        try:
            urllib.request.urlretrieve(script_url, script_path)
            print(f"✓ 脚本已下载: {script_path}")
        except Exception as e:
            print(f"下载失败: {e}")
            return False
    else:
        print(f"✓ 脚本已存在: {script_path}")
    
    return True


def install_requirements():
    """安装转换所需的依赖"""
    requirements = ["torch", "transformers", "numpy", "sentencepiece", "protobuf"]
    
    print("安装依赖...")
    for pkg in requirements:
        try:
            __import__(pkg)
            print(f"  ✓ {pkg}")
        except ImportError:
            print(f"  安装 {pkg}...")
            subprocess.run([sys.executable, "-m", "pip", "install", pkg, "-q"])
    
    return True


def convert_model(model_path, output_path, quantization="Q4_K_M"):
    """转换模型"""
    
    if not os.path.exists(model_path):
        print(f"错误: 模型路径不存在: {model_path}")
        return False
    
    # 确保输出目录存在
    output_dir = os.path.dirname(output_path)
    if output_dir and not os.path.exists(output_dir):
        os.makedirs(output_dir)
    
    # 构建命令
    cmd = [
        sys.executable,
        "convert_hf_to_gguf.py",
        model_path,
        "--outfile", output_path,
        "--outtype", quantization
    ]
    
    print(f"\n执行命令: {' '.join(cmd)}")
    print("-" * 60)
    
    try:
        result = subprocess.run(cmd, capture_output=False, text=True)
        if result.returncode == 0:
            print(f"\n✅ 转换成功: {output_path}")
            if os.path.exists(output_path):
                size_mb = os.path.getsize(output_path) / (1024 * 1024)
                print(f"文件大小: {size_mb:.1f} MB")
            return True
        else:
            print(f"\n❌ 转换失败，返回码: {result.returncode}")
            return False
    except Exception as e:
        print(f"\n❌ 转换异常: {e}")
        return False


if __name__ == "__main__":
    print("=" * 70)
    print("V3 模型 GGUF 转换 (使用 llama.cpp 脚本)")
    print("=" * 70)
    
    # 安装依赖
    if not install_requirements():
        print("依赖安装失败")
        sys.exit(1)
    
    # 下载转换脚本
    if not download_convert_script():
        print("脚本下载失败")
        sys.exit(1)
    
    # V3 模型路径
    v3_model_path = "d:/temp/pojie/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
    output_dir = "d:/temp/pojie/models"
    
    print(f"\n模型路径: {v3_model_path}")
    print(f"输出目录: {output_dir}")
    
    # 转换配置
    quantizations = [
        ("Q4_K_M", "voice_assistant_v3_q4.gguf"),  # 推荐
        ("Q5_K_M", "voice_assistant_v3_q5.gguf"),
        ("Q8_0", "voice_assistant_v3_q8.gguf"),
    ]
    
    success_count = 0
    for quant, filename in quantizations:
        output_path = os.path.join(output_dir, filename)
        print(f"\n{'='*70}")
        print(f"转换: {quant} -> {filename}")
        print('='*70)
        
        if convert_model(v3_model_path, output_path, quant):
            success_count += 1
    
    print("\n" + "=" * 70)
    print(f"转换完成: {success_count}/{len(quantizations)} 个模型")
    print("=" * 70)
    
    if success_count > 0:
        print("\n生成的模型文件:")
        for quant, filename in quantizations:
            path = os.path.join(output_dir, filename)
            if os.path.exists(path):
                size_mb = os.path.getsize(path) / (1024 * 1024)
                print(f"  - {filename}: {size_mb:.1f} MB ({quant})")
