# 贴纸日记主题 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 新增一套独立的浅色“贴纸日记”主题，并完整覆盖主题系统、共享组件、主页面和图表，保证可爱统一且可读性安全。

**Architecture:** 采用“独立主题文件 + ThemeProvider 枚举接入 + ThemeExtension 分发补齐 + 共享组件与页面逐层审计”的方式实现。重点不是只新增颜色常量，而是显式审计所有默认回退到卡通主题的分支，确保新主题不会局部漏成旧样式。

**Tech Stack:** Flutter、Provider、Material 3、自定义 ThemeExtension、fl_chart

---

### Task 1: 新增贴纸日记主题基础常量与入口

**Files:**
- Create: `D:/temp/pojie/mobile_app/lib/theme/sticker_diary_theme.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/providers/theme_provider.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/theme/theme_extension.dart`
- Test: `D:/temp/pojie/mobile_app/test/theme/sticker_diary_theme_test.dart`

- [ ] **Step 1: 写失败测试，覆盖新主题入口与基础属性**

在 `D:/temp/pojie/mobile_app/test/theme/sticker_diary_theme_test.dart` 新增测试，至少断言：
- `AppThemeType` 存在 `stickerDiary`
- `AppThemeType.fromValue('sticker_diary')` 能正确映射
- 新主题 `displayName` 和 `previewColors` 不为空

- [ ] **Step 2: 运行测试确认失败**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/theme/sticker_diary_theme_test.dart
```

Expected:
- 测试失败，提示 `AppThemeType.stickerDiary` 或相关映射不存在

- [ ] **Step 3: 新增主题文件**

在 `D:/temp/pojie/mobile_app/lib/theme/sticker_diary_theme.dart` 创建独立主题常量文件，定义：
- 品牌色板
- 中性色板
- 收入支出色
- 背景/卡片/输入框/边框/文字色
- 预设渐变
- `ThemeData lightTheme`

要求：
- 主文字深墨灰
- 次文字灰蓝棕
- 背景米白纸感
- 颜色命名风格与 `glass_theme.dart`、`minimal_theme.dart`、`warm_night_theme.dart` 保持一致
- `ThemeData lightTheme` 需要完整覆盖以下基础组件主题配置：
  - `AppBarTheme`
  - `BottomNavigationBarThemeData`
  - `DialogThemeData`
  - `InputDecorationTheme`
  - `ElevatedButtonThemeData`
  - `OutlinedButtonThemeData`
  - `TextButtonThemeData`
  - `ChipThemeData`
  - `DividerThemeData`
  - `SnackBarThemeData`
  - `FloatingActionButtonThemeData`

- [ ] **Step 4: 接入 ThemeProvider**

在 `D:/temp/pojie/mobile_app/lib/providers/theme_provider.dart` 中：
- 新增 `AppThemeType.stickerDiary('贴纸日记', 'sticker_diary')`
- 增加 `isStickerDiaryTheme` getter
- 在 `lightTheme / darkTheme / themeMode` 中接入新分支
- 默认保持浅色模式

- [ ] **Step 5: 接入 ThemeExtension 基础入口**

在 `D:/temp/pojie/mobile_app/lib/theme/theme_extension.dart` 中：
- 新增 `isStickerDiaryTheme`
- 更新 `isCartoonTheme`，不能再把 `贴纸日记` 误判为卡通主题
- 在 `AppThemeTypeExtension.displayName` 与 `previewColors` 中加入新分支

- [ ] **Step 6: 运行测试确认通过**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/theme/sticker_diary_theme_test.dart
```

Expected:
- 测试通过

- [ ] **Step 7: 提交阶段性代码**

```powershell
git add D:/temp/pojie/mobile_app/lib/theme/sticker_diary_theme.dart D:/temp/pojie/mobile_app/lib/providers/theme_provider.dart D:/temp/pojie/mobile_app/lib/theme/theme_extension.dart D:/temp/pojie/mobile_app/test/theme/sticker_diary_theme_test.dart
git commit -m "feat: add sticker diary theme base"
```

### Task 2: 补齐 ThemeExtension 的全量分发

