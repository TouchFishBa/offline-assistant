# 离线智能语音助手 APP - 完整实现文档

## 项目概述

**项目名称**: 离线智能语音助手  
**核心功能**: 完全离线的语音记账、待办、笔记、查询一体化助手  
**技术栈**: 
- 语音识别: SenseVoice Small
- 语言模型: Qwen2.5-0.5B (微调)
- 语音合成: Piper TTS
- 移动端: Android (Kotlin) / iOS (Swift)

---

## 目录

1. [项目架构](#1-项目架构)
2. [模型训练](#2-模型训练)
3. [模型转换与量化](#3-模型转换与量化)
4. [手机端部署](#4-手机端部署)
5. [APP 页面设计](#5-app-页面设计)
6. [开发时间线](#6-开发时间线)

---

## 1. 项目架构

### 1.1 整体架构图

```
┌─────────────────────────────────────────────────────────────────┐
│                         APP 层 (Android/iOS)                      │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌──────────┐ │
│  │   首页      │  │  语音输入   │  │  历史记录   │  │  设置    │ │
│  │  (Home)     │  │  (Voice)    │  │  (History)  │  │(Settings)│ │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘  └────┬─────┘ │
│         └─────────────────┴─────────────────┴──────────────┘      │
│                              │                                    │
│                         业务逻辑层                                │
│                    (VoiceViewModel / Manager)                     │
└──────────────────────────────┬────────────────────────────────────┘
                               │
┌──────────────────────────────┼────────────────────────────────────┐
│                         核心引擎层 (C++/JNI)                      │
│  ┌────────────────┐  ┌──────┴──────┐  ┌──────────────────────┐   │
│  │  SenseVoice    │  │  Qwen2.5    │  │     Piper TTS        │   │
│  │  Small (ASR)   │→ │  0.5B (LLM) │→ │   (语音合成)          │   │
│  │  语音识别       │  │  意图理解   │  │                      │   │
│  └────────────────┘  └─────────────┘  └──────────────────────┘   │
│         230MB              350MB              60MB               │
└──────────────────────────────────────────────────────────────────┘
                               │
                         本地存储层
              (SQLite / Room / Core Data)
```

### 1.2 数据流向

```
用户语音输入
    ↓
SenseVoice Small (本地ASR) → 文本
    ↓
Qwen2.5-0.5B (本地LLM) → 结构化指令 [FIN]/[TODO]/[NOTE]/[QRY]/[LOOKUP]/[MOD]
    ↓
业务逻辑处理 → 存储到本地数据库
    ↓
Piper TTS (本地TTS) → 语音回复
    ↓
用户听到回复
```

### 1.3 项目目录结构

```
offline-voice-assistant/
├── android/                          # Android 项目
│   ├── app/
│   │   ├── src/main/
│   │   │   ├── java/com/voiceassistant/
│   │   │   │   ├── MainActivity.kt
│   │   │   │   ├── ui/               # 页面组件
│   │   │   │   ├── viewmodel/        # 业务逻辑
│   │   │   │   ├── data/             # 数据层
│   │   │   │   └── engine/           # 模型推理引擎
│   │   │   ├── cpp/                  # JNI C++ 代码
│   │   │   └── assets/models/        # 模型文件
│   │   └── build.gradle
│   └── gradle/
├── ios/                              # iOS 项目
│   ├── VoiceAssistant/
│   │   ├── Views/                    # SwiftUI 页面
│   │   ├── ViewModels/               # 业务逻辑
│   │   ├── Models/                   # 数据模型
│   │   ├── Engine/                   # 模型推理
│   │   └── Resources/models/         # 模型文件
│   └── VoiceAssistant.xcodeproj
├── models/                           # 模型文件
│   ├── sensevoice-small/             # 语音识别模型
│   ├── qwen2.5-0.5b-finetuned/       # 微调后的LLM
│   └── piper-tts/                    # 语音合成模型
├── training/                         # 训练相关
│   ├── data/                         # 训练数据
│   ├── scripts/                      # 训练脚本
│   └── configs/                      # 配置文件
├── docs/                             # 文档
└── README.md
```

---

## 2. 模型训练

### 2.1 环境准备

```bash
# 创建 Python 虚拟环境
python -m venv venv
source venv/bin/activate  # Linux/Mac
venv\Scripts\activate     # Windows

# 安装依赖
pip install torch transformers peft datasets accelerate bitsandbytes
```
