#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
合并新旧数据并进行增量训练
防止模型回退(Catastrophic Forgetting)
"""

import json
import random
import os

def merge_datasets():
    """合并旧数据和新数据"""
    
    # 读取原数据
    print("读取原数据...")
    old_data = []
    with open('d:/temp/pojie/phase53_clean.jsonl', 'r', encoding='utf-8') as f:
        for line in f:
            if line.strip():
                old_data.append(line.strip())
    
    print(f"原数据: {len(old_data)} 条")
    
    # 读取新数据
    print("读取新数据...")
    new_data = []
    with open('d:/temp/pojie/additional_training_data.jsonl', 'r', encoding='utf-8') as f:
        for line in f:
            if line.strip():
                new_data.append(line.strip())
    
    print(f"新数据: {len(new_data)} 条")
    
    # 从旧数据中采样 (防止回退)
    # 策略: 保留所有类型，但减少数量
    sample_size = min(2500, len(old_data))  # 采样2500条
    sampled_old = random.sample(old_data, sample_size)
    
    print(f"采样旧数据: {len(sampled_old)} 条")
    
    # 合并数据
    combined = sampled_old + new_data
    
    # 打乱顺序
    random.shuffle(combined)
    
    print(f"合并后总计: {len(combined)} 条")
    
    # 保存合并后的数据
    output_path = 'd:/temp/pojie/merged_training_data.jsonl'
    with open(output_path, 'w', encoding='utf-8') as f:
        for item in combined:
            f.write(item + '\n')
    
    print(f"合并数据已保存到: {output_path}")
    return output_path


def start_incremental_training(dataset_path):
    """启动增量训练"""
    
    # 使用上次训练的模型作为基础
    base_model = "d:/temp/pojie/models/qwen_finetuned/qwen05b_lora_r16_20260211_135307_merged"
    
    # 增量训练参数 (防止回退)
    cmd = f"""python train_qwen_lora.py \
        --dataset {dataset_path} \
        --base_model {base_model} \
        --output_dir d:/temp/pojie/models/qwen_finetuned_v2 \
        --epochs 1 \
        --batch_size 12 \
        --grad_accum 2 \
        --lr 1e-5 \
        --lora_r 16 \
        --lora_alpha 32 \
        --fp16"""
    
    print("\n" + "="*60)
    print("启动增量训练")
    print("="*60)
    print(f"基础模型: {base_model}")
    print(f"训练数据: {dataset_path}")
    print(f"学习率: 1e-5 (降低10倍)")
    print(f"Epochs: 1 (仅1轮)")
    print("="*60 + "\n")
    
    # 执行训练
    os.system(cmd)


if __name__ == "__main__":
    # 设置随机种子 (可复现)
    random.seed(42)
    
    # 合并数据
    dataset_path = merge_datasets()
    
    # 开始训练
    start_incremental_training(dataset_path)