**Files:**
- Modify: `D:/temp/pojie/mobile_app/lib/theme/theme_extension.dart`
- Test: `D:/temp/pojie/mobile_app/test/theme/sticker_diary_theme_test.dart`

- [ ] **Step 1: 写失败测试，覆盖全量 getter 分支**

在 `D:/temp/pojie/mobile_app/test/theme/sticker_diary_theme_test.dart` 增加断言，验证贴纸日记主题下这些 getter 可用且返回合理颜色/装饰：
- `primaryColor`
- `secondaryColor`
- `accentColor`
- `backgroundColor`
- `surfaceColor`
- `cardColor`
- `primaryTextColor`
- `secondaryTextColor`
- `tertiaryTextColor`
- `borderColor`
- `incomeColor`
- `expenseColor`
- `getCardDecoration()`
- `getInputDecoration()`
- `getButtonDecoration()`
- `getIconContainerDecoration()`
- `cardShadow`
- `smallShadow`

- [ ] **Step 2: 运行测试确认失败**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/theme/sticker_diary_theme_test.dart
```

Expected:
- 测试失败，提示新主题分支不完整或仍落到默认卡通

- [ ] **Step 3: 为所有 getter 增加贴纸日记分支**

在 `D:/temp/pojie/mobile_app/lib/theme/theme_extension.dart` 中显式补齐：
- 颜色 getter
- 圆角 getter
- 装饰 getter
- 阴影 getter
- 文本样式 getter

要求：
- 不允许依赖 `else` 自动回退卡通主题
- 分支顺序清晰，新增主题明确可见

- [ ] **Step 4: 检查 UTF-8 安全**

确认本次新增和修改的中文不会引入新的乱码，优先只增量改逻辑和干净字符串，不扩大历史乱码范围。

- [ ] **Step 5: 运行测试确认通过**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/theme/sticker_diary_theme_test.dart
```

Expected:
- 测试通过

- [ ] **Step 6: 提交阶段性代码**

```powershell
git add D:/temp/pojie/mobile_app/lib/theme/theme_extension.dart D:/temp/pojie/mobile_app/test/theme/sticker_diary_theme_test.dart
git commit -m "feat: add sticker diary theme extension support"
```

### Task 3: 接入设置页主题预览与选择样式

**Files:**
- Modify: `D:/temp/pojie/mobile_app/lib/screens/settings/settings_theme_styles.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/settings/settings_screen.dart`
- Test: `D:/temp/pojie/mobile_app/test/screens/settings_theme_preview_test.dart`

- [ ] **Step 1: 写失败测试，覆盖设置页主题预览**

在 `D:/temp/pojie/mobile_app/test/screens/settings_theme_preview_test.dart` 新增测试，至少验证：
- 设置页主题列表出现 `贴纸日记`
- 预览卡不会复用卡通主题颜色
- 选择弹窗使用新的预览样式分支

- [ ] **Step 2: 运行测试确认失败**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/screens/settings_theme_preview_test.dart
```

Expected:
- 测试失败，提示没有 `贴纸日记` 选项或样式仍走旧分支

- [ ] **Step 3: 接入 SettingsThemeStyles**

在 `D:/temp/pojie/mobile_app/lib/screens/settings/settings_theme_styles.dart` 中为：
- `cardStyle(...)`
- `dialogStyle(...)`
- `previewStyle(...)`

新增 `stickerDiary` 分支，确保预览卡、主题选择对话框与新主题本身风格一致。

- [ ] **Step 4: 接入设置页主题列表**

在 `D:/temp/pojie/mobile_app/lib/screens/settings/settings_screen.dart` 中：
- 确认主题列表能显示新主题
- 标题、预览文案、当前主题显示正确

- [ ] **Step 5: 运行测试确认通过**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/screens/settings_theme_preview_test.dart
```

Expected:
- 测试通过

- [ ] **Step 6: 提交阶段性代码**

```powershell
git add D:/temp/pojie/mobile_app/lib/screens/settings/settings_theme_styles.dart D:/temp/pojie/mobile_app/lib/screens/settings/settings_screen.dart D:/temp/pojie/mobile_app/test/screens/settings_theme_preview_test.dart
git commit -m "feat: add sticker diary theme preview styles"
```

### Task 4: 审计应用壳层与共享组件的默认回退

