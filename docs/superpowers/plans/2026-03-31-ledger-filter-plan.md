# 账本筛选 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为账本页补齐可用的筛选面板，支持收支类型、分类多选和自定义日期范围，并让标题、列表、汇总卡片同步反映筛选结果。

**Architecture:** 先在 `ledger_screen.dart` 内增加页面筛选状态、筛选面板和过滤函数，保持第一版实现集中且低风险。数据库层优先复用现有交易查询能力，如现有按月查询不足以支撑自定义区间，再最小化扩展 `DatabaseService.queryTransactions`。

**Tech Stack:** Flutter, Provider, 现有主题扩展、`DatabaseService`

---

### Task 1: 建立筛选状态模型

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\screens\ledger\ledger_screen.dart`
- Test: `D:\temp\pojie\mobile_app\test\screens\ledger_filter_test.dart`

- [ ] **Step 1: 写失败测试**
- [ ] **Step 2: 给账本页增加筛选状态字段**
- [ ] **Step 3: 增加标题文案计算逻辑**
- [ ] **Step 4: 运行测试确认通过**

### Task 2: 接通筛选按钮与底部面板

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\screens\ledger\ledger_screen.dart`
- Test: `D:\temp\pojie\mobile_app\test\screens\ledger_filter_test.dart`

- [ ] **Step 1: 写失败测试，验证点击筛选按钮可打开面板**
- [ ] **Step 2: 实现底部筛选面板 UI**
- [ ] **Step 3: 接入收支类型单选、分类多选、日期选择器**
- [ ] **Step 4: 运行测试确认面板可交互**

### Task 3: 接通筛选应用与重置逻辑

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\screens\ledger\ledger_screen.dart`
- Possibly Modify: `D:\temp\pojie\mobile_app\lib\services\database_service.dart`
- Test: `D:\temp\pojie\mobile_app\test\screens\ledger_filter_test.dart`

- [ ] **Step 1: 写失败测试，验证应用筛选后列表和汇总变化**
- [ ] **Step 2: 实现交易过滤函数**
- [ ] **Step 3: 实现重置逻辑，恢复月份模式**
- [ ] **Step 4: 运行测试确认通过**

### Task 4: 处理自定义日期模式标题与头部交互

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\screens\ledger\ledger_screen.dart`
- Test: `D:\temp\pojie\mobile_app\test\screens\ledger_filter_test.dart`

- [ ] **Step 1: 写失败测试，验证自定义日期模式显示区间标题**
- [ ] **Step 2: 自定义日期模式下隐藏月份切换箭头**
- [ ] **Step 3: 重置后恢复月份标题和箭头**
- [ ] **Step 4: 运行测试确认通过**

### Task 5: 编译与回归验证

**Files:**
- Modify: `D:\temp\pojie\mobile_app\test\screens\ledger_filter_test.dart`

- [ ] **Step 1: 运行账本页新增筛选测试**
- [ ] **Step 2: 运行已有账本弹窗测试**
- [ ] **Step 3: 执行 `flutter build apk --debug`**
- [ ] **Step 4: 记录风险与后续可选增强**

