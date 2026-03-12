#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
使用现有的 convert_hf_to_gguf.py 进行全自动转换
"""

import os
import sys
import subprocess

# 配置
V3_MODEL_PATH = "d:/temp/pojie/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
OUTPUT_DIR = "d:/temp/pojie/models"
CONVERT_SCRIPT = "d:/temp/pojie/convert_hf_to_gguf.py"


def install_requirements():
    """安装必要的依赖"""
    print("="*70)
    print("安装依赖")
    print("="*70)
    
    requirements = [
        "torch",
        "transformers>=4.35.0",
        "numpy",
        "sentencepiece",
        "protobuf",
        "huggingface-hub",
    ]
    
    for req in requirements:
        print(f"\n安装 {req}...")
        subprocess.run([sys.executable, "-m", "pip", "install", "-q", req], check=False)
    
    print("\n✓ 依赖安装完成")


def fix_gguf_import():
    """修复 gguf 导入问题"""
    print("\n" + "="*70)
    print("设置 gguf 模块")
    print("="*70)
    
    # 添加当前目录到 Python 路径
    script_dir = os.path.dirname(os.path.abspath(__file__))
    if script_dir not in sys.path:
        sys.path.insert(0, script_dir)
    
    # 检查 gguf 目录
    gguf_dir = os.path.join(script_dir, "gguf")
    if os.path.exists(gguf_dir):
        print(f"✓ 找到 gguf 目录: {gguf_dir}")
        
        # 检查必要的文件
        required_files = ["__init__.py", "gguf.py", "vocab.py"]
        for f in required_files:
            path = os.path.join(gguf_dir, f)
            if os.path.exists(path):
                print(f"  ✓ {f}")
            else:
                print(f"  ✗ {f} 缺失")
    else:
        print("✗ gguf 目录不存在")
        return False
    
    return True


def convert_model(quantization, filename):
    """转换模型"""
    print(f"\n{'='*70}")
    print(f"转换: {quantization} -> {filename}")
    print("="*70)
    
    output_path = os.path.join(OUTPUT_DIR, filename)
    
    # 构建命令
    cmd = [
        sys.executable,
        CONVERT_SCRIPT,
        V3_MODEL_PATH,
        "--outfile", output_path,
        "--outtype", quantization,
    ]
    
    print(f"执行: {' '.join(cmd)}\n")
    
    # 设置环境变量
    env = os.environ.copy()
    env['PYTHONPATH'] = os.path.dirname(os.path.abspath(__file__))
    
    # 执行转换
    result = subprocess.run(
        cmd,
        capture_output=False,
        text=True,
        env=env
    )
    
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
    print("V3 模型 GGUF 全自动转换 (使用现有脚本)")
    print("="*70)
    print(f"模型路径: {V3_MODEL_PATH}")
    print(f"转换脚本: {CONVERT_SCRIPT}")
    print(f"输出目录: {OUTPUT_DIR}")
    
    # 检查模型
    if not os.path.exists(V3_MODEL_PATH):
        print(f"\n✗ 错误: 模型不存在: {V3_MODEL_PATH}")
        return 1
    
    # 检查转换脚本
    if not os.path.exists(CONVERT_SCRIPT):
        print(f"\n✗ 错误: 转换脚本不存在: {CONVERT_SCRIPT}")
        return 1
    
    # 安装依赖
    install_requirements()
    
    # 设置 gguf
    if not fix_gguf_import():
        print("\n✗ gguf 设置失败")
        return 1
    
    # 确保输出目录存在
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    
    # 转换配置
    quantizations = [
        ("Q4_K_M", "voice_assistant_v3_q4.gguf"),
        # ("Q5_K_M", "voice_assistant_v3_q5.gguf"),
        # ("Q8_0", "voice_assistant_v3_q8.gguf"),
    ]
    
    # 执行转换
    success_count = 0
    for quant, filename in quantizations:
        if convert_model(quant, filename):
            success_count += 1
    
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
