import argparse
import json
import os
import sys
import time
import datetime
import torch
import torch.nn as nn
import torch.optim as optim
import psutil
from torch.utils.data import DataLoader, Dataset
from transformers import PreTrainedTokenizerFast, AutoModelForCausalLM, AutoConfig, AutoTokenizer

# Add project root to path
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# Import MiniMind definitions if needed
try:
    from model.model_minimind import MiniMindConfig, MiniMindForCausalLM
except ImportError:
    print("Warning: Could not import MiniMind classes directly, relying on AutoModel.")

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

def check_existing_process():
    """检查是否有其他 python 训练进程"""
    current_pid = os.getpid()
    for proc in psutil.process_iter(['pid', 'name', 'cmdline']):
        try:
            if proc.info['pid'] == current_pid:
                continue
            if proc.info['name'] and 'python' in proc.info['name'].lower():
                cmdline = proc.info.get('cmdline', [])
                if cmdline and any('train' in arg for arg in cmdline):
                    print(f"Warning: Found potential training process: PID={proc.info['pid']} CMD={cmdline}")
                    return True
        except (psutil.NoSuchProcess, psutil.AccessDenied, psutil.ZombieProcess):
            pass
    return False

def parse_args():
    p = argparse.ArgumentParser()
    # Dataset: Cleaned Phase 53
    p.add_argument("--dataset", type=str, default="d:/AI/minimind/dataset/finance_v002/phase53_clean.jsonl")
    # Base model: Model 51 (Best Epoch) as warm start
    p.add_argument("--base_model", type=str, default="D:/AI/104models/phase51_combined/minimind2_104m_sft_phase38_protocol_v2_20260203_160734_epoch_3")
    # Training Config
    p.add_argument("--epochs", type=int, default=2) 
    p.add_argument("--batch_size", type=int, default=4) 
    p.add_argument("--lr", type=float, default=1e-5) 
    p.add_argument("--max_length", type=int, default=1024)
    p.add_argument("--grad_accum", type=int, default=4)
    p.add_argument("--out_dir", type=str, default="D:/AI/104models/phase53_clean")
    p.add_argument("--name", type=str, default=None)
    p.add_argument("--debug", action="store_true")
    return p.parse_args()

class SFTDataset(Dataset):
    def __init__(self, file_path, tokenizer, max_length=1024):
        self.tokenizer = tokenizer
        self.max_length = max_length
        self.data = []
        
        print(f"Loading dataset from {file_path}...")
        with open(file_path, "r", encoding="utf-8") as f:
            for line in f:
                if not line.strip(): continue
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
        
        # Ensure System Prompt
        if messages[0]['role'] != 'system':
            messages.insert(0, {"role": "system", "content": SYSTEM_PROMPT})
        else:
            messages[0]['content'] = SYSTEM_PROMPT

        # Apply Chat Template
        try:
            text = self.tokenizer.apply_chat_template(
                messages,
                tokenize=False,
                add_generation_prompt=False
            )
        except Exception as e:
            print(f"Error applying template: {e}")
            text = ""

        # Tokenize
        enc = self.tokenizer(
            text,
            max_length=self.max_length,
            padding="max_length",
            truncation=True,
            return_tensors="pt"
        )
        
        input_ids = enc.input_ids[0]
        attention_mask = enc.attention_mask[0]
        labels = input_ids.clone()
        labels[:] = -100 # Default mask
        
        # Masking logic
        current_ids = []
        for msg in messages:
            role = msg['role']
            content = msg['content']
            part = f"<|im_start|>{role}\n{content}<|im_end|>\n"
            part_ids = self.tokenizer.encode(part, add_special_tokens=False)
            
            start_idx = len(current_ids)
            current_ids.extend(part_ids)
            end_idx = len(current_ids)
            
            if end_idx > self.max_length:
                break
                
            if role == 'assistant':
                header = f"<|im_start|>{role}\n"
                header_ids = self.tokenizer.encode(header, add_special_tokens=False)
                header_len = len(header_ids)
                
                if start_idx + header_len < self.max_length:
                    target_len = min(end_idx, self.max_length)
                    labels[start_idx + header_len : target_len] = input_ids[start_idx + header_len : target_len]
        
        return {
            "input_ids": input_ids,
            "attention_mask": attention_mask,
            "labels": labels
        }

def train():
    if check_existing_process():
        print("Error: Another training process seems to be running. Please stop it first.")
        # return # Optionally block execution, but user asked to check, not necessarily abort if it's just a zombie. 
        # But to be safe, we print warning.

    args = parse_args()
    
    # Ensure output dir exists
    os.makedirs(args.out_dir, exist_ok=True)
    print(f"Output directory: {args.out_dir}")

    device = "cuda" if torch.cuda.is_available() else "cpu"
    print(f"Using device: {device}")
    
    tokenizer = AutoTokenizer.from_pretrained(args.base_model, trust_remote_code=True)
    if tokenizer.pad_token is None:
        tokenizer.pad_token = tokenizer.eos_token

    dataset = SFTDataset(args.dataset, tokenizer, max_length=args.max_length)
    if len(dataset) == 0:
        print("Error: Dataset is empty!")
        return

    dataloader = DataLoader(dataset, batch_size=args.batch_size, shuffle=True)
    print(f"Dataloader length: {len(dataloader)}")
    
    print(f"Loading base model: {args.base_model}")
    model = AutoModelForCausalLM.from_pretrained(args.base_model, trust_remote_code=True)
    print("Model loaded. Moving to device...")
    model = model.to(device)
    print("Model moved to device.")
    model.train()
    
    optimizer = optim.AdamW(model.parameters(), lr=args.lr)
    
    timestamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    run_name = args.name or f"minimind2_104m_sft_phase53_clean_{timestamp}"
    
    print(f"Starting training: {run_name}")
    print(f"Epochs: {args.epochs}, LR: {args.lr}, Batch: {args.batch_size}")
    
    step = 0
    total_steps = len(dataloader) * args.epochs
    
    for epoch in range(args.epochs):
        epoch_loss = 0
        model.train()
        print(f"--- Epoch {epoch+1} Start ---")
        
        for batch_idx, batch in enumerate(dataloader):
            input_ids = batch["input_ids"].to(device)
            attention_mask = batch["attention_mask"].to(device)
            labels = batch["labels"].to(device)
            
            outputs = model(input_ids, attention_mask=attention_mask, labels=labels)
            loss = outputs.loss / args.grad_accum
            loss.backward()
            
            epoch_loss += outputs.loss.item()
            
            if (batch_idx + 1) % args.grad_accum == 0:
                optimizer.step()
                optimizer.zero_grad()
                step += 1
                
                print(f"Step {step} done. Loss: {outputs.loss.item():.4f}")
                
                if step % 50 == 0:
                    print(f"Epoch {epoch+1}/{args.epochs} | Step {step}/{total_steps} | Loss: {outputs.loss.item():.4f}")
        
        avg_loss = epoch_loss / len(dataloader)
        print(f"Epoch {epoch+1} Complete. Avg Loss: {avg_loss:.4f}")
        
        # Save Checkpoint
        save_dir = os.path.join(args.out_dir, f"{run_name}_epoch_{epoch+1}")
        os.makedirs(save_dir, exist_ok=True)
        model.save_pretrained(save_dir)
        tokenizer.save_pretrained(save_dir)
        print(f"Saved checkpoint to {save_dir}")

if __name__ == "__main__":
    train()