**Files:**
- Modify: `D:/temp/pojie/mobile_app/lib/screens/main_navigation.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/widgets/theme_wrapper.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/widgets/card_components.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/widgets/model_loading_dialog.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/widgets/themed_date_picker_dialog.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/widgets/themed_segmented_selector.dart`
- Test: `D:/temp/pojie/mobile_app/test/widgets/sticker_diary_shared_widgets_test.dart`

- [ ] **Step 1: 写失败测试，覆盖共享组件 fallback 风险**

在 `D:/temp/pojie/mobile_app/test/widgets/sticker_diary_shared_widgets_test.dart` 写测试，至少覆盖：
- `MainNavigation` 在贴纸日记主题下不走卡通 tab 颜色
- `ThemeWrapper` 不把新主题当成普通浅色空实现
- `ModelLoadingDialog` 有独立贴纸日记分支
- `ThemedDatePickerDialog` 有独立贴纸日记分支
- `ThemedSegmentedSelector` 有独立贴纸日记分支

- [ ] **Step 2: 运行测试确认失败**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/widgets/sticker_diary_shared_widgets_test.dart
```

Expected:
- 至少一个共享组件仍然回退到卡通或旧主题路径

- [ ] **Step 3: 审计 MainNavigation**

在 `D:/temp/pojie/mobile_app/lib/screens/main_navigation.dart` 中：
- 给新主题定义独立导航选中色系统
- 不再复用 `_getCartoonColor(...)`

- [ ] **Step 4: 审计 ThemeWrapper**

在 `D:/temp/pojie/mobile_app/lib/widgets/theme_wrapper.dart` 中：
- 决定新主题是否需要特殊背景包装
- 显式加分支，不依赖默认 child

- [ ] **Step 5: 审计共享组件**

逐个修改：
- `card_components.dart`
- `model_loading_dialog.dart`
- `themed_date_picker_dialog.dart`
- `themed_segmented_selector.dart`

要求：
- 每个文件都显式识别 `stickerDiary`
- 不允许“else 当 cartoon”

- [ ] **Step 6: 运行测试确认通过**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/widgets/sticker_diary_shared_widgets_test.dart
```

Expected:
- 测试通过

- [ ] **Step 7: 提交阶段性代码**

```powershell
git add D:/temp/pojie/mobile_app/lib/screens/main_navigation.dart D:/temp/pojie/mobile_app/lib/widgets/theme_wrapper.dart D:/temp/pojie/mobile_app/lib/widgets/card_components.dart D:/temp/pojie/mobile_app/lib/widgets/model_loading_dialog.dart D:/temp/pojie/mobile_app/lib/widgets/themed_date_picker_dialog.dart D:/temp/pojie/mobile_app/lib/widgets/themed_segmented_selector.dart D:/temp/pojie/mobile_app/test/widgets/sticker_diary_shared_widgets_test.dart
git commit -m "feat: support sticker diary theme in shared widgets"
```

### Task 5: 覆盖主页面与高频业务组件

**Files:**
- Modify: `D:/temp/pojie/mobile_app/lib/screens/home/home_screen.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/widgets/voice_recorder_dialog.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/notes/notes_screen.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/ledger/ledger_screen.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/data/data_screen.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/settings/help_screen.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/settings/backup_restore_screen.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/settings/wake_word_settings_screen.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/notes/type_management_screen.dart`
- Test: `D:/temp/pojie/mobile_app/test/screens/sticker_diary_page_theme_test.dart`

- [ ] **Step 1: 写失败测试，覆盖高频页面**

在 `D:/temp/pojie/mobile_app/test/screens/sticker_diary_page_theme_test.dart` 新增测试，至少验证：
- 首页输入框、机器人入口、通知卡片在新主题下渲染
- 笔记页/账本页/数据页在新主题下不出现卡通默认色
- 录音弹窗和帮助页不漏旧主题色

