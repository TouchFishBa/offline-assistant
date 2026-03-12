#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
测试训练好的模型
使用 HuggingFace 格式直接加载
"""

import torch
from transformers import AutoTokenizer, AutoModelForCausalLM
import re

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


def load_model(model_path):
    """加载模型"""
    print(f"加载模型: {model_path}")
    
    tokenizer = AutoTokenizer.from_pretrained(model_path, trust_remote_code=True)
    model = AutoModelForCausalLM.from_pretrained(
        model_path,
        trust_remote_code=True,
        torch_dtype=torch.float16,
        device_map="auto"
    )
    
    print("模型加载完成!")
    return tokenizer, model


def generate_response(tokenizer, model, user_input, max_new_tokens=128):
    """生成回复"""
    
    # 构建 prompt
    prompt = f"<|im_start|>system\n{SYSTEM_PROMPT}<|im_end|>\n"
    prompt += f"<|im_start|>user\n{user_input}<|im_end|>\n"
    prompt += "<|im_start|>assistant\n"
    
    # Tokenize
    inputs = tokenizer(prompt, return_tensors="pt").to(model.device)
    
    # 生成
    with torch.no_grad():
        outputs = model.generate(
            **inputs,
            max_new_tokens=max_new_tokens,
            temperature=0.1,
            top_p=0.9,
            do_sample=True,
            pad_token_id=tokenizer.pad_token_id,
            eos_token_id=tokenizer.convert_tokens_to_ids("<|im_end|>")
        )
    
    # 解码
    response = tokenizer.decode(outputs[0], skip_special_tokens=False)
    
    # 提取 assistant 部分
    assistant_start = response.find("<|im_start|>assistant\n")
    if assistant_start != -1:
        response = response[assistant_start + len("<|im_start|>assistant\n"):]
        response = response.replace("<|im_end|>", "").strip()
    
    return response


def parse_command(output):
    """解析命令"""
    # [FIN] 金额 | 类别 | 物品 | 时间
    fin_match = re.search(r'\[FIN\]\s*(\d+(?:\.\d+)?)\s*\|\s*([^|]+)\s*\|\s*([^|]+)(?:\s*\|\s*([^\n]+))?', output)
    if fin_match:
        return {
            'type': 'FIN',
            'amount': float(fin_match.group(1)),
            'category': fin_match.group(2).strip(),
            'item': fin_match.group(3).strip(),
            'time': fin_match.group(4).strip() if fin_match.group(4) else None
        }
    
    # [TODO] 内容 | 时间
    todo_match = re.search(r'\[TODO\]\s*([^|]+)(?:\s*\|\s*([^\n]+))?', output)
    if todo_match:
        return {
            'type': 'TODO',
            'content': todo_match.group(1).strip(),
            'time': todo_match.group(2).strip() if todo_match.group(2) else None
        }
    
    # [NOTE]/[MEDIA]/[TRAVEL]
    note_match = re.search(r'\[(NOTE|MEDIA|TRAVEL)\]\s*([^\n]+)', output)
    if note_match:
        return {
            'type': note_match.group(1),
            'content': note_match.group(2).strip()
        }
    
    return {'type': 'UNKNOWN', 'raw': output}


def main():
    # 模型路径
    model_path = "d:/temp/pojie/models/qwen_finetuned/qwen05b_lora_r16_20260211_135307_merged"
    
    # 加载模型
    tokenizer, model = load_model(model_path)
    
    # 测试用例
    test_cases = [
        "午餐花了35块",
        "明天下午3点开会",
        "今天心情很好",
        "庆余年看到第5集了",
        "查一下这周花了多少钱",
        "早餐15元",
        "帮我记一下晚上8点跑步",
        "今天买了件衣服花了299",
    ]
    
    print("\n" + "="*60)
    print("开始测试模型")
    print("="*60 + "\n")
    
    for i, test_input in enumerate(test_cases, 1):
        print(f"\n测试 {i}/{len(test_cases)}:")
        print(f"输入: {test_input}")
        
        # 生成回复
        response = generate_response(tokenizer, model, test_input)
        print(f"输出: {response}")
        
        # 解析命令
        cmd = parse_command(response)
        print(f"解析: {cmd}")
        print("-" * 60)
    
    print("\n测试完成!")
    
    # 交互模式
    print("\n" + "="*60)
    print("进入交互模式 (输入 'quit' 退出)")
    print("="*60 + "\n")
    
    while True:
        user_input = input("\n请输入: ").strip()
        if user_input.lower() in ['quit', 'exit', 'q']:
            break
        
        if not user_input:
            continue
        
        response = generate_response(tokenizer, model, user_input)
        print(f"模型输出: {response}")
        
        cmd = parse_command(response)
        print(f"解析结果: {cmd}")


if __name__ == "__main__":
    main()
