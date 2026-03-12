#!/usr/bin/env python3
"""
量化 GGUF 模型为 Q4_0 格式
"""

import sys
import os

# 添加 llama.cpp 的 Python 绑定路径
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'llama.cpp', 'vendor'))

try:
    from llama_cpp import Llama
    from llama_cpp.llama_quantize import quantize
    print("✓ llama-cpp-python 已加载")
except ImportError as e:
    print(f"✗ 无法加载 llama-cpp-python: {e}")
    sys.exit(1)

# 模型路径
input_model = r"D:\temp\pojie\mobile_app\assets\models\v3_f16.gguf"
output_model = r"D:\temp\pojie\mobile_app\assets\models\v3_q4_0.gguf"

# 检查输入文件
if not os.path.exists(input_model):
    print(f"✗ 输入模型不存在: {input_model}")
    sys.exit(1)

print(f"输入模型: {input_model}")
print(f"输出模型: {output_model}")
print(f"输入模型大小: {os.path.getsize(input_model) / 1024 / 1024:.1f} MB")

# 量化类型: Q4_0 = 2
# 参考: https://github.com/ggerganov/llama.cpp/blob/master/gguf-py/gguf/constants.py
QUANT_TYPE_Q4_0 = 2

print("\n开始量化...")
print("量化类型: Q4_0 (4-bit, 质量较好)")

try:
    # 使用 llama-cpp-python 的量化功能
    # 注意: 这需要 llama.cpp 的 quantize 工具
    from llama_cpp.llama_quantize import quantize
    
    quantize(
        input_model,
        output_model,
        QUANT_TYPE_Q4_0,
        0,  # n_threads
    )
    
    print(f"\n✓ 量化完成!")
    print(f"输出模型大小: {os.path.getsize(output_model) / 1024 / 1024:.1f} MB")
    print(f"压缩率: {os.path.getsize(output_model) / os.path.getsize(input_model) * 100:.1f}%")
    
except Exception as e:
    print(f"\n✗ 量化失败: {e}")
    print("\n尝试使用 llama.cpp 的 quantize 工具...")
    
    # 尝试使用 llama.cpp 的 quantize 可执行文件
    import subprocess
    
    quantize_exe = r"D:\temp\pojie\llama.cpp\build-android\bin\llama-quantize"
    
    if os.path.exists(quantize_exe):
        print(f"找到量化工具: {quantize_exe}")
        print("注意: 这是 Android 可执行文件，需要在 Android 设备上运行")
        print("\n请手动运行以下命令（在 Android 设备上）:")
        print(f"  {quantize_exe} {input_model} {output_model} Q4_0")
    else:
        print(f"✗ 找不到量化工具: {quantize_exe}")
        print("\n建议:")
        print("1. 在 Android 设备上使用 Termux 运行量化")
        print("2. 或者下载已经量化的模型")
        print("3. 或者使用 Hugging Face 上的量化模型")
