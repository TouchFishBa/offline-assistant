#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
使用 HuggingFace 工具将 V3 模型转换为 GGUF 格式
"""

import os
import sys
import subprocess
import tempfile
import shutil

def run_command(cmd, cwd=None):
    """运行命令并返回结果"""
    print(f"执行: {' '.join(cmd)}")
    result = subprocess.run(cmd, capture_output=True, text=True, cwd=cwd)
    if result.returncode != 0:
        print(f"错误: {result.stderr}")
        return False, result.stderr
    return True, result.stdout


def install_requirements():
    """安装必要的依赖"""
    print("=" * 60)
    print("安装转换依赖")
    print("=" * 60)
    
    packages = [
        "huggingface-hub[cli]",
        "torch",
        "transformers",
        "numpy",
        "sentencepiece",
        "protobuf",
    ]
    
    for pkg in packages:
        print(f"\n安装 {pkg}...")
        success, _ = run_command([sys.executable, "-m", "pip", "install", "-q", pkg])
        if success:
            print(f"  ✓ {pkg}")
        else:
            print(f"  ✗ {pkg} 安装失败")
    
    return True


def download_llama_cpp():
    """下载 llama.cpp 转换脚本"""
    print("\n" + "=" * 60)
    print("下载 llama.cpp 转换工具")
    print("=" * 60)
    
    # 创建临时目录
    temp_dir = tempfile.mkdtemp(prefix="llama_cpp_")
    print(f"临时目录: {temp_dir}")
    
    # 克隆仓库
    print("\n克隆 llama.cpp 仓库...")
    success, output = run_command(
        ["git", "clone", "--depth", "1", "https://github.com/ggerganov/llama.cpp.git", temp_dir]
    )
    
    if not success:
        print("克隆失败，尝试直接下载转换脚本...")
        # 直接下载脚本
        script_urls = [
            "https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py",
            "https://raw.githubusercontent.com/ggerganov/llama.cpp/master/requirements.txt",
        ]
        
        for url in script_urls:
            filename = os.path.basename(url)
            filepath = os.path.join(temp_dir, filename)
            print(f"下载 {filename}...")
            try:
                import urllib.request
                urllib.request.urlretrieve(url, filepath)
                print(f"  ✓ {filename}")
            except Exception as e:
                print(f"  ✗ 失败: {e}")
    else:
        print("✓ 克隆成功")
    
    return temp_dir


def install_llama_cpp_requirements(llama_cpp_dir):
    """安装 llama.cpp 的依赖"""
    print("\n" + "=" * 60)
    print("安装 llama.cpp 依赖")
    print("=" * 60)
    
    req_file = os.path.join(llama_cpp_dir, "requirements.txt")
    if os.path.exists(req_file):
        print(f"安装 {req_file}...")
        success, _ = run_command([sys.executable, "-m", "pip", "install", "-r", req_file])
        if success:
            print("✓ 依赖安装完成")
        else:
            print("✗ 依赖安装失败")
    
    # 安装 gguf 包
    print("\n安装 gguf 包...")
    success, _ = run_command([sys.executable, "-m", "pip", "install", "gguf"])
    if success:
        print("✓ gguf 安装完成")


def convert_model(llama_cpp_dir, model_path, output_path, quantization="Q4_K_M"):
    """转换模型为 GGUF 格式"""
    print("\n" + "=" * 60)
    print(f"转换模型: {quantization}")
    print("=" * 60)
    
    # 查找转换脚本
    convert_script = os.path.join(llama_cpp_dir, "convert_hf_to_gguf.py")
    if not os.path.exists(convert_script):
        # 可能在 gguf-py 目录下
        convert_script = os.path.join(llama_cpp_dir, "gguf-py", "scripts", "convert_hf_to_gguf.py")
    
    if not os.path.exists(convert_script):
        print(f"错误: 找不到转换脚本")
        return False
    
    print(f"使用脚本: {convert_script}")
    
    # 确保输出目录存在
    output_dir = os.path.dirname(output_path)
    if output_dir and not os.path.exists(output_dir):
        os.makedirs(output_dir)
    
    # 执行转换
    cmd = [
        sys.executable,
        convert_script,
        model_path,
        "--outfile", output_path,
        "--outtype", quantization,
    ]
    
    print(f"\n执行转换命令...")
    success, output = run_command(cmd)
    
    if success:
        print(f"\n✅ 转换成功!")
        if os.path.exists(output_path):
            size_mb = os.path.getsize(output_path) / (1024 * 1024)
            print(f"文件大小: {size_mb:.1f} MB")
            print(f"输出路径: {output_path}")
        return True
    else:
        print(f"\n❌ 转换失败")
        print(output)
        return False


def main():
    """主函数"""
    print("=" * 70)
    print("V3 模型 GGUF 转换 (使用 HuggingFace 方案)")
    print("=" * 70)
    
    # 配置
    v3_model_path = "d:/temp/pojie/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
    output_dir = "d:/temp/pojie/models"
    
    print(f"\n模型路径: {v3_model_path}")
    print(f"输出目录: {output_dir}")
    
    # 检查模型是否存在
    if not os.path.exists(v3_model_path):
        print(f"\n错误: 模型不存在: {v3_model_path}")
        return
    
    # 安装依赖
    install_requirements()
    
    # 下载 llama.cpp
    llama_cpp_dir = download_llama_cpp()
    
    # 安装 llama.cpp 依赖
    install_llama_cpp_requirements(llama_cpp_dir)
    
    # 转换配置
    quantizations = [
        ("Q4_K_M", "voice_assistant_v3_q4.gguf"),
        ("Q5_K_M", "voice_assistant_v3_q5.gguf"),
        ("Q8_0", "voice_assistant_v3_q8.gguf"),
    ]
    
    # 执行转换
    success_count = 0
    for quant, filename in quantizations:
        output_path = os.path.join(output_dir, filename)
        if convert_model(llama_cpp_dir, v3_model_path, output_path, quant):
            success_count += 1
    
    # 清理临时目录
    print("\n" + "=" * 70)
    print("清理临时文件...")
    try:
        shutil.rmtree(llama_cpp_dir)
        print("✓ 清理完成")
    except:
        print(f"临时目录保留: {llama_cpp_dir}")
    
    # 总结
    print("\n" + "=" * 70)
    print(f"转换完成: {success_count}/{len(quantizations)} 个模型")
    print("=" * 70)
    
    if success_count > 0:
        print("\n生成的模型文件:")
        for quant, filename in quantizations:
            path = os.path.join(output_dir, filename)
            if os.path.exists(path):
                size_mb = os.path.getsize(path) / (1024 * 1024)
                print(f"  ✓ {filename}: {size_mb:.1f} MB ({quant})")
            else:
                print(f"  ✗ {filename}: 未生成")


if __name__ == "__main__":
    main()
