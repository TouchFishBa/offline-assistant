#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
全自动 GGUF 转换脚本 V2 - 修复版本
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


def find_convert_script(llama_cpp_dir):
    """查找转换脚本的可能位置"""
    possible_paths = [
        os.path.join(llama_cpp_dir, "convert_hf_to_gguf.py"),
        os.path.join(llama_cpp_dir, "gguf-py", "scripts", "convert_hf_to_gguf.py"),
        os.path.join(llama_cpp_dir, "examples", "convert_hf_to_gguf.py"),
    ]
    
    for path in possible_paths:
        if os.path.exists(path):
            return path
    
    # 搜索整个目录
    for root, dirs, files in os.walk(llama_cpp_dir):
        if "convert_hf_to_gguf.py" in files:
            return os.path.join(root, "convert_hf_to_gguf.py")
    
    return None


def check_python_version():
    """检查 Python 版本"""
    print("\n" + "="*70)
    print("步骤 1/5: 检查环境")
    print("="*70)
    print(f"Python 版本: {sys.version}")
    return sys.version_info >= (3, 8)


def install_dependencies():
    """安装依赖"""
    print("\n" + "="*70)
    print("步骤 2/5: 安装依赖")
    print("="*70)
    
    deps = [
        "torch",
        "transformers>=4.35.0",
        "numpy",
        "sentencepiece",
        "protobuf",
        "gguf",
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
    print("步骤 3/5: 下载 llama.cpp 转换工具")
    print("="*70)
    
    temp_dir = tempfile.mkdtemp(prefix="llama_cpp_")
    print(f"临时目录: {temp_dir}")
    
    # 方法: git clone master 分支
    print(f"\n克隆 llama.cpp 最新版本...")
    llama_cpp_dir = os.path.join(temp_dir, "llama.cpp")
    if run_cmd(["git", "clone", "--depth", "1", 
                "https://github.com/ggerganov/llama.cpp.git", llama_cpp_dir], check=False):
        print("✓ git clone 完成")
        return llama_cpp_dir
    else:
        print("✗ git clone 失败")
        return None


def setup_llama_cpp(llama_cpp_dir):
    """设置 llama.cpp 环境"""
    print("\n" + "="*70)
    print("步骤 4/5: 设置 llama.cpp 环境")
    print("="*70)
    
    # 安装 requirements
    req_file = os.path.join(llama_cpp_dir, "requirements.txt")
    if os.path.exists(req_file):
        print("安装 llama.cpp 依赖...")
        run_cmd([sys.executable, "-m", "pip", "install", "-q", "-r", req_file], check=False)
    
    # 安装 gguf-py
    gguf_py_dir = os.path.join(llama_cpp_dir, "gguf-py")
    if os.path.exists(gguf_py_dir):
        print("安装 gguf-py...")
        run_cmd([sys.executable, "-m", "pip", "install", "-q", "-e", gguf_py_dir], check=False)
    
    # 查找转换脚本
    convert_script = find_convert_script(llama_cpp_dir)
    
    if convert_script:
        print(f"✓ 找到转换脚本: {convert_script}")
        return convert_script
    else:
        print("✗ 找不到转换脚本")
        # 列出目录结构帮助调试
        print("\n目录结构:")
        for root, dirs, files in os.walk(llama_cpp_dir):
            level = root.replace(llama_cpp_dir, '').count(os.sep)
            indent = ' ' * 2 * level
            print(f"{indent}{os.path.basename(root)}/")
            subindent = ' ' * 2 * (level + 1)
            for file in files[:10]:  # 只显示前10个文件
                print(f"{subindent}{file}")
            if len(files) > 10:
                print(f"{subindent}... 还有 {len(files)-10} 个文件")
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
            print(f"    错误: {result.stderr[:500]}")
        if result.stdout:
            print(f"    输出: {result.stdout[:500]}")
        return False


def convert_all_models(convert_script):
    """转换所有模型"""
    print("\n" + "="*70)
    print("步骤 5/5: 转换模型")
    print("="*70)
    
    # 确保输出目录存在
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    
    # 转换配置 - 只转换 Q4_K_M 先测试
    quantizations = [
        ("Q4_K_M", "voice_assistant_v3_q4.gguf"),
        # ("Q5_K_M", "voice_assistant_v3_q5.gguf"),
        # ("Q8_0", "voice_assistant_v3_q8.gguf"),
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
    print("清理临时文件")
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
    print("V3 模型全自动 GGUF 转换 V2")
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
    if not llama_cpp_dir:
        print("\n✗ 无法下载 llama.cpp")
        return 1
    
    # 步骤4: 设置环境
    convert_script = setup_llama_cpp(llama_cpp_dir)
    if not convert_script:
        print("\n✗ 无法找到转换脚本，转换失败")
        return 1
    
    # 步骤5: 转换模型
    success_count, total = convert_all_models(convert_script)
    
    # 清理
    cleanup(llama_cpp_dir)
    
    # 显示结果
    show_results(success_count, total)
    
    return 0 if success_count == total else 1


if __name__ == "__main__":
    sys.exit(main())
