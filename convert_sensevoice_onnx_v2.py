#!/usr/bin/env python3
"""
SenseVoice 模型转换为 ONNX 格式 (使用 funasr_onnx)

使用方法:
    python convert_sensevoice_onnx_v2.py --model_dir d:\temp\pojie\models\SenseVoiceSmall

依赖:
    pip install funasr-onnx
"""

import argparse
import sys
from pathlib import Path

def convert_sensevoice_to_onnx(model_dir: str, quantize: bool = False):
    """
    将 SenseVoice 模型转换为 ONNX 格式
    
    Args:
        model_dir: SenseVoice 模型目录路径
        quantize: 是否进行 INT8 量化
    """
    try:
        from funasr_onnx import SenseVoiceSmall
        print(f"✓ funasr_onnx 导入成功")
    except ImportError as e:
        print(f"✗ 缺少依赖库: {e}")
        print("请安装: pip install funasr-onnx")
        return False
    
    model_dir = Path(model_dir)
    
    print(f"\n开始转换 SenseVoice 模型...")
    print(f"模型目录: {model_dir}")
    
    # 检查模型文件是否存在
    model_file = model_dir / "model.pt"
    if not model_file.exists():
        print(f"✗ 模型文件不存在: {model_file}")
        return False
    
    print(f"✓ 找到模型文件: {model_file}")
    
    try:
        # 加载模型并导出 ONNX
        # funasr_onnx 会自动导出 ONNX 到模型目录
        print(f"\n正在导出 ONNX 模型 (quantize={quantize})...")
        
        model = SenseVoiceSmall(
            str(model_dir), 
            batch_size=1, 
            quantize=quantize
        )
        
        print(f"✓ ONNX 模型导出成功")
        
        # 检查导出的文件
        onnx_files = list(model_dir.glob("*.onnx"))
        if onnx_files:
            print(f"\n导出的 ONNX 文件:")
            for f in onnx_files:
                size_mb = f.stat().st_size / (1024 * 1024)
                print(f"  - {f.name}: {size_mb:.2f} MB")
        
        # 测试推理
        print(f"\n测试 ONNX 模型推理...")
        test_audio = str(model_dir / "example" / "zh.mp3")
        
        # 如果测试音频不存在，创建一个简单的测试
        if not Path(test_audio).exists():
            print(f"⚠ 测试音频不存在: {test_audio}")
            print(f"  跳过推理测试")
        else:
            res = model([test_audio], language="auto", use_itn=True)
            print(f"✓ 推理测试成功")
            print(f"  结果: {res}")
        
        print("\n" + "="*50)
        print("✓ SenseVoice 模型转换完成!")
        print(f"模型目录: {model_dir}")
        print("="*50)
        
        return True
        
    except Exception as e:
        print(f"\n✗ 转换失败: {e}")
        import traceback
        traceback.print_exc()
        return False


def main():
    parser = argparse.ArgumentParser(description='SenseVoice 模型转换为 ONNX 格式')
    parser.add_argument('--model_dir', type=str, 
                        default=r'd:\temp\pojie\models\SenseVoiceSmall',
                        help='SenseVoice 模型目录路径')
    parser.add_argument('--quantize', action='store_true',
                        help='是否进行 INT8 量化')
    
    args = parser.parse_args()
    
    success = convert_sensevoice_to_onnx(
        model_dir=args.model_dir,
        quantize=args.quantize
    )
    
    sys.exit(0 if success else 1)


if __name__ == '__main__':
    main()
