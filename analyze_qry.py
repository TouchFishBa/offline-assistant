import json
import re
from collections import Counter

# 读取训练数据
with open('merged_training_data_v3.jsonl', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# 统计 QRY 标签
qry_count = 0
qry_examples = []
dimensions = []
time_filters = []
category_filters = []

for line in lines:
    try:
        data = json.loads(line.strip())
        conversations = data.get('conversations', [])
        for conv in conversations:
            if conv.get('role') == 'assistant':
                content = conv.get('content', '')
                if '[QRY]' in content:
                    qry_count += 1
                    qry_examples.append(content)
                    
                    # 解析 QRY 格式: [QRY] 维度 | 时间 | 筛选
                    match = re.search(r'\[QRY\]\s*(.+?)\s*\|\s*(.+?)\s*\|\s*(.+)', content)
                    if match:
                        dimensions.append(match.group(1).strip())
                        time_filters.append(match.group(2).strip())
                        category_filters.append(match.group(3).strip())
    except:
        continue

print('=== QRY 查询语句分析报告 ===')
print(f'总训练数据条数: {len(lines)}')
print(f'QRY 查询语句数量: {qry_count}')
print(f'QRY 占比: {qry_count/len(lines)*100:.2f}%')
print()

print('=== 查询维度统计 ===')
dim_counter = Counter(dimensions)
for dim, count in dim_counter.most_common():
    print(f'  {dim}: {count} ({count/qry_count*100:.1f}%)')
print()

print('=== 时间筛选统计 ===')
time_counter = Counter(time_filters)
for time, count in time_counter.most_common():
    print(f'  {time}: {count} ({count/qry_count*100:.1f}%)')
print()

print('=== 类别筛选统计 ===')
cat_counter = Counter(category_filters)
for cat, count in cat_counter.most_common():
    print(f'  {cat}: {count} ({count/qry_count*100:.1f}%)')
print()

print('=== QRY 示例 ===')
for i, ex in enumerate(qry_examples[:15], 1):
    print(f'{i}. {ex}')
