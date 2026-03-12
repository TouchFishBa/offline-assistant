#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
上传 GGUF 文件到 HuggingFace Hub，方便下载
"""

import os

print("="*70)
print("上传 GGUF 文件到 HuggingFace Hub")
print("="*70)

# 1. 安装依赖
print("\n1. 安装 huggingface_hub...")
!pip install -q huggingface_hub

# 2. 登录 HuggingFace
print("\n2. 登录 HuggingFace...")
print("   你需要 HuggingFace Token")
print("   获取方式: https://huggingface.co/settings/tokens")

from huggingface_hub import login, HfApi

# 方式1: 使用 Colab Secret（推荐）
try:
    from google.colab import userdata
    token = userdata.get('HF_TOKEN')
    if token:
        login(token=token)
        print("   ✅ 使用 Colab Secret 登录成功")
    else:
        raise ValueError("No token")
except:
    # 方式2: 手动输入
    print("\n   请输入 HuggingFace Token:")
    from getpass import getpass
    token = getpass("   Token: ")
    login(token=token)
    print("   ✅ 登录成功")

# 3. 创建仓库并上传
print("\n3. 上传文件...")
api = HfApi()

repo_id = "your-username/voice-assistant-v3-gguf"  # 修改为你的用户名
output_dir = "/content/gguf_models"

# 创建仓库（如果不存在）
try:
    from huggingface_hub import create_repo
    create_repo(repo_id, exist_ok=True, repo_type="model")
    print(f"   ✅ 仓库 {repo_id} 准备完成")
except Exception as e:
    print(f"   ⚠️ 仓库可能已存在: {e}")

# 上传两个文件
files_to_upload = [
    ("v3_q8.gguf", "voice_assistant_v3_q8.gguf"),
    ("v3_f16.gguf", "voice_assistant_v3_f16.gguf"),
]

for local_name, repo_name in files_to_upload:
    local_path = os.path.join(output_dir, local_name)
    if os.path.exists(local_path):
        size_mb = os.path.getsize(local_path) / (1024 * 1024)
        print(f"\n   上传 {local_name} ({size_mb:.1f} MB)...")
        
        api.upload_file(
            path_or_fileobj=local_path,
            path_in_repo=repo_name,
            repo_id=repo_id,
            repo_type="model"
        )
        print(f"   ✅ 上传成功: https://huggingface.co/{repo_id}/blob/main/{repo_name}")
    else:
        print(f"   ❌ 文件不存在: {local_path}")

print("\n" + "="*70)
print("上传完成！")
print("="*70)
print(f"\n下载链接:")
print(f"  q8_0: https://huggingface.co/{repo_id}/resolve/main/voice_assistant_v3_q8.gguf")
print(f"  f16:  https://huggingface.co/{repo_id}/resolve/main/voice_assistant_v3_f16.gguf")
print(f"\n或使用 git 下载:")
print(f"  git lfs install")
print(f"  git clone https://huggingface.co/{repo_id}")
