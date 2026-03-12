# 项目开发记录 - 离线语音助手 (Synced)

---

### 1. 项目架构
*   **平台**: 完全离线的语音助手 (Flutter Android/iOS)
*   **核心引擎**:
    *   **ASR**: SenseVoice Small
    *   **LLM**: 微调版 Qwen2.5-0.5B
    *   **TTS**: Piper TTS
*   **交互逻辑**: ASR -> LLM(解析结构化标签: `[FIN]`, `[TODO]`, `[NOTE]`, `[QRY]`, `[LOOKUP]`, `[MOD]`) -> 本地 DB -> TTS 回复

### 2. 开发模式约定
*   **数据服务**: `DatabaseService` (SQLite)
*   **状态管理**: `AppProvider`
*   **UI 扩展**: `ThemeExtension` (Glass/Standard)

### 3. UI 优化记录 (收支趋势图)
*   **需求**: 默认显示金额，去掉 Tooltip 背景，且在 1 号/末尾处理滚动居中。
*   **实现方案**:
    *   **金额显示**: `BarChartRodData` 配合 `BarTouchTooltipData`，设置 `getTooltipColor` 为透明，格式化显示 `¥金额`。
    *   **居中逻辑**: 在 `DataScreen` 中添加 `ScrollController`，数据加载完成后调用 `_scrollToCurrentDate` 计算每日偏移量并平滑滚动，处理了 1 号和月末的边界情况。

---
### 4. 今日开发进度 (2026-03-11)
*   修复柱状图 UI：
    *   Tooltip 金额前添加 `¥` 符号。
    *   隐藏 Tooltip 背景。
    *   过滤 0 金额。
    *   Y 轴起步高度设为 100。
    *   实现数据加载后自动居中显示当日/当月。
*   项目架构与约定信息同步至 `VoiceAssistant_Notes.md`。
*   在 `MEMORY.md` 中记录了项目约定。
