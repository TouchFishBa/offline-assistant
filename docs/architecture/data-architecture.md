# 离线语音助手 APP - 数据架构设计文档

**版本**: v2.0  
**日期**: 2026-02-15  
**作者**: System Architect (SM)  
**状态**: 已确认，开发就绪

---

## 1. 设计原则

- **完全离线**: 所有数据本地存储
- **层级分类**: 非记账类型支持父子层级
- **关键词匹配**: 自动识别关键词归类
- **固定父类ID**: 系统类型使用固定ID，用户类型使用UUID

---

## 2. 父类固定ID定义

| ID | 名称 | 说明 | 存储表 |
|----|------|------|--------|
| `0` | MEDIA | 影视媒体 | records |
| `1` | TODO | 待办事项 | records |
| `2` | NOTE | 笔记 | records |
| `3` | FINANCE | 记账（特殊）| transactions |

---

## 3. 数据表结构

### 3.1 transactions（记账记录表）

**用途**: 存储收支记账记录  
**模型标签**: `[FIN]`

```sql
CREATE TABLE transactions (
    id TEXT PRIMARY KEY,              -- UUID
    amount REAL NOT NULL,             -- 金额
    category_id TEXT NOT NULL,        -- 关联 categories
    note TEXT,                        -- 备注
    created_at INTEGER NOT NULL       -- 时间戳
);

CREATE INDEX idx_transactions_date ON transactions(created_at);
CREATE INDEX idx_transactions_category ON transactions(category_id);
```

**示例数据:**
| id | amount | category_id | note | created_at |
|----|--------|-------------|------|------------|
| uuid | 35.0 | cat_1 | 午餐 | 1704067200000 |

---

### 3.2 categories（收支分类表）

**用途**: 记账分类（餐饮、交通、工资等）  
**特点**: 扁平结构，无父子层级

```sql
CREATE TABLE categories (
    id TEXT PRIMARY KEY,              -- 预置ID: cat_1, cat_2...
    name TEXT NOT NULL,               -- 餐饮、交通、工资
    type INTEGER NOT NULL,            -- 0=支出, 1=收入
    icon TEXT,                        -- Material Icons 名称
    color TEXT                        -- 颜色代码 #FF5733
);

CREATE INDEX idx_categories_type ON categories(type);
```

**预置数据:**
| id | name | type | icon | color |
|----|------|------|------|-------|
| cat_1 | 餐饮 | 0 | restaurant | #FF6B6B |
| cat_2 | 交通 | 0 | directions_car | #4ECDC4 |
| cat_3 | 工资 | 1 | work | #00B894 |

---

### 3.3 types（类型层级表）

**用途**: 非记账类型的层级结构  
**特点**: 支持无限层级，父类固定ID，子类UUID

```sql
CREATE TABLE types (
    id TEXT PRIMARY KEY,              -- 父类固定: 0,1,2 | 子类UUID
    name TEXT NOT NULL,               -- MEDIA、电影、电视剧
    parent_id TEXT,                   -- NULL=父类 | UUID=子类
    created_at INTEGER NOT NULL
);

CREATE INDEX idx_types_parent ON types(parent_id);
```

**数据示例:**
| id | name | parent_id | 说明 |
|----|------|-----------|------|
| 0 | MEDIA | NULL | 系统父类 |
| 1 | TODO | NULL | 系统父类 |
| 2 | NOTE | NULL | 系统父类 |
| uuid-1 | 电影 | 0 | 用户子类 |
| uuid-2 | 电视剧 | 0 | 用户子类 |
| uuid-3 | 牧神记 | uuid-2 | 用户子子类 |

---

### 3.4 keywords（关键词映射表）

**用途**: 关键词与子类的映射关系  
**特点**: 全局唯一关键词，用于自动匹配

```sql
CREATE TABLE keywords (
    id TEXT PRIMARY KEY,              -- UUID
    type_id TEXT NOT NULL,            -- 关联 types.id（子类）
    keyword TEXT NOT NULL UNIQUE,     -- 关键词：牧神记
    created_at INTEGER NOT NULL,
    FOREIGN KEY (type_id) REFERENCES types(id) ON DELETE CASCADE
);

CREATE INDEX idx_keywords_word ON keywords(keyword);
CREATE INDEX idx_keywords_type ON keywords(type_id);
```

**数据示例:**
| id | type_id | keyword | 说明 |
|----|---------|---------|------|
| kw-1 | uuid-3 | 牧神记 | 匹配到"牧神记"子类 |
| kw-2 | uuid-1 | 流浪地球 | 匹配到"电影"子类 |

---

### 3.5 records（记录表）

**用途**: 存储非记账类型的实际记录  
**模型标签**: `[MEDIA]`, `[TODO]`, `[NOTE]`

```sql
CREATE TABLE records (
    id TEXT PRIMARY KEY,              -- UUID
    type_id TEXT NOT NULL,            -- 实际类型ID（子类UUID）
    root_type_id TEXT NOT NULL,       -- 根类型ID（0,1,2）
    content TEXT NOT NULL,            -- 完整内容
    created_at INTEGER NOT NULL,
    FOREIGN KEY (type_id) REFERENCES types(id)
);

CREATE INDEX idx_records_type ON records(type_id);
CREATE INDEX idx_records_root ON records(root_type_id);
CREATE INDEX idx_records_date ON records(created_at);
```

