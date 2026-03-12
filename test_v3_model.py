#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
测试 V3 模型 - 新旧数据都要测试
防止模型回退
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
    print(f"加载模型: {model_path}\n")
    tokenizer = AutoTokenizer.from_pretrained(model_path, trust_remote_code=True)
    model = AutoModelForCausalLM.from_pretrained(
        model_path,
        trust_remote_code=True,
        torch_dtype=torch.float16,
        device_map="auto"
    )
    print("模型加载完成!\n")
    return tokenizer, model


def generate_response(tokenizer, model, user_input):
    """生成回复"""
    prompt = f"<|im_start|>system\n{SYSTEM_PROMPT}<|im_end|>\n"
    prompt += f"<|im_start|>user\n{user_input}<|im_end|>\n"
    prompt += "<|im_start|>assistant\n"
    
    inputs = tokenizer(prompt, return_tensors="pt").to(model.device)
    
    with torch.no_grad():
        outputs = model.generate(
            **inputs,
            max_new_tokens=128,
            temperature=0.1,
            top_p=0.9,
            do_sample=True,
            pad_token_id=tokenizer.pad_token_id,
            eos_token_id=tokenizer.convert_tokens_to_ids("<|im_end|>")
        )
    
    response = tokenizer.decode(outputs[0], skip_special_tokens=False)
    assistant_start = response.find("<|im_start|>assistant\n")
    if assistant_start != -1:
        response = response[assistant_start + len("<|im_start|>assistant\n"):]
        response = response.replace("<|im_end|>", "").strip()
    
    return response


def test_case(tokenizer, model, category, test_input, expected_pattern):
    """测试单个用例"""
    response = generate_response(tokenizer, model, test_input)
    
    # 检查是否符合预期模式
    match = re.search(expected_pattern, response)
    status = "✅ PASS" if match else "❌ FAIL"
    
    print(f"[{category}] {status}")
    print(f"  输入: {test_input}")
    print(f"  输出: {response}")
    if not match:
        print(f"  期望: {expected_pattern}")
    print()
    
    return match is not None


def main():
    # 加载 V3 模型
    model_path = "d:/temp/pojie/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
    tokenizer, model = load_model(model_path)
    
    print("="*70)
    print("🆕 V3 新数据测试（本次修复）")
    print("="*70 + "\n")
    
    # V3 新数据测试（小数金额 + 修改金额格式）
    v3_tests = [
        ("小数金额", "包子1.5元", r"\[FIN\] 1\.5 \| 餐饮 \| 包子"),
        ("小数金额", "茶叶蛋2.5元", r"\[FIN\] 2\.5 \| 餐饮 \| 茶叶蛋"),
        ("小数金额", "豆浆1.5元", r"\[FIN\] 1\.5 \| 餐饮 \| 豆浆"),
        ("小数金额", "咖啡9.9元", r"\[FIN\] 9\.9 \| 餐饮 \| 咖啡"),
        ("小数金额", "奶茶12.5元", r"\[FIN\] 12\.5 \| 餐饮 \| 奶茶"),
        ("修改金额格式", "裤子那笔记错了是89元", r"\[MOD\] LAST \| amt=.*->89"),
        ("修改金额格式", "把刚才的35改成45", r"\[MOD\] LAST \| amt=35->45"),
        ("修改金额格式", "把刚才的20改成30", r"\[MOD\] LAST \| amt=20->30"),
        ("修改金额格式", "把15改成25", r"\[MOD\] LAST \| amt=15->25"),
        ("修改金额格式", "把50改成80", r"\[MOD\] LAST \| amt=50->80"),
    ]
    
    v3_pass = 0
    for category, test_input, expected in v3_tests:
        if test_case(tokenizer, model, category, test_input, expected):
            v3_pass += 1
    
    print("="*70)
    print("🔄 V2 数据测试（防止回退）")
    print("="*70 + "\n")
    
    # V2 数据测试
    v2_tests = [
        ("食品词汇", "豆浆3元", r"\[FIN\] 3 \| 餐饮 \| 豆浆"),
        ("食品词汇", "油条2元", r"\[FIN\] 2 \| 餐饮 \| 油条"),
        ("食品词汇", "咖啡15元", r"\[FIN\] 15 \| 餐饮 \| 咖啡"),
        ("食品词汇", "奶茶18元", r"\[FIN\] 18 \| 餐饮 \| 奶茶"),
        ("修改物品", "刚才那条裤子改成衣服", r"\[MOD\] LAST \| item=裤子->衣服"),
        ("修改物品", "把豆浆改成牛奶", r"\[MOD\] LAST \| item=豆浆->牛奶"),
    ]
    
    v2_pass = 0
    for category, test_input, expected in v2_tests:
        if test_case(tokenizer, model, category, test_input, expected):
            v2_pass += 1
    
    print("="*70)
    print("📦 V1 旧数据测试（防止回退）")
    print("="*70 + "\n")
    
    # V1 旧数据测试
    v1_tests = [
        ("记账", "午餐花了35块", r"\[FIN\] 35 \| 餐饮 \| 午餐"),
        ("记账", "早餐15元", r"\[FIN\] 15 \| 餐饮 \| 早餐"),
        ("记账", "今天买了件衣服花了299", r"\[FIN\] 299 \| 购物 \| 衣服"),
        ("待办", "明天下午3点开会", r"\[TODO\] 开会 \| 明天下午3点"),
        ("待办", "帮我记一下晚上8点跑步", r"\[TODO\] 跑步 \| 晚上8点"),
        ("笔记", "今天心情很好", r"\[NOTE\] 今天心情很好"),
        ("媒体", "庆余年看到第5集了", r"\[MEDIA\] 庆余年看到第5集了"),
        ("查询", "查一下这周花了多少钱", r"\[QRY\] sum \| 这周"),
        ("修改", "把衣服改成电费", r"\[MOD\] LAST \| item=衣服->电费"),
    ]
    
    v1_pass = 0
    for category, test_input, expected in v1_tests:
        if test_case(tokenizer, model, category, test_input, expected):
            v1_pass += 1
    
    # 总结
    print("="*70)
    print("📊 V3 测试结果汇总")
    print("="*70)
    print(f"V3 新数据: {v3_pass}/{len(v3_tests)} 通过 ({v3_pass/len(v3_tests)*100:.1f}%)")
    print(f"V2 数据:   {v2_pass}/{len(v2_tests)} 通过 ({v2_pass/len(v2_tests)*100:.1f}%)")
    print(f"V1 旧数据: {v1_pass}/{len(v1_tests)} 通过 ({v1_pass/len(v1_tests)*100:.1f}%)")
    print(f"总计: {v3_pass + v2_pass + v1_pass}/{len(v3_tests) + len(v2_tests) + len(v1_tests)} 通过")
    
    total_pass = v3_pass + v2_pass + v1_pass
    total_tests = len(v3_tests) + len(v2_tests) + len(v1_tests)
    
    if total_pass == total_tests:
        print("\n🎉 完美！所有测试都通过了！")
    elif v1_pass >= len(v1_tests) * 0.9 and v2_pass >= len(v2_tests) * 0.9:
        print("\n✅ 模型表现良好，没有明显回退！")
    elif v1_pass < len(v1_tests) * 0.8 or v2_pass < len(v2_tests) * 0.8:
        print("\n⚠️ 旧数据表现下降，可能存在回退！")
    else:
        print("\n⚠️ 部分新数据未通过，可能需要更多训练数据。")


if __name__ == "__main__":
    main()
