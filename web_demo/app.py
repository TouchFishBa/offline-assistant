#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
语音助手 Web Demo - FastAPI 后端 (GGUF 版本)
使用 llama-cpp-python 加载 GGUF 格式模型，更适合手机部署
"""

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Optional, List
from llama_cpp import Llama
import re
import json
from datetime import datetime
import os

app = FastAPI(title="离线语音助手 API (GGUF)")

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 全局变量
llm = None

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


class ChatInput(BaseModel):
    text: str


class ChatResponse(BaseModel):
    success: bool
    raw_response: str
    parsed_command: dict
    message: str


def load_model():
    """加载 GGUF 格式模型"""
    global llm
    
    # 使用 GGUF 模型 - 优先使用 q8_0 (8位量化，平衡速度和精度)
    model_path = "d:/temp/pojie/models/v3_q8.gguf"
    
    # 如果 q8 不存在，尝试 f16
    if not os.path.exists(model_path):
        model_path = "d:/temp/pojie/models/v3_f16.gguf"
    
    if not os.path.exists(model_path):
        raise FileNotFoundError(f"找不到 GGUF 模型文件: {model_path}")
    
    print(f"正在加载 GGUF 模型: {model_path}")
    
    # 使用 llama-cpp-python 加载 GGUF 模型
    llm = Llama(
        model_path=model_path,
        n_ctx=2048,           # 上下文长度
        n_threads=4,          # CPU 线程数
        n_batch=512,          # 批处理大小
        verbose=False,
        use_mlock=False,      # 不锁定内存（Windows 兼容性）
        seed=42,              # 固定种子
    )
    
    print("GGUF 模型加载完成!")


def generate_response(user_input: str) -> str:
    """使用 GGUF 模型生成回复"""
    # 构建 prompt (Qwen 格式)
    prompt = f"<|im_start|>system\n{SYSTEM_PROMPT}<|im_end|>\n"
    prompt += f"<|im_start|>user\n{user_input}<|im_end|>\n"
    prompt += "<|im_start|>assistant\n"
    
    # 使用 llama-cpp 生成
    output = llm(
        prompt,
        max_tokens=128,       # 最大生成 token 数
        temperature=0.1,      # 低温度，确定性输出
        top_p=0.9,           # 核采样
        repeat_penalty=1.1,   # 重复惩罚
        stop=["<|im_end|>", "<|im_start|>"],  # 停止词
        echo=False
    )
    
    response = output['choices'][0]['text'].strip()
    return response


def parse_command(output: str) -> dict:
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
    
    # [QRY] 维度 | 时间 | 筛选
    qry_match = re.search(r'\[QRY\]\s*([^|]+)\s*\|\s*([^|]+)\s*\|\s*([^\n]+)', output)
    if qry_match:
        return {
            'type': 'QRY',
            'dimension': qry_match.group(1).strip(),
            'time': qry_match.group(2).strip(),
            'filter': qry_match.group(3).strip()
        }
    
    # [LOOKUP] 类型 | 关键词 | 目标
    lookup_match = re.search(r'\[LOOKUP\]\s*([^|]+)\s*\|\s*([^|]+)\s*\|\s*([^\n]+)', output)
    if lookup_match:
        return {
            'type': 'LOOKUP',
            'lookup_type': lookup_match.group(1).strip(),
            'keyword': lookup_match.group(2).strip(),
            'target': lookup_match.group(3).strip()
        }
    
    # [MOD] 目标 | 变更
    mod_match = re.search(r'\[MOD\]\s*([^|]+)\s*\|\s*([^\n]+)', output)
    if mod_match:
        return {
            'type': 'MOD',
            'target': mod_match.group(1).strip(),
            'change': mod_match.group(2).strip()
        }
    
    return {'type': 'UNKNOWN', 'raw': output}


def execute_command(cmd: dict) -> str:
    """执行命令（模拟）"""
    if cmd['type'] == 'FIN':
        return f"✅ 已记录：{cmd['category']} - {cmd['item']} ¥{cmd['amount']}"
    elif cmd['type'] == 'TODO':
        return f"✅ 已添加待办：{cmd['content']}" + (f" ({cmd['time']})" if cmd['time'] else "")
    elif cmd['type'] in ['NOTE', 'MEDIA', 'TRAVEL']:
        return f"✅ 已记录笔记：{cmd['content']}"
    elif cmd['type'] == 'QRY':
        return f"🔍 查询：{cmd['dimension']} | {cmd['time']} | {cmd['filter']}"
    elif cmd['type'] == 'LOOKUP':
        return f"🔍 追溯：{cmd['lookup_type']} | {cmd['keyword']}"
    elif cmd['type'] == 'MOD':
        return f"✏️ 修改：{cmd['target']} -> {cmd['change']}"
    else:
        return f"📝 原始输出：{cmd.get('raw', '')}"


@app.on_event("startup")
async def startup_event():
    """启动时加载模型"""
    load_model()


@app.post("/chat", response_model=ChatResponse)
async def chat(input_data: ChatInput):
    """处理用户输入"""
    try:
        # 生成回复
        response = generate_response(input_data.text)
        
        # 解析命令
        cmd = parse_command(response)
        
        # 执行命令
        message = execute_command(cmd)
        
        return ChatResponse(
            success=True,
            raw_response=response,
            parsed_command=cmd,
            message=message
        )
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/")
async def root():
    """根路径，返回前端页面"""
    return {
        "message": "语音助手 API 运行中 (GGUF 版本)",
        "docs": "/docs",
        "model_type": "GGUF",
        "model_path": "v3_q8.gguf 或 v3_f16.gguf"
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