- [ ] **Step 2: 运行测试确认失败**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/screens/sticker_diary_page_theme_test.dart
```

Expected:
- 测试失败，显示页面或组件存在旧主题遗留色

- [ ] **Step 3: 接入首页与通知卡片**

修改：
- `home_screen.dart`
- `voice_recorder_dialog.dart`

目标：
- 输入框、机器人入口、通知卡片、弹窗都符合贴纸日记主题

- [ ] **Step 4: 接入笔记与账本页面**

修改：
- `notes_screen.dart`
- `ledger_screen.dart`
- `type_management_screen.dart`

目标：
- 卡片、标签、金额、类型按钮、弹窗全部联动新主题

- [ ] **Step 5: 接入数据页**

修改：
- `data_screen.dart`

目标：
- 统计卡片、图表、标签、空状态全部联动新主题

- [ ] **Step 6: 接入设置相关页面**

修改：
- `help_screen.dart`
- `backup_restore_screen.dart`
- `wake_word_settings_screen.dart`

目标：
- 与新主题整体气质一致

- [ ] **Step 7: 运行测试确认通过**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/screens/sticker_diary_page_theme_test.dart
```

Expected:
- 测试通过

- [ ] **Step 8: 提交阶段性代码**

```powershell
git add D:/temp/pojie/mobile_app/lib/screens/home/home_screen.dart D:/temp/pojie/mobile_app/lib/widgets/voice_recorder_dialog.dart D:/temp/pojie/mobile_app/lib/screens/notes/notes_screen.dart D:/temp/pojie/mobile_app/lib/screens/ledger/ledger_screen.dart D:/temp/pojie/mobile_app/lib/screens/data/data_screen.dart D:/temp/pojie/mobile_app/lib/screens/settings/help_screen.dart D:/temp/pojie/mobile_app/lib/screens/settings/backup_restore_screen.dart D:/temp/pojie/mobile_app/lib/screens/settings/wake_word_settings_screen.dart D:/temp/pojie/mobile_app/lib/screens/notes/type_management_screen.dart D:/temp/pojie/mobile_app/test/screens/sticker_diary_page_theme_test.dart
git commit -m "feat: apply sticker diary theme across major screens"
```

### Task 6: 图表、语义色和最终回归

**Files:**
- Modify: `D:/temp/pojie/mobile_app/lib/screens/data/data_screen.dart`
- Modify: `D:/temp/pojie/mobile_app/lib/screens/ledger/ledger_screen.dart`
- Test: `D:/temp/pojie/mobile_app/test/screens/sticker_diary_chart_palette_test.dart`

- [ ] **Step 1: 写失败测试，覆盖图表与语义色**

在 `D:/temp/pojie/mobile_app/test/screens/sticker_diary_chart_palette_test.dart` 中写测试，至少验证：
- 收入色为贴纸日记绿色系
- 支出色为贴纸日记粉红系
- 趋势图标签与柱子颜色正确
- 饼图分类配色不是旧卡通调色板

- [ ] **Step 2: 运行测试确认失败**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/screens/sticker_diary_chart_palette_test.dart
```

Expected:
- 测试失败，提示图表仍使用旧配色

- [ ] **Step 3: 调整图表与语义色**

在：
- `data_screen.dart`
- `ledger_screen.dart`

中补齐：
- 收入/支出色
- 趋势图收入支出柱色
- 分类图分组配色
- 柱顶标签颜色
- 汇总卡片语义色

- [ ] **Step 4: 运行专项测试**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/screens/sticker_diary_chart_palette_test.dart
```

Expected:
- 测试通过

- [ ] **Step 5: 运行总体验证**

Run:
```powershell
cd D:\temp\pojie\mobile_app
flutter test test/theme/sticker_diary_theme_test.dart
flutter test test/screens/settings_theme_preview_test.dart
flutter test test/widgets/sticker_diary_shared_widgets_test.dart
flutter test test/screens/sticker_diary_page_theme_test.dart
flutter test test/screens/sticker_diary_chart_palette_test.dart
android\\gradlew.bat assembleDebug --no-daemon
```

Expected:
- 主题相关测试全部通过
- `assembleDebug` 成功

- [ ] **Step 6: 提交最终代码**

```powershell
git add D:/temp/pojie/mobile_app/lib/screens/data/data_screen.dart D:/temp/pojie/mobile_app/lib/screens/ledger/ledger_screen.dart D:/temp/pojie/mobile_app/test/screens/sticker_diary_chart_palette_test.dart
git commit -m "feat: finalize sticker diary theme palette"
```
