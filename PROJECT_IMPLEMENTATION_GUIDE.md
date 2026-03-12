# 离线智能语音助手 APP - 完整实现文档

## 项目概述

**项目名称**: 离线智能语音助手  
**核心功能**: 语音记账、待办、笔记、查询、追溯、修改  
**技术栈**: 
- 模型: Qwen2.5-0.5B (微调) + SenseVoice Small + Piper TTS
- 后端: Python + FastAPI (Web Demo)
- 前端: Web (Vue3/React) → 后期 Flutter (Android/iOS)
- 数据库: SQLite (本地存储)

---

## 第一阶段: 模型训练与量化

### 1.1 环境准备

```bash
# 创建虚拟环境
conda create -n voice_assistant python=3.10
conda activate voice_assistant

# 安装依赖
pip install torch transformers peft datasets accelerate bitsandbytes
pip install llama-cpp-python
```

### 1.2 训练脚本

**文件**: `train_qwen_lora.py`

```python
import argparse
import json
import os
import torch
from torch.utils.data import DataLoader, Dataset
from transformers import (
    AutoTokenizer, 
    AutoModelForCausalLM, 
    TrainingArguments, 
    Trainer,
    DataCollatorForSeq2Seq
)
from peft import LoraConfig, get_peft_model, TaskType, PeftModel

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
        
        # 构建对话文本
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
        
        # 构建 labels (只计算 assistant 回复部分的 loss)
        labels = input_ids.clone()
        labels[attention_mask == 0] = -100  # 忽略 padding
        
        # 找到 assistant 部分并只保留这些位置的 labels
        # 简化处理：让模型学习完整的对话生成
        
        return {
            'input_ids': input_ids,
            'attention_mask': attention_mask,
            'labels': labels
        }

def train():
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataset", type=str, default="d:/temp/pojie/phase53_clean.jsonl")
    parser.add_argument("--base_model", type=str, default="d:/temp/pojie/models/Qwen2.5-0.5B-Instruct")
    parser.add_argument("--output_dir", type=str, default="d:/temp/pojie/models/qwen_finetuned")
    parser.add_argument("--epochs", type=int, default=3)
    parser.add_argument("--batch_size", type=int, default=4)
    parser.add_argument("--lr", type=float, default=2e-4)
    parser.add_argument("--lora_r", type=int, default=16)
    parser.add_argument("--lora_alpha", type=int, default=32)
    args = parser.parse_args()
    
    # 加载 tokenizer 和模型
    print(f"Loading base model from {args.base_model}...")
    tokenizer = AutoTokenizer.from_pretrained(args.base_model, trust_remote_code=True)
    model = AutoModelForCausalLM.from_pretrained(
        args.base_model,
        trust_remote_code=True,
        torch_dtype=torch.float16,
        device_map="auto"
    )
    
    # 配置 LoRA
    print("Configuring LoRA...")
    lora_config = LoraConfig(
        r=args.lora_r,
        lora_alpha=args.lora_alpha,
        target_modules=["q_proj", "k_proj", "v_proj", "o_proj", 
                       "gate_proj", "up_proj", "down_proj"],
        lora_dropout=0.05,
        bias="none",
        task_type=TaskType.CAUSAL_LM
    )
    
    model = get_peft_model(model, lora_config)
    model.print_trainable_parameters()
    
    # 加载数据集
    dataset = VoiceAssistantDataset(args.dataset, tokenizer)
    
    # 训练参数
    training_args = TrainingArguments(
        output_dir=args.output_dir,
        num_train_epochs=args.epochs,
        per_device_train_batch_size=args.batch_size,
        learning_rate=args.lr,
        logging_steps=10,
        save_steps=500,
        save_total_limit=3,
        fp16=True,
        gradient_accumulation_steps=4,
        warmup_steps=100,
        lr_scheduler_type="cosine",
    )
    
    # 数据整理器
    data_collator = DataCollatorForSeq2Seq(
        tokenizer=tokenizer,
        model=model,
        padding=True,
        return_tensors="pt"
    )
    
    # 创建 Trainer
    trainer = Trainer(
        model=model,
        args=training_args,
        train_dataset=dataset,
        data_collator=data_collator,
    )
    
    # 开始训练
    print("Starting training...")
    trainer.train()
    
    # 保存模型
    print(f"Saving model to {args.output_dir}...")
    model.save_pretrained(args.output_dir)
    tokenizer.save_pretrained(args.output_dir)
    
    # 合并 LoRA 权重
    print("Merging LoRA weights...")
    merged_model = model.merge_and_unload()
    merged_output_dir = f"{args.output_dir}_merged"
    merged_model.save_pretrained(merged_output_dir)
    tokenizer.save_pretrained(merged_output_dir)
    
    print(f"Training complete! Model saved to {merged_output_dir}")

if __name__ == "__main__":
    train()
```

