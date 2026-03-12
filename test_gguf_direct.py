#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
直接测试 GGUF 模型 - 完全离线，无需后端服务
"""

from llama_cpp import Llama
import os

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


def load_gguf_model():
    """加载 GGUF 模型"""
    model_path = "d:/temp/pojie/models/v3_q8.gguf"
    
    if not os.path.exists(model_path):
        model_path = "d:/temp/pojie/models/v3_f16.gguf"
    
    print(f"正在加载 GGUF 模型: {model_path}")
    
    llm = Llama(
        model_path=model_path,
        n_ctx=2048,
        n_threads=4,
        verbose=False,
        seed=42,
    )
    
    print("✅ GGUF 模型加载完成!\n")
    return llm


def chat(llm, user_input: str) -> str:
    """与模型对话"""
    # 构建 prompt
    prompt = f"<|im_start|>system\n{SYSTEM_PROMPT}<|im_end|>\n"
    prompt += f"<|im_start|>user\n{user_input}<|im_end|>\n"
    prompt += "<|im_start|>assistant\n"
    
    # 生成回复
    output = llm(
        prompt,
        max_tokens=128,
        temperature=0.1,
        top_p=0.9,
        repeat_penalty=1.1,
        stop=["<|im_end|>", "<|im_start|>"],
        echo=False
    )
    
    return output['choices'][0]['text'].strip()


def main():
    print("=" * 50)
    print("🎙️ 离线语音助手 - GGUF 模型测试")
    print("=" * 50)
    
    # 加载模型
    llm = load_gguf_model()
    
    # 测试用例
    test_cases = [
        "早餐花了15块",
        "明天下午3点开会",
        "今天看了流浪地球",
        "这周花了多少钱",
    ]
    
    print("📝 自动测试用例:\n")
    for i, test in enumerate(test_cases, 1):
        print(f"{i}. 输入: {test}")
        response = chat(llm, test)
        print(f"   输出: {response}\n")
    
    # 交互模式
    print("=" * 50)
    print("💬 进入交互模式 (输入 'quit' 退出)")
    print("=" * 50)
    
    while True:
        user_input = input("\n你: ").strip()
        if user_input.lower() in ['quit', 'exit', 'q']:
            break
        if not user_input:
            continue
        
        response = chat(llm, user_input)
        print(f"助手: {response}")


if __name__ == "__main__":
    main()
