#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
将 V3 模型转换为 GGUF 格式（手机可用）
"""

import os
import sys
import subprocess

def convert_to_gguf(model_path, output_path, quantization="Q4_K_M"):
    """
    将 HuggingFace 模型转换为 GGUF 格式
    
    Args:
        model_path: 合并后的模型路径
        output_path: 输出 GGUF 文件路径
        quantization: 量化类型 (Q4_0, Q4_K_M, Q5_K_M, Q8_0)
    """
    
    # 检查模型路径
    if not os.path.exists(model_path):
        print(f"错误: 模型路径不存在: {model_path}")
        return False
    
    # 确保输出目录存在
    output_dir = os.path.dirname(output_path)
    if output_dir and not os.path.exists(output_dir):
        os.makedirs(output_dir)
    
    # 尝试使用 llama.cpp 的转换脚本
    # 首先检查是否安装了 llama-cpp-python
    try:
        from llama_cpp import Llama
        print("✓ llama-cpp-python 已安装")
    except ImportError:
        print("正在安装 llama-cpp-python...")
        subprocess.run([sys.executable, "-m", "pip", "install", "llama-cpp-python"], check=True)
    
    # 尝试导入 convert_hf_to_gguf
    try:
        # 尝试从 llama_cpp 导入
        from llama_cpp.convert_hf_to_gguf import main as convert_main
        print("使用 llama.cpp 转换工具...")
        
        # 构建参数
        args = [
            model_path,
            "--outfile", output_path,
            "--outtype", quantization
        ]
        
        # 保存原始 sys.argv
        original_argv = sys.argv
        sys.argv = ["convert_hf_to_gguf.py"] + args
        
        try:
            convert_main()
            print(f"\n✅ 转换完成! GGUF 模型保存至: {output_path}")
            return True
        finally:
            sys.argv = original_argv
            
    except ImportError:
        print("尝试使用 transformers 转换...")
        return convert_using_transformers(model_path, output_path, quantization)


def convert_using_transformers(model_path, output_path, quantization):
    """使用 transformers 和手动量化转换为 GGUF-like 格式"""
    
    try:
        from transformers import AutoTokenizer, AutoModelForCausalLM
        import torch
        import struct
        
        print(f"加载模型: {model_path}")
        tokenizer = AutoTokenizer.from_pretrained(model_path, trust_remote_code=True)
        model = AutoModelForCausalLM.from_pretrained(
            model_path,
            trust_remote_code=True,
            torch_dtype=torch.float16,
            device_map="cpu"
        )
        
        print(f"导出为 GGUF 格式 (量化: {quantization})...")
        
        # 简单的 GGUF 导出实现
        # 注意：这是简化版本，完整实现需要 llama.cpp 的 convert_hf_to_gguf.py
        
        # 保存为 PyTorch 格式供后续转换
        temp_path = output_path.replace('.gguf', '_temp.pt')
        torch.save(model.state_dict(), temp_path)
        
        print(f"⚠️ 临时保存为 PyTorch 格式: {temp_path}")
        print("⚠️ 请手动使用 llama.cpp 的 convert_hf_to_gguf.py 进行完整转换")
        print(f"命令: python convert_hf_to_gguf.py {model_path} --outfile {output_path} --outtype {quantization}")
        
        return False
        
    except Exception as e:
        print(f"转换失败: {e}")
        return False


if __name__ == "__main__":
    # V3 模型路径
    v3_model_path = "d:/temp/pojie/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
    
    # 输出路径
    output_dir = "d:/temp/pojie/models"
    
    # 转换多种量化格式
    quantizations = [
        ("Q4_K_M", "voice_assistant_v3_q4.gguf"),  # 推荐：平衡大小和质量
        ("Q5_K_M", "voice_assistant_v3_q5.gguf"),  # 更好质量
        ("Q8_0", "voice_assistant_v3_q8.gguf"),    # 最高质量
    ]
    
    print("=" * 60)
    print("V3 模型 GGUF 转换")
    print("=" * 60)
    print(f"模型路径: {v3_model_path}")
    print()
    
    success_count = 0
    for quant, filename in quantizations:
        output_path = os.path.join(output_dir, filename)
        print(f"\n转换 {quant} -> {filename}")
        print("-" * 40)
        
        if convert_to_gguf(v3_model_path, output_path, quant):
            success_count += 1
            # 显示文件大小
            if os.path.exists(output_path):
                size_mb = os.path.getsize(output_path) / (1024 * 1024)
                print(f"文件大小: {size_mb:.1f} MB")
    
    print("\n" + "=" * 60)
    print(f"转换完成: {success_count}/{len(quantizations)} 个模型")
    print("=" * 60)