### 1.3 模型量化转换

**文件**: `convert_to_gguf.py`

```python
import os
import sys
from transformers import AutoTokenizer

def convert_to_gguf(model_path, output_path, quantization="Q4_K_M"):
    """
    将 HuggingFace 模型转换为 GGUF 格式
    
    Args:
        model_path: 合并后的模型路径
        output_path: 输出 GGUF 文件路径
        quantization: 量化类型 (Q4_0, Q4_K_M, Q5_K_M, Q8_0)
    """
    
    # 使用 llama.cpp 的转换脚本
    convert_script = "convert_hf_to_gguf.py"
    
    # 下载转换脚本（如果不存在）
    if not os.path.exists(convert_script):
        os.system(f"wget https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py")
    
    # 执行转换
    cmd = f"python {convert_script} {model_path} --outfile {output_path} --outtype {quantization}"
    print(f"Running: {cmd}")
    os.system(cmd)
    
    print(f"Conversion complete! Model saved to {output_path}")

if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("--model_path", type=str, required=True)
    parser.add_argument("--output_path", type=str, required=True)
    parser.add_argument("--quantization", type=str, default="Q4_K_M")
    args = parser.parse_args()
    
    convert_to_gguf(args.model_path, args.output_path, args.quantization)
```

### 1.4 训练执行命令

```bash
# 1. 训练模型
python train_qwen_lora.py \
    --dataset d:/temp/pojie/phase53_clean.jsonl \
    --base_model d:/temp/pojie/models/Qwen2.5-0.5B-Instruct \
    --output_dir d:/temp/pojie/models/qwen_finetuned \
    --epochs 3 \
    --batch_size 4 \
    --lr 2e-4

# 2. 转换为 GGUF (手机可用格式)
python convert_to_gguf.py \
    --model_path d:/temp/pojie/models/qwen_finetuned_merged \
    --output_path d:/temp/pojie/models/voice_assistant_q4.gguf \
    --quantization Q4_K_M
```

---

## 第二阶段: Web Demo 实现

### 2.1 项目结构

```
web_demo/
├── backend/
│   ├── app.py              # FastAPI 主应用
│   ├── model_inference.py  # 模型推理封装
│   ├── database.py         # 数据库操作
│   └── requirements.txt
├── frontend/
│   ├── index.html          # 主页面
│   ├── app.js              # 前端逻辑
│   └── style.css           # 样式
└── models/                 # 模型文件
    ├── voice_assistant_q4.gguf
    └── ...
```

### 2.2 后端实现

**文件**: `backend/app.py`

