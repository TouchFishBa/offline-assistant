#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Qwen2.5-0.5B LoRA 训练脚本
针对 RTX 5080 16GB 显存优化
"""

import argparse
import json
import os
import sys
import time
import datetime
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, Dataset
from transformers import (
    AutoTokenizer,
    AutoModelForCausalLM,
    TrainingArguments,
    Trainer,
    DataCollatorForSeq2Seq,
    EarlyStoppingCallback
)
from peft import LoraConfig, get_peft_model, TaskType, PeftModel
import warnings
warnings.filterwarnings('ignore')

# 系统提示词
SYSTEM_PROMPT = """你是离线智能助理。根据用户输入输出结构化指令。
格式定义：
- 记账：[FIN] 金额 | 类别 | 物品 | 时间
- 待办：[TODO] 内容 | 时间
- 笔记：[NOTE]/[MEDIA]/[TRAVEL]... 内容 (均视为笔记变体)
- 查询：[QRY] 维度 | 时间 | 筛选
- 追溯：[LOOKUP] 类型 | 关键词 | 目标 (用于查询历史记录)
- 修改：[MOD] 目标 | 变更
原则：
- 严格遵守以上 Tag 定义
- 只要包含金额，必须优先使用 [FIN]
- 多条记录请换行"""


class VoiceAssistantDataset(Dataset):
    """语音助手数据集"""
    
    def __init__(self, file_path, tokenizer, max_length=512):
        self.tokenizer = tokenizer
        self.max_length = max_length
        self.data = []
        
        print(f"Loading dataset from {file_path}...")
        with open(file_path, "r", encoding="utf-8") as f:
            for line in f:
                if not line.strip():
                    continue
                try:
                    obj = json.loads(line)
                    if 'conversations' in obj and len(obj['conversations']) > 0:
                        self.data.append(obj)
                except:
                    continue
        print(f"Loaded {len(self.data)} valid samples.")
    
    def __len__(self):
        return len(self.data)
    
    def __getitem__(self, idx):
        item = self.data[idx]
        messages = item['conversations']
        
        # 构建对话文本（Qwen2.5 格式）
        conversation_text = ""
        for msg in messages:
            role = msg['role']
            content = msg['content']
            if role == 'system':
                conversation_text += f"<|im_start|>system\n{content}<|im_end|>\n"
            elif role == 'user':
                conversation_text += f"<|im_start|>user\n{content}<|im_end|>\n"
            elif role == 'assistant':
                conversation_text += f"<|im_start|>assistant\n{content}<|im_end|>\n"
        
        # Tokenize
        encoding = self.tokenizer(
            conversation_text,
            max_length=self.max_length,
            padding="max_length",
            truncation=True,
            return_tensors="pt"
        )
        
        input_ids = encoding['input_ids'].squeeze()
        attention_mask = encoding['attention_mask'].squeeze()
        
        # 构建 labels（只计算 assistant 回复部分的 loss）
        labels = input_ids.clone()
        labels[attention_mask == 0] = -100
        
        return {
            'input_ids': input_ids,
            'attention_mask': attention_mask,
            'labels': labels
        }


def print_gpu_info():
    """打印 GPU 信息"""
    if torch.cuda.is_available():
        gpu_name = torch.cuda.get_device_name(0)
        gpu_memory = torch.cuda.get_device_properties(0).total_memory / 1024**3
        print(f"\n{'='*60}")
        print(f"GPU: {gpu_name}")
        print(f"显存: {gpu_memory:.2f} GB")
        print(f"CUDA 版本: {torch.version.cuda}")
        print(f"{'='*60}\n")
        return True
    else:
        print("警告: 未检测到 GPU，将使用 CPU 训练（速度很慢）")
        return False


def train():
    parser = argparse.ArgumentParser(description="训练语音助手模型")
    
    # 数据配置
    parser.add_argument("--dataset", type=str, 
                        default="d:/temp/pojie/phase53_clean.jsonl",
                        help="训练数据路径")
    
    # 模型配置
    parser.add_argument("--base_model", type=str,
                        default="d:/temp/pojie/models/Qwen2.5-0.5B-Instruct",
                        help="基础模型路径")
    parser.add_argument("--output_dir", type=str,
                        default="d:/temp/pojie/models/qwen_finetuned",
                        help="输出目录")
    
    # 训练配置（针对 RTX 5080 16GB 优化）
    parser.add_argument("--epochs", type=int, default=3,
                        help="训练轮数")
    parser.add_argument("--batch_size", type=int, default=16,
                        help="批次大小（5080 16GB 可用 16）")
    parser.add_argument("--grad_accum", type=int, default=2,
                        help="梯度累积步数（等效 batch 32）")
    parser.add_argument("--lr", type=float, default=2e-4,
                        help="学习率")
    parser.add_argument("--max_length", type=int, default=512,
                        help="最大序列长度")
    parser.add_argument("--warmup_steps", type=int, default=100,
                        help="预热步数")
    
    # LoRA 配置
    parser.add_argument("--lora_r", type=int, default=32,
                        help="LoRA rank（5080 可用 32）")
    parser.add_argument("--lora_alpha", type=int, default=64,
                        help="LoRA alpha")
    parser.add_argument("--lora_dropout", type=float, default=0.05,
                        help="LoRA dropout")
    
    # 其他配置
    parser.add_argument("--save_steps", type=int, default=500,
                        help="每多少步保存检查点")
    parser.add_argument("--eval_steps", type=int, default=500,
                        help="每多少步评估")
    parser.add_argument("--logging_steps", type=int, default=10,
                        help="每多少步记录日志")
    parser.add_argument("--fp16", action="store_true", default=True,
                        help="使用 FP16 混合精度")
    parser.add_argument("--bf16", action="store_true", default=False,
                        help="使用 BF16 混合精度（需要 Ampere+ GPU）")
    
    args = parser.parse_args()
    
    # 打印 GPU 信息
    has_gpu = print_gpu_info()
    
    # 设置设备
    device = "cuda" if torch.cuda.is_available() else "cpu"
    print(f"使用设备: {device}\n")
    
    # 创建输出目录
    os.makedirs(args.output_dir, exist_ok=True)
    print(f"输出目录: {args.output_dir}\n")
    
    # 加载 tokenizer
    print(f"加载 Tokenizer: {args.base_model}")
    tokenizer = AutoTokenizer.from_pretrained(
        args.base_model, 
        trust_remote_code=True,
        padding_side="right"
    )
    if tokenizer.pad_token is None:
        tokenizer.pad_token = tokenizer.eos_token
    print("Tokenizer 加载完成\n")
    
    # 加载基础模型
    print(f"加载基础模型: {args.base_model}")
    print("这可能需要几分钟...")
    
    # 根据 GPU 选择加载精度
    # 对于 LoRA 训练，建议加载为 FP32，让 Trainer 处理混合精度
    torch_dtype = torch.float32
    print("使用 FP32 加载模型（Trainer 会自动处理混合精度）")
    
    model = AutoModelForCausalLM.from_pretrained(
        args.base_model,
        trust_remote_code=True,
        torch_dtype=torch_dtype,
        device_map="auto",
        low_cpu_mem_usage=True
    )
    print(f"模型加载完成，参数数量: {sum(p.numel() for p in model.parameters()) / 1e6:.2f}M\n")
    
    # 配置 LoRA
    print("配置 LoRA...")
    lora_config = LoraConfig(
        r=args.lora_r,
        lora_alpha=args.lora_alpha,
        target_modules=[
            "q_proj", "k_proj", "v_proj", "o_proj",
            "gate_proj", "up_proj", "down_proj"
        ],
        lora_dropout=args.lora_dropout,
        bias="none",
        task_type=TaskType.CAUSAL_LM
    )
    
    model = get_peft_model(model, lora_config)
    model.print_trainable_parameters()
    print()
    
    # 加载数据集
    print("加载数据集...")
    dataset = VoiceAssistantDataset(args.dataset, tokenizer, args.max_length)
    
    if len(dataset) == 0:
        print("错误: 数据集为空!")
        return
    
    # 划分训练集和验证集（90% / 10%）
    train_size = int(0.9 * len(dataset))
    eval_size = len(dataset) - train_size
    train_dataset, eval_dataset = torch.utils.data.random_split(
        dataset, [train_size, eval_size]
    )
    print(f"训练集: {len(train_dataset)} 条")
    print(f"验证集: {len(eval_dataset)} 条\n")
    
    # 数据整理器
    data_collator = DataCollatorForSeq2Seq(
        tokenizer=tokenizer,
        model=model,
        padding=True,
        return_tensors="pt"
    )
    
    # 训练参数（针对 RTX 5080 优化）
    timestamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    run_name = f"qwen05b_lora_r{args.lora_r}_{timestamp}"
    
    training_args = TrainingArguments(
        output_dir=os.path.join(args.output_dir, run_name),
        num_train_epochs=args.epochs,
        per_device_train_batch_size=args.batch_size,
        per_device_eval_batch_size=args.batch_size,
        gradient_accumulation_steps=args.grad_accum,
        learning_rate=args.lr,
        warmup_steps=args.warmup_steps,
        logging_steps=args.logging_steps,
        save_steps=args.save_steps,
        eval_steps=args.eval_steps,
        eval_strategy="steps",
        save_strategy="steps",
        save_total_limit=3,
        load_best_model_at_end=True,
        metric_for_best_model="eval_loss",
        greater_is_better=False,
        fp16=args.fp16 and not args.bf16,
        bf16=args.bf16,
        optim="adamw_torch",
        lr_scheduler_type="cosine",
        report_to="none",  # 不使用 wandb/tensorboard
        remove_unused_columns=False,
        dataloader_num_workers=4,
        dataloader_pin_memory=True,
    )
    
    # 创建 Trainer
    print("创建 Trainer...")
    trainer = Trainer(
        model=model,
        args=training_args,
        train_dataset=train_dataset,
        eval_dataset=eval_dataset,
        data_collator=data_collator,
        callbacks=[EarlyStoppingCallback(early_stopping_patience=3)]
    )
    
    # 开始训练
    print(f"\n{'='*60}")
    print(f"开始训练: {run_name}")
    print(f"Epochs: {args.epochs}")
    print(f"Batch Size: {args.batch_size} x {args.grad_accum} = {args.batch_size * args.grad_accum}")
    print(f"Learning Rate: {args.lr}")
    print(f"LoRA Rank: {args.lora_r}")
    print(f"{'='*60}\n")
    
    start_time = time.time()
    trainer.train()
    train_time = time.time() - start_time
    
    print(f"\n训练完成! 耗时: {train_time/60:.2f} 分钟")
    
    # 保存最终模型
    final_output_dir = os.path.join(args.output_dir, f"{run_name}_final")
    print(f"\n保存 LoRA 模型到: {final_output_dir}")
    model.save_pretrained(final_output_dir)
    tokenizer.save_pretrained(final_output_dir)
    
    # 合并 LoRA 权重并保存
    print("\n合并 LoRA 权重...")
    merged_output_dir = os.path.join(args.output_dir, f"{run_name}_merged")
    os.makedirs(merged_output_dir, exist_ok=True)
    
    # 加载基础模型并合并
    base_model = AutoModelForCausalLM.from_pretrained(
        args.base_model,
        trust_remote_code=True,
        torch_dtype=torch.float16,
        device_map="auto"
    )
    merged_model = PeftModel.from_pretrained(base_model, final_output_dir)
    merged_model = merged_model.merge_and_unload()
    
    print(f"保存合并后的模型到: {merged_output_dir}")
    merged_model.save_pretrained(merged_output_dir)
    tokenizer.save_pretrained(merged_output_dir)
    
    # 保存训练信息
    info = {
        "run_name": run_name,
        "base_model": args.base_model,
        "dataset": args.dataset,
        "train_samples": len(train_dataset),
        "eval_samples": len(eval_dataset),
        "epochs": args.epochs,
        "batch_size": args.batch_size,
        "grad_accum": args.grad_accum,
        "effective_batch_size": args.batch_size * args.grad_accum,
        "learning_rate": args.lr,
        "lora_r": args.lora_r,
        "lora_alpha": args.lora_alpha,
        "max_length": args.max_length,
        "train_time_minutes": train_time / 60,
        "final_model": merged_output_dir
    }
    
    info_path = os.path.join(args.output_dir, f"{run_name}_info.json")
    with open(info_path, "w", encoding="utf-8") as f:
        json.dump(info, f, indent=2, ensure_ascii=False)
    
    print(f"\n{'='*60}")
    print(f"全部完成!")
    print(f"LoRA 模型: {final_output_dir}")
    print(f"合并模型: {merged_output_dir}")
    print(f"训练信息: {info_path}")
    print(f"{'='*60}\n")


if __name__ == "__main__":
    train()
