# 收入接入账本页与数据页 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 让账本页与数据页都支持收入和支出统一展示、统一筛选和真实统计。

**Architecture:** 先收口账本页的交易展示与汇总口径，再重构数据页的统计计算与图表输入，避免两个页面同时大改导致回归面失控。金额方向作为收入/支出的唯一业务真值，分类类型仅用于辅助归组和显示。

**Tech Stack:** Flutter, Provider, SQLite, fl_chart, widget tests

---

## 文件结构与职责

### 需要修改

- `lib/screens/ledger/ledger_screen.dart`
  - 账本页流水展示
  - 顶部收支汇总卡片
  - 自定义日期下的标题与汇总文案
  - 新建/编辑交易金额合法性校验
- `lib/screens/data/data_screen.dart`
  - 数据页总收入 / 总支出 / 结余统计
  - 趋势图双序列
  - 收入分类与支出分类拆分
- `lib/services/database_service.dart`
  - 如有必要，补更清晰的交易查询辅助方法；若现有接口够用则不新增
- `test/screens/ledger_filter_test.dart`
  - 账本页筛选与顶部标题回归
- `test/screens/ledger_dialog_test.dart`
  - 新建/编辑交易时金额不能为 0
- `test/screens/data_screen_test.dart`
  - 数据页收支统计与图表输入回归；若文件不存在则新增

### 可能新增

- `test/screens/data_screen_test.dart`
- 若 `ledger_screen.dart` 或 `data_screen.dart` 逻辑过重，可按需拆出纯函数辅助，但不做无关重构

---

### Task 1: 账本页收支汇总口径

**Files:**
- Modify: `lib/screens/ledger/ledger_screen.dart`
- Test: `test/screens/ledger_filter_test.dart`

- [ ] **Step 1: 为账本汇总写失败测试**

覆盖：
- 本月收入
- 本月支出
- 本月结余
- 今日支出
- 自定义日期筛选时标题切换为“区间…”

- [ ] **Step 2: 运行账本页相关测试并确认失败**

Run: `flutter test test/screens/ledger_filter_test.dart`
Expected: FAIL，提示账本顶部统计或标题与预期不一致

- [ ] **Step 3: 实现账本页新的汇总计算**

实现要求：
- `amount > 0` 计入收入
- `amount < 0` 计入支出
- `amount == 0` 不纳入统计
- 默认模式显示“本月收入 / 本月支出 / 本月结余 / 今日支出”
- 自定义日期模式显示“区间收入 / 区间支出 / 区间结余 / 今日支出”

- [ ] **Step 4: 运行账本页测试确认通过**

Run: `flutter test test/screens/ledger_filter_test.dart`
Expected: PASS

- [ ] **Step 5: 提交一个小检查点**

```bash
git add lib/screens/ledger/ledger_screen.dart test/screens/ledger_filter_test.dart
git commit -m "feat: add income-aware ledger summaries"
```

### Task 2: 账本页流水卡片收入/支出区分

**Files:**
- Modify: `lib/screens/ledger/ledger_screen.dart`
- Test: `test/screens/ledger_filter_test.dart`

- [ ] **Step 1: 写失败测试，约束收入和支出在列表中的视觉语义**

覆盖：
- 默认展示全部流水
- 收入与支出混排
- 不显示 `+/-`
- 仅金额颜色和左侧图标容器颜色区分

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/screens/ledger_filter_test.dart`
Expected: FAIL，提示账本列表展示与预期不一致

- [ ] **Step 3: 最小实现列表样式调整**

实现要求：
- 卡片底色不变
- 收入金额使用收入色
- 支出金额使用支出色
- 左侧图标容器同步使用收入/支出色语义

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/screens/ledger_filter_test.dart`
Expected: PASS

- [ ] **Step 5: 提交**

```bash
git add lib/screens/ledger/ledger_screen.dart test/screens/ledger_filter_test.dart
git commit -m "feat: differentiate income and expense ledger entries"
```

### Task 3: 账本弹窗金额合法性校验

**Files:**
- Modify: `lib/screens/ledger/ledger_screen.dart`
- Test: `test/screens/ledger_dialog_test.dart`

- [ ] **Step 1: 写失败测试**

覆盖：
- 新建交易时金额为空不可保存
- 新建交易时金额为 0 不可保存
- 编辑交易时金额为 0 不可保存

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/screens/ledger_dialog_test.dart`
Expected: FAIL

- [ ] **Step 3: 实现最小校验**

实现要求：
- 表单提交时拦截空金额和 0 金额
- 保持现有表单结构和主题风格不变

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/screens/ledger_dialog_test.dart`
Expected: PASS

- [ ] **Step 5: 提交**

```bash
git add lib/screens/ledger/ledger_screen.dart test/screens/ledger_dialog_test.dart
git commit -m "fix: validate non-zero transaction amounts"
```