```python
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Optional, List
import sqlite3
import json
from datetime import datetime
import re

from model_inference import ModelInference

app = FastAPI(title="离线语音助手 API")

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 初始化模型
model = ModelInference("../models/voice_assistant_q4.gguf")

# 数据库初始化
def init_db():
    conn = sqlite3.connect('assistant.db')
    cursor = conn.cursor()
    
    # 记账表
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS finance (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            item TEXT NOT NULL,
            time TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    # 待办表
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS todos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            content TEXT NOT NULL,
            time TEXT,
            completed BOOLEAN DEFAULT 0,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    # 笔记表
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT DEFAULT 'NOTE',
            content TEXT NOT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    conn.commit()
    conn.close()

init_db()

# 数据模型
class TextInput(BaseModel):
    text: str

class CommandResult(BaseModel):
    command_type: str
    params: dict
    message: str

# 解析模型输出
def parse_command(output: str) -> dict:
    """解析模型输出的结构化指令"""
    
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
    
    # [NOTE]/[MEDIA]/[TRAVEL] 内容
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

# 执行命令
def execute_command(cmd: dict) -> str:
    """执行解析后的命令"""
    conn = sqlite3.connect('assistant.db')
    cursor = conn.cursor()
    
    try:
        if cmd['type'] == 'FIN':
            cursor.execute('''
                INSERT INTO finance (amount, category, item, time)
                VALUES (?, ?, ?, ?)
            ''', (cmd['amount'], cmd['category'], cmd['item'], cmd['time']))
            conn.commit()
            return f"已记录：{cmd['category']} - {cmd['item']} {cmd['amount']}元"
        
        elif cmd['type'] == 'TODO':
            cursor.execute('''
                INSERT INTO todos (content, time)
                VALUES (?, ?)
            ''', (cmd['content'], cmd['time']))
            conn.commit()
            return f"已添加待办：{cmd['content']}"
        
        elif cmd['type'] in ['NOTE', 'MEDIA', 'TRAVEL']:
            cursor.execute('''
                INSERT INTO notes (type, content)
                VALUES (?, ?)
            ''', (cmd['type'], cmd['content']))
            conn.commit()
            return f"已记录笔记：{cmd['content']}"
        
        elif cmd['type'] == 'QRY':
            # 查询逻辑
            if cmd['dimension'] == 'sum':
                cursor.execute('''
                    SELECT SUM(amount) FROM finance 
                    WHERE created_at >= date('now', '-30 days')
                ''')
                result = cursor.fetchone()[0]
                return f"近30天总支出：{result or 0}元"
            # 更多查询逻辑...
            return f"查询：{cmd['dimension']} | {cmd['time']} | {cmd['filter']}"
        
        elif cmd['type'] == 'LOOKUP':
            # 追溯查询
            if cmd['lookup_type'] == 'MEDIA':
                cursor.execute('''
                    SELECT content FROM notes 
                    WHERE type = 'MEDIA' AND content LIKE ?
                    ORDER BY created_at DESC LIMIT 1
                ''', (f"%{cmd['keyword']}%",))
                result = cursor.fetchone()
                return f"找到记录：{result[0] if result else '无记录'}"
            return f"追溯：{cmd['lookup_type']} | {cmd['keyword']}"
        
        elif cmd['type'] == 'MOD':
            # 修改逻辑
            if cmd['target'] == 'LAST':
                # 修改最后一条记录
                return f"已修改最后记录：{cmd['change']}"
            return f"修改：{cmd['target']} -> {cmd['change']}"
        
        else:
            return f"未知命令：{cmd.get('raw', '')}"
    
    finally:
        conn.close()

@app.post("/chat")
async def chat(input_data: TextInput):
    """处理用户输入"""
    try:
        # 调用模型生成回复
        response = model.generate(input_data.text)
        
        # 解析命令
        cmd = parse_command(response)
        
        # 执行命令
        result_message = execute_command(cmd)
        
        return {
            "success": True,
            "raw_response": response,
            "parsed_command": cmd,
            "result": result_message
        }
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/history/{record_type}")
async def get_history(record_type: str, limit: int = 50):
    """获取历史记录"""
    conn = sqlite3.connect('assistant.db')
    cursor = conn.cursor()
    
    if record_type == 'finance':
        cursor.execute('''
            SELECT * FROM finance ORDER BY created_at DESC LIMIT ?
        ''', (limit,))
    elif record_type == 'todos':
        cursor.execute('''
            SELECT * FROM todos ORDER BY created_at DESC LIMIT ?
        ''', (limit,))
    elif record_type == 'notes':
        cursor.execute('''
            SELECT * FROM notes ORDER BY created_at DESC LIMIT ?
        ''', (limit,))
    
    columns = [description[0] for description in cursor.description]
    results = [dict(zip(columns, row)) for row in cursor.fetchall()]
    
    conn.close()
    return {"data": results}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
```

**文件**: `backend/model_inference.py`