**数据示例:**
| id | type_id | root_type_id | content | created_at |
|----|---------|--------------|---------|------------|
| rec-1 | uuid-3 | 0 | 牧神记看到了22集 | 1704067200000 |
| rec-2 | 1 | 1 | 下午3点开会 | 1704067200000 |

---

## 4. 核心流程

### 4.1 数据存储流程

```
用户语音 → Vosk识别 → AI解析 → 关键词匹配 → 数据存储
```

**示例: "牧神记看到了22集"**

1. **AI解析**: `[MEDIA] 牧神记看到了22集`
2. **提取根类型**: `root_type_id = 0 (MEDIA)`
3. **关键词匹配**:
   ```sql
   SELECT type_id FROM keywords 
   WHERE keyword = '牧神记';
   -- 返回: uuid-3 (牧神记子类)
   ```
4. **存储记录**:
   ```sql
   INSERT INTO records (id, type_id, root_type_id, content, created_at)
   VALUES ('rec-1', 'uuid-3', '0', '牧神记看到了22集', 1704067200000);
   ```

### 4.2 数据查询流程

**场景: 查看 MEDIA 下所有记录**

```sql
-- 不开细分：查 root_type_id
SELECT * FROM records 
WHERE root_type_id = '0' 
ORDER BY created_at DESC;

-- 开细分：查特定子类
SELECT * FROM records 
WHERE type_id = 'uuid-3' 
ORDER BY created_at DESC;
```

---

## 5. 关系网图示

```
┌─────────────────────────────────────────────────────────────┐
│                        模型输出层                            │
├─────────────────────────────────────────────────────────────┤
│  [FIN] 35 | 餐饮 | 午餐  →  transactions表                   │
│  [MEDIA] 牧神记看到了22集  →  records表                      │
│  [TODO] 下午3点开会  →  records表                            │
│  [NOTE] 今天心情很好  →  records表                           │
└─────────────────────────────────────────────────────────────┘
                              │
        ┌─────────────────────┼─────────────────────┐
        ▼                     ▼                     ▼
┌───────────────┐    ┌───────────────┐    ┌───────────────┐
│  transactions │    │    records    │    │   keywords    │
│    (记账)      │    │   (非记账)     │    │  (关键词映射)  │
├───────────────┤    ├───────────────┤    ├───────────────┤
│ id (UUID)     │    │ id (UUID)     │◄───│ type_id       │
│ amount        │    │ type_id ──────┼────┤ keyword       │
│ category_id ──┼──► │ root_type_id  │    └───────────────┘
│ note          │    │ content       │           │
│ created_at    │    │ created_at    │           ▼
└───────────────┘    └───────────────┘    ┌───────────────┐
        │                                  │    types      │
        ▼                                  │  (类型层级)    │
┌───────────────┐                         ├───────────────┤
│  categories   │                         │ id (0/1/2/UUID│
│  (收支分类)    │                         │ name          │
├───────────────┤                         │ parent_id     │
│ id (cat_*)    │                         │ created_at    │
│ name          │                         └───────────────┘
│ type          │                                │
│ icon/color    │         ┌──────────────────────┘
└───────────────┘         │
                          ▼
                    ┌─────────────┐
                    │   父类固定   │
                    │  0=MEDIA    │
                    │  1=TODO     │
                    │  2=NOTE     │
                    └─────────────┘
```

---

## 6. 索引策略

| 表 | 索引 | 用途 |
|----|------|------|
| transactions | idx_transactions_date | 按时间查询 |
| transactions | idx_transactions_category | 按分类统计 |
| categories | idx_categories_type | 收入/支出筛选 |
| types | idx_types_parent | 查询子类 |
| keywords | idx_keywords_word | 关键词匹配 |
| keywords | idx_keywords_type | 查询类型下关键词 |
| records | idx_records_type | 按子类查询 |
| records | idx_records_root | 按父类查询 |
| records | idx_records_date | 按时间排序 |

---

## 7. 数据量预估

| 表 | 预估数据量 | 说明 |
|----|-----------|------|
| transactions | 1万条/年 | 每天记账10条 |
| categories | 20条 | 预置+自定义 |
| types | 100条 | 父类3 + 子类97 |
| keywords | 100条 | 用户创建的关键词 |
| records | 5000条/年 | 媒体/待办/笔记记录 |

**SQLite 轻松支持，无需分表。**

---

## 8. 开发检查清单

### 8.1 实现前
- [ ] 确认5张表结构
- [ ] 确认父类固定ID（0,1,2）
- [ ] 确认UUID生成策略
- [ ] 确认关键词匹配逻辑

### 8.2 实现后
- [ ] 所有CRUD操作正常
- [ ] 关键词匹配准确
- [ ] 层级查询正确
- [ ] 性能测试通过（<100ms）

---

## 9. 附录

### 9.1 ID生成规则

**固定ID（系统预置）:**
- 父类类型: `0`, `1`, `2`
- 记账分类: `cat_1`, `cat_2`...

**UUID（用户创建）:**
- 子类类型: `uuid.v4()`
- 关键词: `uuid.v4()`
- 记录: `uuid.v4()`

### 9.2 版本历史

| 版本 | 日期 | 修改内容 |
|------|------|----------|
| 1.0 | 2026-02-15 | 初始版本 |
| 2.0 | 2026-02-15 | 确认5张表结构，固定父类ID |

---

**文档结束，开发就绪！**

*架构已确认，可以开始编码实现。*