### Task 4: 数据页总览统计改为收支口径

**Files:**
- Modify: `lib/screens/data/data_screen.dart`
- Test: `test/screens/data_screen_test.dart`

- [ ] **Step 1: 新增或补齐数据页失败测试**

覆盖：
- 总收入
- 总支出
- 结余
- 零金额不参与统计

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/screens/data_screen_test.dart`
Expected: FAIL

- [ ] **Step 3: 实现数据页总览聚合**

实现要求：
- 不再统一使用绝对值累计
- 收入与支出分开累计
- 结余 = 收入 - 支出

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/screens/data_screen_test.dart`
Expected: PASS

- [ ] **Step 5: 提交**

```bash
git add lib/screens/data/data_screen.dart test/screens/data_screen_test.dart
git commit -m "feat: add income-aware data summaries"
```

### Task 5: 数据页趋势图改为双序列

**Files:**
- Modify: `lib/screens/data/data_screen.dart`
- Test: `test/screens/data_screen_test.dart`

- [ ] **Step 1: 写失败测试**

覆盖：
- 每日模式收入/支出分别统计
- 本月模式收入/支出分别统计
- 本年模式收入/支出分别统计

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/screens/data_screen_test.dart`
Expected: FAIL

- [ ] **Step 3: 最小实现双序列趋势输入**

实现要求：
- 收入与支出分别生成图表数据
- 保持现有时间过滤交互不变
- 若某方向无数据，序列为空或为 0，但不报错

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/screens/data_screen_test.dart`
Expected: PASS

- [ ] **Step 5: 提交**

```bash
git add lib/screens/data/data_screen.dart test/screens/data_screen_test.dart
git commit -m "feat: split data trends into income and expense series"
```

### Task 6: 数据页分类统计拆分收入/支出

**Files:**
- Modify: `lib/screens/data/data_screen.dart`
- Test: `test/screens/data_screen_test.dart`

- [ ] **Step 1: 写失败测试**

覆盖：
- 支出分类图只统计支出
- 收入分类图只统计收入
- 金额方向与分类 `type` 冲突时，归入该方向“其他”
- 某一类无数据时显示空状态

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/screens/data_screen_test.dart`
Expected: FAIL

- [ ] **Step 3: 最小实现分类拆分**

实现要求：
- 支出分类区块
- 收入分类区块
- 脏数据按金额方向落到“其他”

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/screens/data_screen_test.dart`
Expected: PASS

- [ ] **Step 5: 提交**

```bash
git add lib/screens/data/data_screen.dart test/screens/data_screen_test.dart
git commit -m "feat: split data category charts by income and expense"
```

### Task 7: 全量回归与整理

**Files:**
- Modify: `lib/screens/ledger/ledger_screen.dart`
- Modify: `lib/screens/data/data_screen.dart`
- Modify: `test/screens/ledger_filter_test.dart`
- Modify: `test/screens/ledger_dialog_test.dart`
- Modify/Create: `test/screens/data_screen_test.dart`

- [ ] **Step 1: 运行针对性测试**

Run:
- `flutter test test/screens/ledger_filter_test.dart`
- `flutter test test/screens/ledger_dialog_test.dart`
- `flutter test test/screens/data_screen_test.dart`

Expected: PASS

- [ ] **Step 2: 运行构建验证**

Run: `flutter build apk --debug`
Expected: BUILD SUCCESSFUL

- [ ] **Step 3: 只在必要时做小范围整理**

要求：
- 不做额外重构
- 不改无关页面
- 清理本次改动引入的重复逻辑

- [ ] **Step 4: 最终提交**

```bash
git add lib/screens/ledger/ledger_screen.dart lib/screens/data/data_screen.dart test/screens/ledger_filter_test.dart test/screens/ledger_dialog_test.dart test/screens/data_screen_test.dart
git commit -m "feat: add income support to ledger and data screens"
```

---

## 备注

- 如果 `data_screen.dart` 现有文件过于混杂，允许抽出纯计算辅助函数，但不要为了“更优雅”做额外架构重写。
- 若测试文件中存在历史乱码断言，优先用干净 UTF-8 文案整体替换相关断言，不要继续在乱码字符串上叠补丁。
- 执行顺序建议严格按任务顺序推进，先账本页，后数据页。

## 执行前补充约束

- 账本页相关测试必须显式覆盖：
  - 仅收入筛选时不显示支出流水
  - 仅支出筛选时不显示收入流水
- 零金额历史脏数据的回归不能只测总览，至少还要覆盖：
  - 趋势图不纳入零金额
  - 分类图不纳入零金额
- 数据页实现前，优先统一共享的收支聚合口径，避免总览、趋势、分类三段逻辑各自重复判断金额方向。
- 最终验证除定向测试外，还要补跑一次 `flutter test`，尽量提早发现共享层回归。