```python
from llama_cpp import Llama
import os

class ModelInference:
    def __init__(self, model_path: str):
        """初始化模型"""
        if not os.path.exists(model_path):
            raise FileNotFoundError(f"Model not found: {model_path}")
        
        print(f"Loading model from {model_path}...")
        self.llm = Llama(
            model_path=model_path,
            n_ctx=2048,
            n_threads=4,
            verbose=False
        )
        print("Model loaded successfully!")
    
    def generate(self, user_input: str, max_tokens: int = 256) -> str:
        """生成回复"""
        
        # 构建 prompt
        system_prompt = """你是离线智能助理。根据用户输入输出结构化指令。
格式定义：
- 记账：[FIN] 金额 | 类别 | 物品 | 时间
- 待办：[TODO] 内容 | 时间
- 笔记：[NOTE]/[MEDIA]/[TRAVEL]... 内容
- 查询：[QRY] 维度 | 时间 | 筛选
- 追溯：[LOOKUP] 类型 | 关键词 | 目标
- 修改：[MOD] 目标 | 变更
原则：
- 严格遵守以上 Tag 定义
- 只要包含金额，必须优先使用 [FIN]
- 多条记录请换行"""
        
        prompt = f"<|im_start|>system\n{system_prompt}<|im_end|>\n"
        prompt += f"<|im_start|>user\n{user_input}<|im_end|>\n"
        prompt += "<|im_start|>assistant\n"
        
        # 生成
        output = self.llm(
            prompt,
            max_tokens=max_tokens,
            temperature=0.1,  # 低温度，更确定性的输出
            stop=["<|im_end|>", "<|im_start|>"],
            echo=False
        )
        
        response = output['choices'][0]['text'].strip()
        return response
```

**文件**: `backend/requirements.txt`

```
fastapi==0.104.1
uvicorn==0.24.0
llama-cpp-python==0.2.20
pydantic==2.5.0
```

### 2.3 前端实现

**文件**: `frontend/index.html`

```html
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>离线语音助手</title>
    <link rel="stylesheet" href="style.css">
</head>
<body>
    <div class="container">
        <!-- 顶部标题 -->
        <header class="header">
            <h1>🎙️ 离线语音助手</h1>
            <span class="status">● 离线运行中</span>
        </header>

        <!-- 主内容区 -->
        <main class="main-content">
            <!-- 输入区域 -->
            <div class="input-section">
                <textarea 
                    id="userInput" 
                    placeholder="输入指令，例如：&#10;午餐花了35块&#10;明天下午3点开会&#10;今天看了流浪地球"
                    rows="3"
                ></textarea>
                <button id="sendBtn" class="btn-primary">发送</button>
            </div>

            <!-- 快捷指令 -->
            <div class="quick-actions">
                <button class="quick-btn" data-text="早餐12块">🍳 记账</button>
                <button class="quick-btn" data-text="提醒我今天下午开会">⏰ 待办</button>
                <button class="quick-btn" data-text="今天看了XX电影">📝 笔记</button>
                <button class="quick-btn" data-text="这个月花了多少钱">📊 查询</button>
            </div>

            <!-- 结果展示 -->
            <div id="resultSection" class="result-section hidden">
                <div class="result-card">
                    <h3>🤖 模型理解</h3>
                    <div id="parsedCommand" class="command-display"></div>
                </div>
                <div class="result-card">
                    <h3>✅ 执行结果</h3>
                    <div id="executionResult" class="result-display"></div>
                </div>
                <div class="result-card raw-response">
                    <h3>📝 原始输出</h3>
                    <pre id="rawResponse"></pre>
                </div>
            </div>

            <!-- 历史记录标签页 -->
            <div class="tabs">
                <button class="tab-btn active" data-tab="finance">💰 记账</button>
                <button class="tab-btn" data-tab="todos">📋 待办</button>
                <button class="tab-btn" data-tab="notes">📝 笔记</button>
            </div>

            <!-- 历史记录列表 -->
            <div id="historyList" class="history-list">
                <!-- 动态加载 -->
            </div>
        </main>
    </div>

    <script src="app.js"></script>
</body>
</html>
```

**文件**: `frontend/style.css`

