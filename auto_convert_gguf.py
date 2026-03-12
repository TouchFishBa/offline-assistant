#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
全自动 GGUF 转换脚本 - 本地执行
自动处理所有依赖并转换 V3 模型
"""

import os
import sys
import subprocess
import tempfile
import shutil
import urllib.request
import zipfile
from pathlib import Path

# 配置
V3_MODEL_PATH = "d:/temp/pojie/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
OUTPUT_DIR = "d:/temp/pojie/models"
LLAMA_CPP_VERSION = "b3253"  # 稳定版本


def run_cmd(cmd, cwd=None, check=True):
    """运行命令"""
    print(f"  > {' '.join(cmd) if isinstance(cmd, list) else cmd}")
    result = subprocess.run(
        cmd if isinstance(cmd, list) else cmd.split(),
        capture_output=True,
        text=True,
        cwd=cwd,
        shell=isinstance(cmd, str) and ' ' in cmd
    )
    if check and result.returncode != 0:
        print(f"  错误: {result.stderr[:500]}")
        return False
    return True


def check_python_version():
    """检查 Python 版本"""
    print("\n" + "="*70)
    print("步骤 1/6: 检查环境")
    print("="*70)
    print(f"Python 版本: {sys.version}")
    return sys.version_info >= (3, 8)


def install_dependencies():
    """安装依赖"""
    print("\n" + "="*70)
    print("步骤 2/6: 安装依赖")
    print("="*70)
    
    deps = [
        "torch",
        "transformers>=4.35.0",
        "numpy",
        "sentencepiece",
        "protobuf",
        "gguf>=0.6.0",
        "huggingface-hub",
    ]
    
    for dep in deps:
        print(f"\n安装 {dep}...")
        if not run_cmd([sys.executable, "-m", "pip", "install", "-q", dep], check=False):
            print(f"  警告: {dep} 可能安装失败，继续尝试...")
    
    print("\n✓ 依赖安装完成")
    return True


def download_llama_cpp():
    """下载 llama.cpp 转换工具"""
    print("\n" + "="*70)
    print("步骤 3/6: 下载 llama.cpp 转换工具")
    print("="*70)
    
    temp_dir = tempfile.mkdtemp(prefix="llama_cpp_")
    print(f"临时目录: {temp_dir}")
    
    # 方法1: 尝试下载特定版本的 zip
    zip_url = f"https://github.com/ggerganov/llama.cpp/archive/refs/tags/{LLAMA_CPP_VERSION}.zip"
    zip_path = os.path.join(temp_dir, "llama.cpp.zip")
    
    print(f"\n下载 llama.cpp {LLAMA_CPP_VERSION}...")
    try:
        urllib.request.urlretrieve(zip_url, zip_path)
        print("✓ 下载完成")
        
        # 解压
        print("解压中...")
        with zipfile.ZipFile(zip_path, 'r') as zip_ref:
            zip_ref.extractall(temp_dir)
        
        # 找到解压后的目录
        extracted_dirs = [d for d in os.listdir(temp_dir) if d.startswith('llama.cpp') and os.path.isdir(os.path.join(temp_dir, d))]
        if extracted_dirs:
            llama_cpp_dir = os.path.join(temp_dir, extracted_dirs[0])
            print(f"✓ 解压完成: {llama_cpp_dir}")
            return llama_cpp_dir
    except Exception as e:
        print(f"  下载失败: {e}")
    
    # 方法2: 尝试 git clone
    print("\n尝试 git clone...")
    llama_cpp_dir = os.path.join(temp_dir, "llama.cpp")
    if run_cmd(["git", "clone", "--depth", "1", "-b", LLAMA_CPP_VERSION, 
                "https://github.com/ggerganov/llama.cpp.git", llama_cpp_dir], check=False):
        print("✓ git clone 完成")
        return llama_cpp_dir
    
    # 方法3: 直接下载脚本
    print("\n尝试直接下载转换脚本...")
    script_dir = os.path.join(temp_dir, "scripts")
    os.makedirs(script_dir, exist_ok=True)
    
    files_to_download = [
        (f"https://github.com/ggerganov/llama.cpp/raw/{LLAMA_CPP_VERSION}/convert_hf_to_gguf.py", 
         os.path.join(script_dir, "convert_hf_to_gguf.py")),
        (f"https://github.com/ggerganov/llama.cpp/raw/{LLAMA_CPP_VERSION}/requirements.txt",
         os.path.join(script_dir, "requirements.txt")),
    ]
    
    for url, path in files_to_download:
        try:
            urllib.request.urlretrieve(url, path)
            print(f"  ✓ {os.path.basename(path)}")
        except Exception as e:
            print(f"  ✗ {os.path.basename(path)}: {e}")
    
    return script_dir


def setup_llama_cpp(llama_cpp_dir):
    """设置 llama.cpp 环境"""
    print("\n" + "="*70)
    print("步骤 4/6: 设置 llama.cpp 环境")
    print("="*70)
    
    # 安装 requirements
    req_file = os.path.join(llama_cpp_dir, "requirements.txt")
    if os.path.exists(req_file):
        print("安装 llama.cpp 依赖...")
        run_cmd([sys.executable, "-m", "pip", "install", "-q", "-r", req_file], check=False)
    
    # 检查转换脚本
    convert_script = os.path.join(llama_cpp_dir, "convert_hf_to_gguf.py")
    if not os.path.exists(convert_script):
        # 可能在 gguf-py/scripts 目录下
        convert_script = os.path.join(llama_cpp_dir, "gguf-py", "scripts", "convert_hf_to_gguf.py")
    
    if os.path.exists(convert_script):
        print(f"✓ 找到转换脚本: {convert_script}")
        return convert_script
    else:
        print("✗ 找不到转换脚本")
        return None


def convert_model(convert_script, model_path, output_path, quantization):
    """转换单个模型"""
    print(f"\n  转换 {quantization}...")
    
    cmd = [
        sys.executable,
        convert_script,
        model_path,
        "--outfile", output_path,
        "--outtype", quantization,
    ]
    
    result = subprocess.run(cmd, capture_output=True, text=True)
    
    if result.returncode == 0 and os.path.exists(output_path):
        size_mb = os.path.getsize(output_path) / (1024 * 1024)
        print(f"  ✓ 成功: {size_mb:.1f} MB")
        return True
    else:
        print(f"  ✗ 失败")
        if result.stderr:
            print(f"    错误: {result.stderr[:300]}")
        return False


def convert_all_models(convert_script):
    """转换所有模型"""
    print("\n" + "="*70)
    print("步骤 5/6: 转换模型")
    print("="*70)
    
    # 确保输出目录存在
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    
    # 转换配置
    quantizations = [
        ("Q4_K_M", "voice_assistant_v3_q4.gguf"),
        ("Q5_K_M", "voice_assistant_v3_q5.gguf"),
        ("Q8_0", "voice_assistant_v3_q8.gguf"),
    ]
    
    success_count = 0
    for quant, filename in quantizations:
        print(f"\n{'='*70}")
        print(f"转换: {quant} -> {filename}")
        print("="*70)
        
        output_path = os.path.join(OUTPUT_DIR, filename)
        if convert_model(convert_script, V3_MODEL_PATH, output_path, quant):
            success_count += 1
    
    return success_count, len(quantizations)


def cleanup(temp_dir):
    """清理临时文件"""
    print("\n" + "="*70)
    print("步骤 6/6: 清理临时文件")
    print("="*70)
    
    try:
        shutil.rmtree(temp_dir)
        print("✓ 临时文件已清理")
    except Exception as e:
        print(f"  临时目录保留: {temp_dir}")


def show_results(success_count, total):
    """显示结果"""
    print("\n" + "="*70)
    print(f"转换完成: {success_count}/{total} 个模型")
    print("="*70)
    
    if success_count > 0:
        print("\n生成的模型文件:")
        for quant, filename in [("Q4_K_M", "voice_assistant_v3_q4.gguf"),
                                 ("Q5_K_M", "voice_assistant_v3_q5.gguf"),
                                 ("Q8_0", "voice_assistant_v3_q8.gguf")]:
            path = os.path.join(OUTPUT_DIR, filename)
            if os.path.exists(path):
                size_mb = os.path.getsize(path) / (1024 * 1024)
                print(f"  ✓ {filename}: {size_mb:.1f} MB ({quant})")
            else:
                print(f"  ✗ {filename}: 未生成")
        
        print("\n推荐使用手机端:")
        print("  - Q4_K_M: 平衡大小和质量 (推荐)")
        print("  - Q5_K_M: 更好质量")
        print("  - Q8_0: 最高质量")


def main():
    """主函数"""
    print("="*70)
    print("V3 模型全自动 GGUF 转换")
    print("="*70)
    print(f"模型路径: {V3_MODEL_PATH}")
    print(f"输出目录: {OUTPUT_DIR}")
    
    # 检查模型是否存在
    if not os.path.exists(V3_MODEL_PATH):
        print(f"\n✗ 错误: 模型不存在: {V3_MODEL_PATH}")
        return 1
    
    # 步骤1: 检查环境
    if not check_python_version():
        print("✗ Python 版本过低，需要 3.8+")
        return 1
    
    # 步骤2: 安装依赖
    install_dependencies()
    
    # 步骤3: 下载 llama.cpp
    llama_cpp_dir = download_llama_cpp()
    
    # 步骤4: 设置环境
    convert_script = setup_llama_cpp(llama_cpp_dir)
    if not convert_script:
        print("\n✗ 无法找到转换脚本，转换失败")
        return 1
    
    # 步骤5: 转换模型
    success_count, total = convert_all_models(convert_script)
    
    # 步骤6: 清理
    cleanup(llama_cpp_dir)
    
    # 显示结果
    show_results(success_count, total)
    
    return 0 if success_count == total else 1


if __name__ == "__main__":
    sys.exit(main())
