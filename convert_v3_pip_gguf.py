#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
使用 pip 安装的 gguf 包进行 V3 模型转换
"""

import os
import sys
import subprocess

# 配置
V3_MODEL_PATH = "d:/temp/pojie/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
OUTPUT_DIR = "d:/temp/pojie/models"


def run_cmd(cmd, check=True):
    """运行命令"""
    print(f"  > {' '.join(cmd) if isinstance(cmd, list) else cmd}")
    result = subprocess.run(
        cmd if isinstance(cmd, list) else cmd.split(),
        capture_output=True,
        text=True
    )
    if check and result.returncode != 0:
        print(f"  错误: {result.stderr[:500]}")
        return False
    return True


def install_gguf_package():
    """安装 gguf 包和转换脚本"""
    print("="*70)
    print("步骤 1/3: 安装 gguf 包")
    print("="*70)
    
    # 安装最新版 gguf
    print("\n安装 gguf 包...")
    run_cmd([sys.executable, "-m", "pip", "install", "-q", "--upgrade", "gguf"], check=False)
    
    # 安装转换脚本依赖
    deps = ["torch", "transformers", "numpy", "sentencepiece", "protobuf"]
    for dep in deps:
        print(f"安装 {dep}...")
        run_cmd([sys.executable, "-m", "pip", "install", "-q", dep], check=False)
    
    print("\n✓ 依赖安装完成")
    return True


def download_convert_script():
    """下载转换脚本"""
    print("\n" + "="*70)
    print("步骤 2/3: 下载转换脚本")
    print("="*70)
    
    import urllib.request
    
    script_url = "https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py"
    script_path = "convert_hf_to_gguf_updated.py"
    
    print(f"\n下载转换脚本...")
    try:
        urllib.request.urlretrieve(script_url, script_path)
        print(f"✓ 脚本已下载: {script_path}")
        return script_path
    except Exception as e:
        print(f"✗ 下载失败: {e}")
        return None


def convert_model(convert_script, quantization, filename):
    """转换模型"""
    print(f"\n{'='*70}")
    print(f"转换: {quantization} -> {filename}")
    print("="*70)
    
    output_path = os.path.join(OUTPUT_DIR, filename)
    
    cmd = [
        sys.executable,
        convert_script,
        V3_MODEL_PATH,
        "--outfile", output_path,
        "--outtype", quantization,
    ]
    
    print(f"执行转换...\n")
    result = subprocess.run(cmd, capture_output=False, text=True)
    
    if result.returncode == 0 and os.path.exists(output_path):
        size_mb = os.path.getsize(output_path) / (1024 * 1024)
        print(f"\n✓ 转换成功: {size_mb:.1f} MB")
        return True
    else:
        print(f"\n✗ 转换失败")
        return False


def main():
    """主函数"""
    print("="*70)
    print("V3 模型 GGUF 转换 (使用 pip gguf 包)")
    print("="*70)
    print(f"模型路径: {V3_MODEL_PATH}")
    print(f"输出目录: {OUTPUT_DIR}")
    
    # 检查模型
    if not os.path.exists(V3_MODEL_PATH):
        print(f"\n✗ 错误: 模型不存在")
        return 1
    
    # 步骤1: 安装依赖
    install_gguf_package()
    
    # 步骤2: 下载转换脚本
    convert_script = download_convert_script()
    if not convert_script:
        print("\n✗ 无法获取转换脚本")
        return 1
    
    # 步骤3: 转换模型
    print("\n" + "="*70)
    print("步骤 3/3: 转换模型")
    print("="*70)
    
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    
    quantizations = [
        ("Q4_K_M", "voice_assistant_v3_q4.gguf"),
        ("Q5_K_M", "voice_assistant_v3_q5.gguf"),
        ("Q8_0", "voice_assistant_v3_q8.gguf"),
    ]
    
    success_count = 0
    for quant, filename in quantizations:
        if convert_model(convert_script, quant, filename):
            success_count += 1
    
    # 清理
    if os.path.exists(convert_script):
        os.remove(convert_script)
        print(f"\n清理临时脚本: {convert_script}")
    
    # 显示结果
    print("\n" + "="*70)
    print(f"转换完成: {success_count}/{len(quantizations)} 个模型")
    print("="*70)
    
    if success_count > 0:
        print("\n生成的模型文件:")
        for quant, filename in quantizations:
            path = os.path.join(OUTPUT_DIR, filename)
            if os.path.exists(path):
                size_mb = os.path.getsize(path) / (1024 * 1024)
                print(f"  ✓ {filename}: {size_mb:.1f} MB ({quant})")
    
    return 0 if success_count == len(quantizations) else 1


if __name__ == "__main__":
    sys.exit(main())