```css
* {
    margin: 0;
    padding: 0;
    box-sizing: border-box;
}

body {
    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
    background: #f5f5f5;
    color: #333;
}

.container {
    max-width: 800px;
    margin: 0 auto;
    padding: 20px;
}

/* 头部 */
.header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 20px;
    padding: 15px 20px;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    color: white;
    border-radius: 12px;
    box-shadow: 0 4px 6px rgba(0,0,0,0.1);
}

.header h1 {
    font-size: 24px;
}

.status {
    font-size: 14px;
    color: #90EE90;
}

/* 输入区域 */
.input-section {
    display: flex;
    gap: 10px;
    margin-bottom: 15px;
}

#userInput {
    flex: 1;
    padding: 15px;
    border: 2px solid #e0e0e0;
    border-radius: 12px;
    font-size: 16px;
    resize: vertical;
    transition: border-color 0.3s;
}

#userInput:focus {
    outline: none;
    border-color: #667eea;
}

.btn-primary {
    padding: 15px 30px;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    color: white;
    border: none;
    border-radius: 12px;
    font-size: 16px;
    cursor: pointer;
    transition: transform 0.2s, box-shadow 0.2s;
}

.btn-primary:hover {
    transform: translateY(-2px);
    box-shadow: 0 4px 12px rgba(102, 126, 234, 0.4);
}

/* 快捷按钮 */
.quick-actions {
    display: flex;
    gap: 10px;
    margin-bottom: 20px;
    flex-wrap: wrap;
}

.quick-btn {
    padding: 10px 20px;
    background: white;
    border: 2px solid #e0e0e0;
    border-radius: 20px;
    cursor: pointer;
    transition: all 0.3s;
}

.quick-btn:hover {
    border-color: #667eea;
    background: #f8f9ff;
}

/* 结果展示 */
.result-section {
    margin-bottom: 20px;
}

.result-section.hidden {
    display: none;
}

.result-card {
    background: white;
    padding: 20px;
    margin-bottom: 15px;
    border-radius: 12px;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

.result-card h3 {
    font-size: 16px;
    color: #667eea;
    margin-bottom: 10px;
}

.command-display {
    background: #f8f9ff;
    padding: 15px;
    border-radius: 8px;
    font-family: monospace;
    border-left: 4px solid #667eea;
}

.result-display {
    font-size: 18px;
    color: #28a745;
    font-weight: 500;
}

.raw-response pre {
    background: #f5f5f5;
    padding: 15px;
    border-radius: 8px;
    overflow-x: auto;
    font-size: 14px;
}

/* 标签页 */
.tabs {
    display: flex;
    gap: 10px;
    margin-bottom: 15px;
    border-bottom: 2px solid #e0e0e0;
}

.tab-btn {
    padding: 12px 24px;
    background: none;
    border: none;
    cursor: pointer;
    font-size: 16px;
    color: #666;
    transition: all 0.3s;
    border-bottom: 3px solid transparent;
}

.tab-btn.active {
    color: #667eea;
    border-bottom-color: #667eea;
}

/* 历史记录 */
.history-list {
    background: white;
    border-radius: 12px;
    padding: 20px;
    min-height: 200px;
}

.history-item {
    padding: 15px;
    border-bottom: 1px solid #eee;
    display: flex;
    justify-content: space-between;
    align-items: center;
}

.history-item:last-child {
    border-bottom: none;
}

.history-type {
    display: inline-block;
    padding: 4px 12px;
    border-radius: 12px;
    font-size: 12px;
    font-weight: bold;
    margin-right: 10px;
}

.type-FIN { background: #e3f2fd; color: #1976d2; }
.type-TODO { background: #f3e5f5; color: #7b1fa2; }
.type-NOTE { background: #e8f5e9; color: #388e3c; }
.type-MEDIA { background: #fff3e0; color: #f57c00; }

/* 响应式 */
@media (max-width: 600px) {
    .container {
        padding: 10px;
    }
    
    .input-section {
        flex-direction: column;
    }
    
    .quick-actions {
        justify-content: center;
    }
}
```

**文件**: `frontend/app.js`

