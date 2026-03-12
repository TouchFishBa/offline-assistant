#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
简化版 GGUF 转换脚本 - 直接执行转换
"""

import os
import sys
import subprocess
import tempfile
import shutil

# 配置
V3_MODEL_PATH = "d:/temp/pojie/models/qwen_finetuned_v3/qwen05b_lora_r16_20260211_224138_merged"
OUTPUT_DIR = "d:/temp/pojie/models"


def main():
    print("=" * 70