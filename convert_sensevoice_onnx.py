#!/usr/bin/env python3
"""
SenseVoice 模型转换为 ONNX 格式

使用方法:
    python convert_sensevoice_onnx.py --model_dir d:\temp\pojie\models\SenseVoiceSmall --output_dir d:\temp\pojie\models\SenseVoiceSmall

依赖:
    pip install torch onnx onnxruntime funasr
"""

import argparse
import os
import sys
from pathlib import Path

def convert_sensevoice_to_onnx(model_dir: str, output_dir: str, quantize: bool = False):
    """
    将 SenseVoice 模型转换为 ONNX 格式
    
    Args:
        model_dir: SenseVoice 模型目录路径
        output_dir: 输出 ONNX 模型目录路径
        quantize: 是否进行 INT8 量化
    """
    try:
        import torch
        import onnx
        from funasr import AutoModel
        print(f"✓ 依赖库导入成功")
    except ImportError as e:
        print(f"✗ 缺少依赖库: {e}")
        print("请安装: pip install torch onnx onnxruntime funasr")
        return False
    
    model_dir = Path(model_dir)
    output_dir = Path(output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)
    
    print(f"\n开始转换 SenseVoice 模型...")
    print(f"模型目录: {model_dir}")
    print(f"输出目录: {output_dir}")
    
    # 检查模型文件是否存在
    model_file = model_dir / "model.pt"
    if not model_file.exists():
        print(f"✗ 模型文件不存在: {model_file}")
        return False
    
    print(f"✓ 找到模型文件: {model_file}")
    
    try:
        # 加载 SenseVoice 模型
        print("\n正在加载模型...")
        model = AutoModel(
            model=str(model_dir),
            device="cpu",
            disable_pbar=True,
        )
        print("✓ 模型加载成功")
        
        # 获取模型配置
        config_file = model_dir / "config.yaml"
        if config_file.exists():
            import yaml
            with open(config_file, 'r', encoding='utf-8') as f:
                config = yaml.safe_load(f)
            print(f"✓ 加载配置: {config_file}")
        
        # 准备示例输入
        # SenseVoice 输入: 音频特征 (batch, frames, features) 和 speech_lengths
        batch_size = 1
        seq_len = 100  # 示例序列长度
        feature_dim = 560  # SenseVoice 特征维度
        
        # 创建 dummy 输入
        speech = torch.randn(batch_size, seq_len, feature_dim)
        speech_lengths = torch.tensor([seq_len], dtype=torch.long)
        
        # 导出 ONNX
        onnx_path = output_dir / "model.onnx"
        print(f"\n正在导出 ONNX 模型...")
        
        # 使用 tracing 模式导出
        model.model.eval()
        with torch.no_grad():
            torch.onnx.export(
                model.model,
                (speech, speech_lengths),
                str(onnx_path),
                export_params=True,
                opset_version=14,
                do_constant_folding=True,
                input_names=['speech', 'speech_lengths'],
                output_names=['text_output'],
                dynamic_axes={
                    'speech': {0: 'batch_size', 1: 'sequence'},
                    'speech_lengths': {0: 'batch_size'},
                    'text_output': {0: 'batch_size', 1: 'sequence'}
                }
            )
        
        print(f"✓ ONNX 模型导出成功: {onnx_path}")
        
        # 验证 ONNX 模型
        print("\n验证 ONNX 模型...")
        onnx_model = onnx.load(str(onnx_path))
        onnx.checker.check_model(onnx_model)
        print("✓ ONNX 模型验证通过")
        
        # 量化（可选）
        if quantize:
            print("\n正在进行 INT8 量化...")
            try:
                from onnxruntime.quantization import quantize_dynamic, QuantType
                quantized_path = output_dir / "model_quantized.onnx"
                quantize_dynamic(
                    model_input=str(onnx_path),
                    model_output=str(quantized_path),
                    weight_type=QuantType.QInt8
                )
                print(f"✓ 量化模型保存: {quantized_path}")
                
                # 显示模型大小对比
                original_size = onnx_path.stat().st_size / (1024 * 1024)
                quantized_size = quantized_path.stat().st_size / (1024 * 1024)
                print(f"  原始模型: {original_size:.2f} MB")
                print(f"  量化模型: {quantized_size:.2f} MB")
                print(f"  压缩率: {(1 - quantized_size/original_size)*100:.1f}%")
            except Exception as e:
                print(f"⚠ 量化失败: {e}")
        
        # 复制必要的配置文件
        import shutil
        for config_file in ['config.yaml', 'am.mvn', 'tokens.json']:
            src = model_dir / config_file
            if src.exists():
                dst = output_dir / config_file
                shutil.copy2(src, dst)
                print(f"✓ 复制配置: {config_file}")
        
        print("\n" + "="*50)
        print("✓ SenseVoice 模型转换完成!")
        print(f"输出目录: {output_dir}")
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
    parser.add_argument('--output_dir', type=str,
                        default=r'd:\temp\pojie\models\SenseVoiceSmall',
                        help='输出 ONNX 模型目录路径')
    parser.add_argument('--quantize', action='store_true',
                        help='是否进行 INT8 量化')
    
    args = parser.parse_args()
    
    success = convert_sensevoice_to_onnx(
        model_dir=args.model_dir,
        output_dir=args.output_dir,
        quantize=args.quantize
    )
    
    sys.exit(0 if success else 1)


if __name__ == '__main__':
    main()