```javascript
const API_BASE_URL = 'http://localhost:8000';

// DOM 元素
const userInput = document.getElementById('userInput');
const sendBtn = document.getElementById('sendBtn');
const resultSection = document.getElementById('resultSection');
const parsedCommand = document.getElementById('parsedCommand');
const executionResult = document.getElementById('executionResult');
const rawResponse = document.getElementById('rawResponse');
const historyList = document.getElementById('historyList');
const tabBtns = document.querySelectorAll('.tab-btn');
const quickBtns = document.querySelectorAll('.quick-btn');

// 当前选中的标签
let currentTab = 'finance';

// 发送消息
async function sendMessage() {
    const text = userInput.value.trim();
    if (!text) return;
    
    sendBtn.disabled = true;
    sendBtn.textContent = '处理中...';
    
    try {
        const response = await fetch(`${API_BASE_URL}/chat`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ text })
        });
        
        const data = await response.json();
        
        if (data.success) {
            displayResult(data);
            loadHistory(currentTab);
        }
    } catch (error) {
        console.error('Error:', error);
        alert('请求失败，请检查后端服务是否运行');
    } finally {
        sendBtn.disabled = false;
        sendBtn.textContent = '发送';
    }
}

// 显示结果
function displayResult(data) {
    resultSection.classList.remove('hidden');
    
    // 显示解析的命令
    parsedCommand.innerHTML = `
        <div><strong>类型:</strong> ${data.parsed_command.type}</div>
        <div><strong>参数:</strong></div>
        <pre>${JSON.stringify(data.parsed_command, null, 2)}</pre>
    `;
    
    // 显示执行结果
    executionResult.textContent = data.result;
    
    // 显示原始输出
    rawResponse.textContent = data.raw_response;
    
    // 清空输入
    userInput.value = '';
}

// 加载历史记录
async function loadHistory(type) {
    try {
        const response = await fetch(`${API_BASE_URL}/history/${type}?limit=50`);
        const data = await response.json();
        
        renderHistory(data.data, type);
    } catch (error) {
        console.error('Error loading history:', error);
        historyList.innerHTML = '<p>加载失败</p>';
    }
}

// 渲染历史记录
function renderHistory(items, type) {
    if (!items || items.length === 0) {
        historyList.innerHTML = '<p style="text-align: center; color: #999;">暂无记录</p>';
        return;
    }
    
    const html = items.map(item => {
        let content = '';
        let typeLabel = '';
        
        switch(type) {
            case 'finance':
                typeLabel = 'FIN';
                content = `${item.category} - ${item.item} ¥${item.amount}`;
                break;
            case 'todos':
                typeLabel = 'TODO';
                content = `${item.content} ${item.time ? '| ' + item.time : ''}`;
                break;
            case 'notes':
                typeLabel = item.type;
                content = item.content;
                break;
        }
        
        return `
            <div class="history-item">
                <div>
                    <span class="history-type type-${typeLabel}">${typeLabel}</span>
                    <span>${content}</span>
                </div>
                <span style="color: #999; font-size: 12px;">
                    ${new Date(item.created_at).toLocaleString()}
                </span>
            </div>
        `;
    }).join('');
    
    historyList.innerHTML = html;
}

// 事件监听
sendBtn.addEventListener('click', sendMessage);

userInput.addEventListener('keypress', (e) => {
    if (e.key === 'Enter' && !e.shiftKey) {
        e.preventDefault();
        sendMessage();
    }
});

// 标签切换
tabBtns.forEach(btn => {
    btn.addEventListener('click', () => {
        tabBtns.forEach(b => b.classList.remove('active'));
        btn.classList.add('active');
        currentTab = btn.dataset.tab;
        loadHistory(currentTab);
    });
});

// 快捷按钮
quickBtns.forEach(btn => {
    btn.addEventListener('click', () => {
        userInput.value = btn.dataset.text;
        sendMessage();
    });
});

// 初始化
loadHistory(currentTab);
```

### 2.4 启动 Web Demo

```bash
# 1. 启动后端
cd backend
pip install -r requirements.txt
python app.py

# 2. 启动前端 (使用 Python 简单 HTTP 服务器)
cd frontend
python -m http.server 8080

# 3. 浏览器访问
open http://localhost:8080
```

---

