#!/usr/bin/env python3
"""
下载量化后的 GGUF 模型
"""

import os
import sys
from huggingface_hub import hf_hub_download, list_repo_files

# 模型仓库
REPO_ID = "unsloth/Qwen2.5-0.5B-Instruct-GGUF"

# 本地保存路径
LOCAL_DIR = r"D:\temp\pojie\mobile_app\assets\models"

def download_model():
    print(f"搜索模型仓库: {REPO_ID}")
    print(f"保存路径: {LOCAL_DIR}")
    
    try:
        # 列出仓库中的所有文件
        files = list_repo_files(REPO_ID)
        print(f"\n找到 {len(files)} 个文件:")
        
        # 查找 Q4_0 或 Q4_1 量化的模型
        gguf_files = [f for f in files if f.endswith('.gguf')]
        
        if not gguf_files:
            print("✗ 没有找到 GGUF 文件")
            return
        
        print("\n可用的 GGUF 文件:")
        for i, f in enumerate(gguf_files, 1):
            print(f"  {i}. {f}")
        
        # 优先选择 Q4_0 或 Q4_1
        preferred = None
        for f in gguf_files:
            if 'Q4_0' in f or 'q4_0' in f:
                preferred = f
                break
        
        if not preferred:
            for f in gguf_files:
                if 'Q4_1' in f or 'q4_1' in f:
                    preferred = f
                    break
        
        if not preferred:
            preferred = gguf_files[0]  # 默认选择第一个
        
        print(f"\n选择的模型: {preferred}")
        
        # 下载模型
        print(f"\n开始下载...")
        downloaded_path = hf_hub_download(
            repo_id=REPO_ID,
            filename=preferred,
            local_dir=LOCAL_DIR,
            local_dir_use_symlinks=False,
        )
        
        print(f"\n✓ 下载完成!")
        print(f"保存路径: {downloaded_path}")
        print(f"文件大小: {os.path.getsize(downloaded_path) / 1024 / 1024:.1f} MB")
        
        # 重命名为 v3_q4_0.gguf
        new_path = os.path.join(LOCAL_DIR, "v3_q4_0.gguf")
        if os.path.exists(new_path):
            os.remove(new_path)
        os.rename(downloaded_path, new_path)
        print(f"\n重命名为: {new_path}")
        
    except Exception as e:
        print(f"\n✗ 下载失败: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    download_model()
