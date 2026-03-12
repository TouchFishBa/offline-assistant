#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
将 HuggingFace 模型转换为 GGUF 格式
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
    
    print(f"模型路径: {model_path}")
    print(f"输出路径: {output_path}")
    print(f"量化类型: {quantization}")
    print()
    
    # 检查模型路径
    if not os.path.exists(model_path):
        print(f"错误: 模型路径不存在: {model_path}")
        return False
    
    # 创建输出目录
    output_dir = os.path.dirname(output_path)
    if output_dir and not os.path.exists(output_dir):
        os.makedirs(output_dir, exist_ok=True)
    
    # 方法1: 尝试使用 llama.cpp 的转换脚本
    convert_script = "convert_hf_to_gguf.py"
    
    if not os.path.exists(convert_script):
        print("下载 llama.cpp 转换脚本...")
        try:
            # 下载转换脚本
            subprocess.run([
                "wget", "-q",
                "https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py",
                "-O", convert_script
            ], check=True)
            print("转换脚本下载完成")
        except:
            print("wget 失败，尝试使用 Python 下载...")
            import urllib.request
            url = "https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py"
            urllib.request.urlretrieve(url, convert_script)
            print("转换脚本下载完成")
    
    # 执行转换
    print(f"\n开始转换...")
    cmd = [
        sys.executable, convert_script,
        model_path,
        "--outfile", output_path,
        "--outtype", quantization
    ]
    
    print(f"执行命令: {' '.join(cmd)}")
    print()
    
    try:
        result = subprocess.run(cmd, check=True, capture_output=False, text=True)
        print(f"\n✅ 转换成功!")
        print(f"模型已保存到: {output_path}")
        
        # 显示文件大小
        if os.path.exists(output_path):
            size_mb = os.path.getsize(output_path) / (1024 * 1024)
            print(f"文件大小: {size_mb:.2f} MB")
        
        return True
        
    except subprocess.CalledProcessError as e:
        print(f"\n❌ 转换失败!")
        print(f"错误: {e}")
        return False
    except Exception as e:
        print(f"\n❌ 转换失败!")
        print(f"错误: {e}")
        return False


if __name__ == "__main__":
    import argparse
    
    parser = argparse.ArgumentParser(description="将 HuggingFace 模型转换为 GGUF 格式")
    parser.add_argument("--model_path", type=str, 
                        default="d:/temp/pojie/models/qwen_finetuned/qwen05b_lora_r16_20260211_135307_merged",
                        help="合并后的模型路径")
    parser.add_argument("--output_path", type=str,
                        default="d:/temp/pojie/models/voice_assistant_q4.gguf",
                        help="输出 GGUF 文件路径")
    parser.add_argument("--quantization", type=str, default="Q4_K_M",
                        choices=["Q4_0", "Q4_K_M", "Q5_K_M", "Q8_0", "F16"],
                        help="量化类型")
    
    args = parser.parse_args()
    
    success = convert_to_gguf(args.model_path, args.output_path, args.quantization)
    sys.exit(0 if success else 1)