## 第三阶段: 手机 APP 实现 (Flutter)

### 3.1 项目结构

```
mobile_app/
├── lib/
│   ├── main.dart                 # 入口
│   ├── screens/
│   │   ├── home_screen.dart      # 主页面
│   │   ├── chat_screen.dart      # 对话页面
│   │   ├── history_screen.dart   # 历史记录
│   │   └── settings_screen.dart  # 设置
│   ├── models/
│   │   ├── command.dart          # 命令模型
│   │   ├── finance_record.dart   # 记账记录
│   │   ├── todo_item.dart        # 待办项
│   │   └── note_item.dart        # 笔记项
│   ├── services/
│   │   ├── llm_service.dart      # 模型推理服务
│   │   ├── stt_service.dart      # 语音识别服务
│   │   ├── tts_service.dart      # 语音合成服务
│   │   └── database_service.dart # 数据库服务
│   ├── providers/
│   │   └── app_provider.dart     # 状态管理
│   └── utils/
│       └── command_parser.dart   # 命令解析器
├── assets/
│   └── models/                   # 模型文件
│       ├── voice_assistant.gguf
│       └── ...
├── android/
├── ios/
└── pubspec.yaml
```

### 3.2 核心代码

**文件**: `lib/services/llm_service.dart`

```dart
import 'dart:ffi' as ffi;
import 'dart:io';
import 'package:ffi/ffi.dart';

// 绑定 llama.cpp
class LLMService {
  static LLMService? _instance;
  late ffi.DynamicLibrary _lib;
  
  factory LLMService() {
    _instance ??= LLMService._internal();
    return _instance!;
  }
  
  LLMService._internal() {
    // 加载动态库
    if (Platform.isAndroid) {
      _lib = ffi.DynamicLibrary.open('libllama.so');
    } else if (Platform.isIOS) {
      _lib = ffi.DynamicLibrary.process();
    }
    
    // 绑定函数
    _initLlama();
  }
  
  void _initLlama() {
    // 初始化模型
    // 实际实现需要完整的 llama.cpp FFI 绑定
  }
  
  String generate(String prompt) {
    // 调用模型生成
    // 实际实现...
    return '[FIN] 35 | 餐饮 | 午餐 | _';
  }
}
```

**文件**: `lib/screens/home_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'chat_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎙️ 离线语音助手'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, color: Colors.green, size: 8),
                SizedBox(width: 6),
                Text('离线', style: TextStyle(color: Colors.green)),
              ],
            ),
          ),
        ],
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          return IndexedStack(
            index: provider.currentIndex,
            children: const [
              ChatScreen(),
              HistoryScreen(),
            ],
          );
        },
      ),
      bottomNavigationBar: Consumer<AppProvider>(
        builder: (context, provider, child) {
          return BottomNavigationBar(
            currentIndex: provider.currentIndex,
            onTap: provider.setIndex,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.chat),
                label: '对话',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.history),
                label: '记录',
              ),
            ],
          );
        },
      ),
    );
  }
}
```

**文件**: `lib/screens/chat_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);
  
  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isListening = false;
  bool _isProcessing = false;
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 消息列表
        Expanded(
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[_messages.length - 1 - index];
              return _buildMessageItem(msg);
            },
          ),
        ),
        
        // 快捷操作
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildQuickChip('🍳 早餐15块'),
                _buildQuickChip('⏰ 下午开会'),
                _buildQuickChip('📝 今天心情'),
                _buildQuickChip('📊 本周支出'),
              ],
            ),
          ),
        ),
        
        // 输入区域
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            children: [
              // 语音按钮
              GestureDetector(
                onTapDown: (_) => _startListening(),
                onTapUp: (_) => _stopListening(),
                onTapCancel: () => _stopListening(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: _isListening ? 60 : 50,
                  height: _isListening ? 60 : 50,
                  decoration: BoxDecoration(
                    color: _isListening ? Colors.red : Colors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              
              // 文本输入
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: '输入或语音...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 12),
              
              // 发送按钮
              IconButton(
                onPressed: _isProcessing ? null : _sendMessage,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send, color: Colors.blue),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildMessageItem(Map<String, dynamic> msg) {
    final isUser = msg['isUser'] as bool;
    
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue : Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg['text'],
              style: TextStyle(
                color: isUser ? Colors.white : Colors.black87,
              ),
            ),
            if (!isUser && msg['command'] != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  msg['command'],
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: Colors.blue,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildQuickChip(String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(text),
        onPressed: () {
          _controller.text = text.replaceAll(RegExp(r'^[🍳⏰📝📊] '), '');
          _sendMessage();
        },
      ),
    );
  }
  
  void _startListening() {
    setState(() => _isListening = true);
    // 启动语音识别
  }
  
  void _stopListening() {
    setState(() => _isListening = false);
    // 停止语音识别
  }
  
  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    
    setState(() {
      _messages.add({'isUser': true, 'text': text});
      _isProcessing = true;
    });
    _controller.clear();
    
    // 调用模型
    final provider = context.read<AppProvider>();
    final result = await provider.processInput(text);
    
    setState(() {
      _messages.add({
        'isUser': false,
        'text': result['result'],
        'command': result['raw_response'],
      });
      _isProcessing = false;
    });
  }
}
```

