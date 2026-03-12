#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
合并V3数据并进行第三次增量训练
"""

import json
import random
import os

def merge_datasets():
    """合并V2数据和新V3数据"""
    
    # 读取V2数据（上次训练用的）
    print("读取V2数据...")
    v2_data = []
    with open('d:/temp/pojie/merged_training_data.jsonl', 'r', encoding='utf-8') as f:
        for line in f:
            if line.strip():
                v2_data.append(line.strip())
    
    print(f"V2数据: {len(v2_data)} 条")
    
    # 读取V3新数据
    print("读取V3新数据...")
    v3_data = []
    with open('d:/temp/pojie/additional_training_data_v3.jsonl', 'r', encoding='utf-8') as f:
        for line in f:
            if line.strip():
                v3_data.append(line.strip())
    
    print(f"V3新数据: {len(v3_data)} 条")
    
    # 从V2数据中采样（保留大部分，但减少一些）
    sample_size = min(2000, len(v2_data))  # 采样2000条
    sampled_v2 = random.sample(v2_data, sample_size)
    
    print(f"采样V2数据: {len(sampled_v2)} 条")
    
    # 合并数据
    combined = sampled_v2 + v3_data
    
    # 打乱顺序
    random.shuffle(combined)
    
    print(f"合并后总计: {len(combined)} 条")
    
    # 保存合并后的数据
    output_path = 'd:/temp/pojie/merged_training_data_v3.jsonl'
    with open(output_path, 'w', encoding='utf-8') as f:
        for item in combined:
            f.write(item + '\n')
    
    print(f"合并数据已保存到: {output_path}")
    return output_path


def start_incremental_training(dataset_path):
    """启动增量训练"""
    
    # 使用V2模型作为基础
    base_model = "d:/temp/pojie/models/qwen_finetuned_v2/qwen05b_lora_r16_20260211_213840_merged"
    
    # 增量训练参数
    cmd = f"""python train_qwen_lora.py \
        --dataset {dataset_path} \
        --base_model {base_model} \
        --output_dir d:/temp/pojie/models/qwen_finetuned_v3 \
        --epochs 1 \
        --batch_size 12 \
        --grad_accum 2 \
        --lr 5e-6 \
        --lora_r 16 \
        --lora_alpha 32 \
        --fp16"""
    
    print("\n" + "="*60)
    print("启动V3增量训练")
    print("="*60)
    print(f"基础模型: {base_model}")
    print(f"训练数据: {dataset_path}")
    print(f"学习率: 5e-6 (进一步降低)")
    print(f"Epochs: 1")
    print("="*60 + "\n")
    
    os.system(cmd)


if __name__ == "__main__":
    random.seed(42)
    
    dataset_path = merge_datasets()
    start_incremental_training(dataset_path)
