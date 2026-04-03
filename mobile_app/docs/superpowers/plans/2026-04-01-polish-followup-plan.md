# 项目二轮优化收尾 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 对当前项目做二轮体验优化，重点清理乱码、统一类型管理展示、校准账本与数据页统计口径、优化账本录入引导、补强唤醒功能可观测性。

**Architecture:** 先处理“全局影响最大”的文字与展示层问题，再收口跨页面统计口径，最后补充交互引导与唤醒状态反馈。每一项尽量限制在单一模块内完成，避免和稳定链路交叉改动。  
**Tech Stack:** Flutter, Provider, SQLite, widget composition, SharedPreferences/runtime state

---

## 文件结构与职责

### 需要修改
- `lib/screens/home/home_screen.dart`
  - 首页排队状态区与文案细节复核
- `lib/screens/ledger/ledger_screen.dart`
  - 账本录入弹窗细节
  - 账本展示文案与统计口径复核
- `lib/screens/data/data_screen.dart`
  - 数据页标题、副标题、提示文案与统计口径复核
- `lib/screens/notes/type_management_screen.dart`
  - 类型管理页父类中文显示、排序统一、相关弹窗展示统一
- `lib/providers/app_provider.dart`
  - 唤醒流程状态可观测性入口
- `lib/widgets/floating_xiaoji_widget.dart`
  - 唤醒态展示文案和收尾状态反馈
- `lib/services/wake_word_service.dart`
  - 唤醒监听状态与统计输出整理

### 可能新增
- `lib/utils/root_type_display.dart`
  - 若 `type_management_screen.dart` 内联配置继续膨胀，则抽出父类展示配置
- `test/screens/data_screen_test.dart`
  - 数据页统计口径回归
- `test/screens/ledger_filter_test.dart`
  - 账本与数据页统计口径同步回归

---

### Task 1: 乱码与历史文案专项清理

**Files:**
- Modify: `lib/screens/data/data_screen.dart`
- Modify: `lib/screens/notes/type_management_screen.dart`
- Modify: `lib/services/database_service.dart`
- Modify: 其他本轮实际发现的页面文案文件

- [ ] **Step 1: 盘点当前仍在源码中的乱码与历史脏文案**

聚焦：
- 页面标题
- 空状态
- tooltip
- Snackbar
- Dialog 按钮文案
- 调试日志中用户可见的提示

- [ ] **Step 2: 先修页面可见文案**

要求：
- 不改业务逻辑
- 只修用户能直接看见的页面文案
- 保持 UTF-8 干净文本

- [ ] **Step 3: 再修关键提示文案**

要求：
- 修复用户可能在 Snackbar / Dialog 中看到的乱码
- 暂不大面积清理纯内部调试日志，避免本轮范围失控

- [ ] **Step 4: 自查本轮涉及页面**

检查：
- 数据页
- 类型管理页
- 添加/编辑类型弹窗
- 账本页新增/编辑弹窗

---

### Task 2: 类型管理模块展示一致性

**Files:**
- Modify: `lib/screens/notes/type_management_screen.dart`

- [ ] **Step 1: 统一父类展示配置**

要求：
- 父类显示中文
- 顺序固定为：媒体、待办、笔记、账本
- 列表页、添加页、编辑页共用同一套配置来源

- [ ] **Step 2: 统一父类相关提示文案**

要求：
- 父类标题
- 空状态
- 子类型数量文案
- 添加/编辑弹窗中的父类显示

- [ ] **Step 3: 复核账本父类专属字段**

要求：
- `账本类型`（收入/支出）仅在账本父类下出现
- 不影响现有创建分类逻辑

---

### Task 3: 账本页与数据页统计口径系统回归

**Files:**
- Modify: `lib/screens/ledger/ledger_screen.dart`
- Modify: `lib/screens/data/data_screen.dart`
- Test: `test/screens/ledger_filter_test.dart`
- Test: `test/screens/data_screen_test.dart`

- [ ] **Step 1: 明确两页统一口径**

要求：
- `amount > 0` 记收入
- `amount < 0` 记支出
- `amount == 0` 非法，不纳入统计
- 自定义日期、每日、本月、本年口径对齐

- [ ] **Step 2: 检查账本汇总与数据页总览是否在同范围同结果**

覆盖：
- 本月
- 本年
- 每日
- 自定义日期

- [ ] **Step 3: 检查趋势图与汇总数字是否一致**

覆盖：
- 日趋势
- 月趋势
- 年趋势

- [ ] **Step 4: 如有必要补最小回归测试**

重点：
- 时间筛选映射
- 收入/支出分桶
- 汇总副标题与真实范围一致

---

### Task 4: 账本录入弹窗引导优化

**Files:**
- Modify: `lib/screens/ledger/ledger_screen.dart`

- [ ] **Step 1: 校准账本类型、分类、金额三者联动**

要求：
- 账本类型切换后分类列表即时同步
- 已选分类不匹配时自动清空
- 编辑已有交易时正确回填类型

- [ ] **Step 2: 优化输入引导细节**

候选：
- 金额前缀颜色随账本类型变化
- 账本类型区视觉层级轻微增强
- 保持按钮尺寸和现有分类按钮一致

- [ ] **Step 3: 保证新建与编辑行为一致**

要求：
- 两种模式共享同一交互逻辑
- 不新增第二套表单状态源

---

### Task 5: 唤醒功能可观测性增强

**Files:**
- Modify: `lib/providers/app_provider.dart`
- Modify: `lib/widgets/floating_xiaoji_widget.dart`
- Modify: `lib/services/wake_word_service.dart`

- [ ] **Step 1: 梳理当前用户可感知的唤醒状态**

至少明确：
- 是否已开启
- 是否正在监听
- 是否流程处理中
- 是否因权限或初始化未就绪而不可用

- [ ] **Step 2: 用克制的方式补状态反馈**

要求：
- 不新增吵闹弹窗
- 优先使用页面内状态、轻提示、已有信息位
- 不干扰当前已稳定的唤醒主流程

- [ ] **Step 3: 复核误唤醒/监听统计展示**

要求：
- 展示真实状态
- 不伪造“已监听”
- 不让 UI 状态与运行时脱节

---

### Task 6: 最终整体验收

**Files:**
- Modify: 本轮实际涉及文件

- [ ] **Step 1: 手工复查本轮改动页面**

页面：
- 数据页
- 账本页
- 类型管理页
- 添加/编辑类型弹窗
- 唤醒助手页与悬浮窗相关状态位

- [ ] **Step 2: 如环境允许，再做编译或测试兜底**

候选命令：
- `flutter test test/screens/ledger_filter_test.dart`
- `flutter test test/screens/data_screen_test.dart`
- `flutter build apk --debug`

说明：
- 若当前环境仍持续超时，记录阻塞并先交由实机验证

- [ ] **Step 3: 更新项目记忆与开发日志**

同步到：
- Obsidian 项目记忆
- Dev Log