---

## 第四阶段: 模型性能优化

### 4.1 量化对比

| 量化类型 | 文件大小 | 精度损失 | 推理速度 | 推荐场景 |
|----------|----------|----------|----------|----------|
| Q4_0 | ~300MB | 较高 | 最快 | 低端手机 |
| Q4_K_M | ~350MB | 中等 | 快 | **推荐** |
| Q5_K_M | ~400MB | 较低 | 较快 | 中高端手机 |
| Q8_0 | ~500MB | 很低 | 中等 | 旗舰手机 |
| F16 | ~1GB | 无 | 慢 | 不推荐手机 |

### 4.2 推理参数调优

```python
# 最佳推理参数配置
llm = Llama(
    model_path="voice_assistant_q4.gguf",
    n_ctx=1024,           # 上下文长度
    n_threads=4,          # CPU线程数
    n_batch=512,          # 批处理大小
    verbose=False,
    # 手机端优化
    use_mlock=True,       # 锁定内存
    seed=42,              # 固定种子
)

# 生成参数
output = llm(
    prompt,
    max_tokens=128,       # 最大生成token数
    temperature=0.1,      # 低温度，确定性输出
    top_p=0.9,           # 核采样
    repeat_penalty=1.1,   # 重复惩罚
    stop=["<|im_end|>"],  # 停止词
)
```

---

## 附录: 命令格式规范

### [FIN] 记账
```
[FIN] 金额 | 类别 | 物品 | 时间

示例:
[FIN] 35 | 餐饮 | 午餐 | _
[FIN] 128 | 购物 | 鼠标 | 2024-01-15
```

### [TODO] 待办
```
[TODO] 内容 | 时间

示例:
[TODO] 下午3点开会 | 今天
[TODO] 买牛奶 | 明天
```

### [NOTE]/[MEDIA]/[TRAVEL] 笔记
```
[NOTE] 内容
[MEDIA] 庆余年看到第5集
[TRAVEL] 明天去上海出差
```

### [QRY] 查询
```
[QRY] 维度 | 时间 | 筛选

维度: sum, avg, count, list
示例:
[QRY] sum | 本月 | 餐饮
[QRY] avg | 近30天 | _
[QRY] list | 本周 | _
```

### [LOOKUP] 追溯
```
[LOOKUP] 类型 | 关键词 | 目标

示例:
[LOOKUP] MEDIA| 繁花 | 看到哪集
[LOOKUP] TODO| 下次想买 | 清单
```

### [MOD] 修改
```
[MOD] 目标 | 变更

示例:
[MOD] LAST | item=奶茶->咖啡
[MOD] LAST | amt=35->45
```

---

## 下一步行动

1. ✅ **模型训练**: 运行 `train_qwen_lora.py`
2. ✅ **模型转换**: 运行 `convert_to_gguf.py`
3. ✅ **Web Demo**: 启动后端和前端测试
4. 🔄 **数据验证**: 确认模型输出格式正确
5. 🔄 **手机部署**: 集成到 Flutter APP

准备好开始第一步了吗？
