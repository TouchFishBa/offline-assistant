#!/usr/bin/env python3
"""
从 ModelScope 下载 sherpa-onnx 预转换的 Piper TTS 中文模型
"""

import os
import urllib.request
import sys
from pathlib import Path

def download_file(url, output_path):
    """下载文件并显示进度"""
    print(f"下载: {url}")
    print(f"保存到: {output_path}")
    
    def progress_hook(count, block_size, total_size):
        percent = int(count * block_size * 100 / total_size)
        sys.stdout.write(f"\r进度: {percent}%")
        sys.stdout.flush()
    
    try:
        urllib.request.urlretrieve(url, output_path, progress_hook)
        print("\n下载完成!")
        return True
    except Exception as e:
        print(f"\n下载失败: {e}")
        return False

def main():
    # 模型目录
    model_dir = Path(r"d:\temp\pojie\models\piper-tts-sherpa")
    model_dir.mkdir(parents=True, exist_ok=True)
    
    # ModelScope 镜像
    base_url = "https://modelscope.cn/models/k2-fsa/sherpa-onnx-piper-zh_CN-huayan-medium/resolve/master"
    
    files = {
        "model.onnx": f"{base_url}/model.onnx",
        "tokens.txt": f"{base_url}/tokens.txt",
    }
    
    print("="*60)
    print("从 ModelScope 下载 sherpa-onnx Piper TTS 中文模型")
    print("="*60)
    
    for filename, url in files.items():
        output_path = model_dir / filename
        if output_path.exists():
            print(f"\n{filename} 已存在，跳过下载")
            continue
        
        print(f"\n{'='*60}")
        success = download_file(url, str(output_path))
        if not success:
            print(f"下载 {filename} 失败")
            # 继续尝试其他文件
            continue
    
    # 检查是否所有文件都已下载
    missing_files = []
    for filename in files.keys():
        if not (model_dir / filename).exists():
            missing_files.append(filename)
    
    if missing_files:
        print("\n" + "="*60)
        print("以下文件下载失败:")
        for f in missing_files:
            print(f"  - {f}")
        print("="*60)
        return 1
    
    print("\n" + "="*60)
    print("所有文件下载完成!")
    print(f"模型目录: {model_dir}")
    print("="*60)
    
    return 0

if __name__ == "__main__":
    sys.exit(main())
