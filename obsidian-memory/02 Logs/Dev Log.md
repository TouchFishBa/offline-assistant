# 开发日志

## 2026-04-03 字体系统离线化 + 帮助页子类型开关说明

### 字体系统重构（google_fonts → 本地 assets）
- 用户反馈 google_fonts 在离线环境无法切换字体，决定将全部字体打包为本地资源。
- **删除** `google_fonts: ^6.2.1` 依赖。
- 从 GitHub 下载 5 个中文字体 TTF 到 `assets/fonts/`（共 ~24.8MB）：
  - `ZCOOLKuaiLe-Regular.ttf`（1.4MB）→ 快乐圆润体
  - `ZCOOLQingKeHuangYou-Regular.ttf`（7.9MB）→ 手写黄油体
  - `MaShanZheng-Regular.ttf`（5.6MB）→ 楷书清秀体
  - `ZCOOLXiaoWei-Regular.ttf`（6.0MB）→ 萌萌可爱体（替换掉毛笔草书体 LiuJianMaoCao）
  - `ZhiMangXing-Regular.ttf`（3.9MB）→ 星点装饰体（替换掉 NotoSerifSC，后者 11MB 过大）
- `pubspec.yaml`：删除 `google_fonts`，在 `flutter.fonts:` 下声明 5 个字体家族。
- `theme_provider.dart`：删除 google_fonts import，更新 `AppFontStyle` 枚举（移除 liuJianMaoCao/notoSerifSc，新增 zcoolXiaoWei/zhiMangXing），`_applyFont()` 改为 `base.textTheme.apply(fontFamily: fontFamily)`。
- `appearance_screen.dart`：删除 google_fonts import，`_sampleText()` / `_sampleStyle()` 改用 `TextStyle(fontFamily: fontFamily)` 直接渲染。
- 编译验证：`flutter build apk --debug --target-platform android-arm64` → **BUILD SUCCESSFUL**。

### 帮助页「子类型是什么」新增开关说明
- 用户反馈帮助页（`help_screen.dart`）中的「子类型是什么」卡片缺少笔记子类型开关的说明。
- 在「笔记 & 待办分类」说明块之后、「去管理子类型」按钮之前新增：
  - **文字块**：解释笔记页面右上角「子类型」开关的作用（开启按子类型分组，关闭按时间顺序）。
  - **_HelpSubtypeSwitchPreview**：双列对比预览图，模拟真实 AppBar + 小型 Switch 图标，左侧"关闭"→时间顺序，右侧"开启"→工作/生活分组，颜色随主题自适应。
- 新增内部 widget 类（全部声明在 `help_screen.dart` 文件末尾）：`_HelpSubtypeSwitchPreview`、`_HelpPreviewPanel`、`_HelpMiniSwitch`、`_HelpFakeGroupLabel`、`_HelpFakeRow`。
- 编译验证：**BUILD SUCCESSFUL**。

### PowerShell 编码事故与修复
- 操作失误：用 `Set-Content` 截断 `usage_guide_screen.dart` 时，PS 5.1 以 ANSI/GBK 覆写，把已有的直接中文字符全部变成乱码（如"瀛愮被"）。
- 修复：将乱码的 4 条字符串改用 `\uXXXX` Unicode 转义写入，彻底避免编码依赖。
- **规则更新**：已追加到 `04 Rules/Project Rules.md`——禁止 `Set-Content` 写 Dart 文件，删除代码一律用 `replace_string_in_file`，中文字符串内容用 `\uXXXX` 转义。

## 2026-04-03 外观与字体系统升级

- 修复账本汇总卡片标签文字在少女粉主题下不可见（白底白字）。
- 新增**每主题独立图表颜色**（柱状图 + 饼图）：
  - 柱状图：`barIncomeColor` / `barExpenseColor` 新增到 `ThemeExtension`，5 个主题各有不同颜色对。
  - 饼图：新增 `getThemePiePalette(AppThemeType, isIncome)` 静态函数，每主题有独立 5 色调色板；`data_screen` 在第一个 await 前捕获主题类型以避免 async gap context 问题。
- 新增 **字体风格系统**：
  - 安装 `google_fonts: ^6.2.1`（APK 增量约 +0.5MB）。
  - 新增 `AppFontStyle` 枚举（system / nunito / quicksand / dm_sans / exo2 / lora），持久化到 SharedPreferences key `app_font`。
  - `ThemeProvider._applyFont()` 在 `lightTheme` / `darkTheme` 中自动套用，全局生效，中文自动 fallback 到系统字体。
- 新建 `lib/screens/settings/appearance_screen.dart`：
  - 主题区：横向滚动卡片，每张展示三色点+名称+描述，选中高亮+光晕。
  - 字体区：纵向列表，每行含字体名称+实时样本文字（用各 Google Font 渲染）。
- `settings_screen.dart`：原"主题选择"弹窗改为跳转 `AppearanceScreen`，删除旧对话框代码，入口文字改为"外观与字体"。
- 编译：`flutter build apk --debug --target-platform android-arm64` → **BUILD SUCCESSFUL**。
- 新增 / 修改文件：pubspec.yaml, theme_provider.dart, theme_extension.dart, data_screen.dart, appearance_screen.dart（新建）, settings_screen.dart, ledger_screen.dart（汇总卡片 bug fix）。

## 2026-04-03 新增「少女粉」主题（全组件覆盖）

- 为 Flutter 记账 App 设计并实现了第 5 套主题 **少女粉（Girlish）**，定位：女生第一眼就喜欢的樱花梦幻风格。
- 主题类型：`Brightness.light` + 渐变背景（同 glass/warmNight 使用透明 Scaffold）。
- 核心色板：
  - 主色 `#F472B6`（pink-400）、辅色 `#A78BFA`（violet-400）、强调色 `#FB7185`（rose-400）
  - 文字主色 `#4A1942`（深洋紫，与粉色和谐搭配）
  - 背景渐变：`#FFF5F8 → #FFF0F5 → #F5EDFF`（粉→浅粉→薰衣草）
- 新建文件：`lib/theme/girlish_theme.dart`，包含全部颜色常量、渐变、阴影、`ThemeData`（ColorScheme、AppBar/BottomNav/Input/Button/Chip 等全套）。
- 更新的基础设施文件（4 个）：
  - `theme_provider.dart`：新增枚举 `girlish('少女粉', 'girlish')`，`isGirlishTheme` getter，lightTheme/darkTheme/themeMode 分支。
  - `theme_extension.dart`：全部 ~30+ getter/decoration/shadow/fontWeight 分支补充 girlish 条件；修正 `isCartoonTheme` 排除 girlish。
  - `theme_wrapper.dart`：添加 girlish 渐变背景块。
  - `settings_theme_styles.dart`：3 个样式方法（cardStyle/dialogStyle/previewStyle）补充 girlish case。
- 更新的页面文件（9 个）：所有页面的 Scaffold 透明判断从 `glass || warmNight` 升级为 `glass || warmNight || girlish`；settings_screen 追加主题描述"樱花梦幻，少女心动"。
- 更新的 Widget 组件文件（6 个）：
  - `home_screen.dart`：7 种反馈气泡独立配色（花费→深粉、收入→薄荷、笔记→薰衣草……）、输入栏/边框/阴影全套替换。
  - `ledger_screen.dart`：月度汇总渐变白→浅粉，分割线透明粉。
  - `card_components.dart`：卡片背景纯白，标签按收支/笔记分类给玫瑰/翠绿/紫罗兰/粉色。
  - `themed_date_picker_dialog.dart`：Surface 白卡粉边框，Header 粉紫渐变。
  - `themed_segmented_selector.dart`：选中浅粉底+粉边，未选白卡+淡粉边。
  - `model_loading_dialog.dart`：11 个主题变量全部更新为少女粉色系。
- 编译验证：`flutter build apk --debug --target-platform android-arm64` → **BUILD SUCCESSFUL**，产物正常生成。
- 修改文件总计：1 新建 + 16 修改，共 17 个文件。

## 2026-04-02 后台唤醒第三轮修复（录音器重建）

- 前两轮修复未生效，录音 energy 仍为 0.00000，根因进一步定位：
  - Flutter `record` 插件的 `AudioRecorder` 实例在原生 `AudioTrack` 播放后内部状态被污染
  - 同一个 `AudioRecorder` 对象 `stop()` + 重新 `startStream()` 不能让底层 `AudioRecord` 恢复正常
  - 必须 `dispose()` 旧录音器、`new AudioRecorder()` 才能让 Android 重新建立音频采集通道
- 本轮修复内容：
  - `SenseVoiceService.startListening()`：
    - 在权限检查前，强制 `stop()` + `dispose()` + 重新 `new AudioRecorder()`
    - `_audioDeviceCooldown` 从 220ms 提升到 500ms
    - 移除了旧的 `try { _recorder?.stop(); } catch (_) {}` 片段（已合并到重建逻辑中）
  - `WakeWordService.startListening()`：
    - 不再判断 `_recorder == null`，每次都 `stop()` + `dispose()` + 重新 `new AudioRecorder()`
  - `MainActivity.kt` `abandonAudioFocusForPlayback()`：
    - 追加 `audioManager.mode = AudioManager.MODE_NORMAL`，强制重置系统音频路由
- 编译验证：`assembleDebug` BUILD SUCCESSFUL。
- 排障结论追加：**`record` 插件的 `AudioRecorder` 实例在原生 AudioTrack 播放后必须 dispose+重建，stop+start 不够**。

## 2026-04-02 后台唤醒第二轮修复（核心修复）

- 第一轮修复未生效，根因重新定位后发现核心问题在原生层：
  - `MainActivity.kt` 的 `playWavFile()` / `playPcm16()` / `startPcmStream()` **完全没有 AudioFocus 管理**：播放"我在"后，Android 音频系统不知道播放已结束，持续抑制麦克风录入，导致 SenseVoice 录到的 energy 全程为 0.00000～0.00002（VAD 阈值 0.0025），3 秒无语音就自动停止了。
  - 这个问题同时影响前台悬浮窗和后台悬浮窗的录音链路，也影响唤醒词检测（如果前一次 TTS 播放后唤醒监听重启，同样录到静音数据）。
- 本轮修复内容（4 个文件）：
  - `MainActivity.kt`：
    - 新增 `requestAudioFocusForPlayback()` 和 `abandonAudioFocusForPlayback()` 方法
    - `playWavFile()`、`playPcm16()` 入口请求 `AUDIOFOCUS_GAIN_TRANSIENT`，finally 释放
    - `startPcmStream()` 入口请求，`finishPcmStream()` 和 `stopAudioPlayback()` 释放
  - `app_provider.dart`：
    - `_runBackgroundWakeFlow()`：`playWakeAck()` 后增加 500ms 延迟（等待音频硬件恢复）
    - `didChangeAppLifecycleState()`：仅 `paused` 和 `resumed` 触发 `_prepareVoiceFeaturesInBackground()`；`inactive`/`hidden`/`detached` 只更新 `_isAppInForeground`；唤醒流程运行中跳过触发，避免反复重启唤醒监听
  - `floating_xiaoji_widget.dart`：
    - `_onWakeup()`：`playWakeAck()` 后增加 500ms 延迟
- 本轮保留的上一轮修复：
  - finally 块顺序修复（`_isBackgroundWakeFlowRunning = false` 在 `startWakeWordService()` 之前）
  - `_ensureWakeWordServiceStarted` 的 `forceRestart` 参数
  - `FloatingXiaojiWidget` 的 `resumed` 事件 `isBackgroundWakeFlowRunning` 守卫
- 编译验证：`assembleDebug` BUILD SUCCESSFUL。
- 排障结论：**以后任何"播放完音频/TTS后录音无声"的问题，首先检查 AudioFocus 是否正确请求和释放**。

## 2026-04-02 后台唤醒三连修

- 修复了后台唤醒只能触发一次的问题（Bug 3）：
  - 根因：`_runBackgroundWakeFlow()` 的 `finally` 块中，`startWakeWordService()` 在 `_isBackgroundWakeFlowRunning = false` 之前被调用，导致 `shouldSyncWakeWordRuntime()` 判定唤醒流程未结束而跳过重启。
  - 修复：把 `_isBackgroundWakeFlowRunning = false` 和 `notifyListeners()` 移到 `startWakeWordService()` 调用之前。
- 修复了首次必须前台唤醒才能后台工作的问题（Bug 1）：
  - 根因：App 前台转后台时，`_ensureWakeWordServiceStarted()` 看到 `isListening = true` 直接跳过，但底层音频流可能已被系统回收（前台 Service 尚未启动）。
  - 修复：为 `_ensureWakeWordServiceStarted()` 增加 `forceRestart` 参数；`_syncWakeWordRuntime()` 在非前台状态下传入 `forceRestart: true`，强制 stop + start 重建音频流。
- 修复了后台唤醒录音被中断/悬浮窗消失的问题（Bug 2）：
  - 根因：`wakeScreen()` 点亮屏幕后系统发 `resumed` 事件，`FloatingXiaojiWidget` 收到后无条件执行 `hideFloatingUI()` 隐藏了原生悬浮窗。
  - 修复：`FloatingXiaojiWidget.didChangeAppLifecycleState(resumed)` 中检查 `appProvider.isBackgroundWakeFlowRunning`，为 true 时跳过隐藏。
- 修改文件：
  - `mobile_app/lib/providers/app_provider.dart`：finally 块顺序 + `_ensureWakeWordServiceStarted` 加 `forceRestart` + `_syncWakeWordRuntime` 传参
  - `mobile_app/lib/widgets/floating_xiaoji_widget.dart`：生命周期回调加后台流程守卫
- 编译验证：`assembleDebug` BUILD SUCCESSFUL。

## 2026-03-31

- 补充了项目级“模块实现方式地图”，把 `AppProvider`、唤醒词、STT、TTS、LLM、悬浮窗、原生桥接、持久化和前后台唤醒策略的实现方式统一记录到项目记忆中，后续修改出错时优先按这张地图回查。
- 为自定义唤醒词增加更贴近口语的发音变体思路，重点提升类似“儿子”这类词的命中机会。
- 唤醒词回调改成透传真实命中的关键词，不再固定写成“小记”。
- 自定义唤醒词区域加入语音输入按钮，支持先识别再添加；已添加唤醒词列表默认折叠，由用户手动展开。
- 模型加载弹窗里的唤醒状态判断提前同步持久化配置，减少“已开启却显示无需加载”的误判。
- 在自定义唤醒词标题旁补充短提示，提醒用户唤醒不稳定时可尝试语音重新添加。
- 记录新的协作偏好：我可以更积极评估是否启用子代理，但是否开启仍以完成率和任务耦合度为准。
- 修复了后台唤醒只弹原生悬浮窗、不继续后续语音流程的问题，后台唤醒链路改为由 `AppProvider` 直接串行接管。
- 修复了前台悬浮窗和后台唤醒相互干扰的问题，继续把前后台唤醒运行时控制收口到 `voice_activation_policy.dart` 一类策略层判断。
- 确认并修正了首页文字输入的排队入口：队列逻辑本体没有丢，真正的问题是首页输入栏把“处理中继续提交”禁用了；现已恢复为 LLM 已加载就允许继续提交，后续自动进队列。
- 首页状态区重新补回排队信息展示，当前采用“处理中主状态 + 排队提示”这一套结构，后续如果还要优化，只建议调视觉，不要再改队列入口逻辑。
- 账本页右下角 `+` 已接通为手动创建交易记录弹窗，复用编辑弹窗样式，新建模式默认值为空。
- 账本页右上角筛选按钮已实现，支持收支类型单选、分类多选和自定义起止日期，筛选后顶部标题直接显示用户的日期范围。
- 笔记页右下角 `+` 已接通为“创建记录”弹窗，支持 `MEDIA / TODO / NOTE` 三个父类，且“选择类型”区域展示当前父类下的子类；若无子类则显示“无”。
- 约定记忆维护方式：模块实现和稳定结论优先写 `Project Memory.md`，当日修改点与阶段性修复过程优先写 `Dev Log.md`。

## 2026-03-30

- 优化“随时唤醒语音助手”设置页，确认阈值必须真实生效，滑动时只更新展示，松手后再真正写入。
- 调整自定义唤醒词默认项和监听逻辑，默认展示 `小记`，并持续排查“添加成功但命中不稳定”的问题。
- 修正主题跟随系统变化的问题，让卡通、极简、玻璃等主题固定使用项目自己的主题模式。
- 重构模型加载弹窗的配色和结构，统一模型加载提示到全局弹窗。
- 开始集中清理项目中的中文乱码，优先修复会进入日志和播报链路的中文文案。
- 补充长期记忆，记录“短字唤醒词更新成功不等于命中成功”等排查结论。

## 2026-03-29

- 创建独立的 Obsidian 项目记忆库：`D:\temp\pojie\obsidian-memory`。
- 将原始记忆拆分为项目记忆、开发日志、架构决策和项目规则，便于长期维护。
- 记录模型加载弹窗、主题联动、语音链路调试等关键结论，作为后续开发基线。

## 2026-04-01

- 清理了一批已确认未被 `lib/` 运行链路引用的历史残留文件，减少后续搜索、排错和改动时误进旧页面或备份文件的风险。
- 本轮删除的文件：
  - `D:\temp\pojie\mobile_app\lib\screens\notes\notes_screen_simple_backup.dart`
  - `D:\temp\pojie\mobile_app\lib\services\tts_service.dart.bak`
  - `D:\temp\pojie\mobile_app\lib\screens\home_screen.dart`
  - `D:\temp\pojie\mobile_app\lib\screens\settings_screen.dart`
- 删除原因记录：
  - `notes_screen_simple_backup.dart`：笔记页旧备份文件，无当前入口引用。
  - `tts_service.dart.bak`：TTS 手工备份文件，不参与应用运行，只会干扰定位和搜索。
  - `screens/home_screen.dart`：旧版根目录首页容器，当前实际使用的是 `screens/home/home_screen.dart`。
  - `screens/settings_screen.dart`：旧版根目录设置页，当前实际使用的是 `screens/settings/settings_screen.dart`。
- 约定：如果后续排查时感觉“某个旧页面以前存在过”，先回看这条日志确认是否属于已删除残留，再判断是不是当前主链路回归。

- 继续清理运行链路外的兼容壳代码：`D:\temp\pojie\mobile_app\lib\widgets\theme_wrapper.dart` 中 4 个 `@Deprecated` 兼容方法已删除，仅保留仍被使用的 `ThemeWrapper` 组件本体。
- 本轮确认但未删除的代码：`D:\temp\pojie\mobile_app\lib\services\database_service.dart` 里的 `query(Map<String, dynamic> cmd)` 旧兼容入口，因为它当前仍被 `AppProvider` 真正调用，暂不属于可安全删除范围。
- 继续清理旧页面链路：删除了 `D:\temp\pojie\mobile_app\lib\screens\chat_screen.dart`、`D:\temp\pojie\mobile_app\lib\screens\history_screen.dart`、`D:\temp\pojie\mobile_app\lib\widgets\voice_recorder_dialog.dart`，并同步移除了 `AppProvider` 中仅供旧历史页使用的 `_history`、`history` getter、`loadHistory()`。
- 删除依据：
  - `ChatScreen`、`HistoryScreen` 在当前 `lib/` 中已无任何入口引用。
  - `voice_recorder_dialog.dart` 只被旧 `chat_screen.dart` 调用。
  - `provider.history` 与 `loadHistory()` 只被旧 `history_screen.dart` 使用。
- 本轮确认但未删除：`database_service.dart` 中的 `query(Map<String, dynamic> cmd)` 兼容入口仍被 `AppProvider` 引用，继续保留。
- 冗余清理过程中确认 `voice_recorder_dialog.dart` 不是废文件：当前首页 `lib/screens/home/home_screen.dart` 仍直接依赖 `showVoiceRecorderDialog(...)`，因此已立即恢复为最小可用实现并继续保留。
- 本轮编译验证：删除 `mobile_app/build` 后重新执行 `android/gradlew.bat assembleDebug`，构建已跑通；构建日志中的 `record_android` Kotlin daemon / incremental cache 噪音在清理缓存后未再阻断最终产物生成。
- 修复了首页语音输入弹窗被最小恢复版本意外改形的问题：当前 `voice_recorder_dialog.dart` 已重新收回到手动停止录音语义，并恢复为更贴近项目主题的波纹录音动画和按钮样式。

## 2026-04-01 Services 冗余清理（第二批）
- 删除 lib/services/ai_parser.dart：确认无任何主应用代码引用，仅与旧 AIParseResult 解析链自成体系，未接入当前 AppProvider/LLM 主链路。
- 删除 lib/services/database_helper.dart：确认无任何主应用代码引用，属于旧数据库访问实现；当前实际运行链路使用 lib/services/database_service.dart。
- 保留 lib/services/tts_stream_chunker.dart：确认仍被 lib/services/tts_stream_worker.dart 正常引用，不能删除。
- 本批删除后需重点回归测试：首页文字指令、语音输入、账本/笔记/数据页面的数据库读写。
## 2026-04-01 冗余清理补充（widgets / utils / channels 复查）

- 本轮采用“先并行只读复查，再做低风险删除”的方式，不直接对原生桥接层做激进清理。
- `D:\temp\pojie\mobile_app\lib\utils\time_processor.dart` 已重写为仅保留当前主链路仍在使用的 3 个入口：
  - `processTime()`
  - `processTimeRange()`
  - `getSupportedFormats()`
- 同一文件内已删除的未引用旧接口：
  - `processFromAI()`
  - `isCompareTime()`
  - `getCompareRanges()`
  - `formatTimestamp()`
  - `formatTimeRange()`
  - `isValidTimeString()`
  - `TimeProcessResult`
  - `AdvancedTimeProcessor`
- `D:\temp\pojie\mobile_app\lib\widgets\card_components.dart` 本轮只做复查，没有删除；原因是其中 `NoteCard` 仍被 `notes_screen.dart` 使用，文件本身又混有历史乱码，后续若继续清理应只按单个未引用组件处理。
- `D:\temp\pojie\mobile_app\lib\channels` 与 Android 原生桥接层本轮未删除代码；原因是未拿到足够稳定的“可安全删除”结论，避免再次误删原生主链路。
- 本轮清理后已重新执行 `android/gradlew.bat assembleDebug`，编译通过。

## 2026-04-01 收尾补充

- 今日继续按“入口 -> 页面 -> 页面专属依赖 -> services -> widgets/utils/channels”的顺序做冗余清理，原则保持为：只删确认未引用的代码，删完必须重新编译，误删立即恢复。
- 本轮 `utils` 模块实际收口为：
  - `D:\temp\pojie\mobile_app\lib\utils\time_processor.dart` 只保留主链路仍在使用的 `processTime()`、`processTimeRange()`、`getSupportedFormats()`。
  - 删除了未被当前主链路使用的旧接口：`processFromAI()`、`isCompareTime()`、`getCompareRanges()`、`formatTimestamp()`、`formatTimeRange()`、`isValidTimeString()`、`TimeProcessResult`、`AdvancedTimeProcessor`。
- `widgets/card_components.dart` 本轮确认不宜直接继续拆，因为 `NoteCard` 仍被 `notes_screen.dart` 使用，且文件本身有历史乱码，后续如继续清理应只按单个未引用组件精拆。
- `channels` 与 Android 原生桥接层本轮只做了只读复查，没有删除任何代码，避免再次误删主链路。
- 今日多次重新执行 `android/gradlew.bat assembleDebug`，当前工作区编译通过。
- 数据页“本年趋势图有问题”这条反馈，用户随后确认是误判；当前不作为 bug 记录，明天继续下一轮检查时无需优先追这个方向。

## 2026-04-02

- 今天继续按固定顺序做冗余清理：入口链 -> 页面层 -> 页面专属依赖 -> services -> widgets/theme/utils -> channels/android；原则保持不变，只删确认未引用的代码，删完立即编译。
- 本轮先完成一批低风险符号级清理，编译已通过：
  - `D:\temp\pojie\mobile_app\lib\channels\floating_overlay_channel.dart`
    - 重写为干净 UTF-8 版本，保留当前仍在使用的主链路接口。
    - 删除未被主应用代码引用的 `triggerLLMReplyCallback()`。
    - 删除未被主应用代码引用的 `requestOverlayPermission()`。
  - `D:\temp\pojie\mobile_app\android\app\src\main\kotlin\com\example\voice_assistant\FloatingOverlayService.kt`
    - 删除未被任何 `lib/` 或 Android 主链路代码调用的 `sendWakeWordEvent()`、`sendASRResult()`、`sendLLMReply()`、`dismissLockscreenNotification()`。
    - 随后复查确认 `sendEventToFlutter()` 也已失去调用点，继续删除。
  - `D:\temp\pojie\mobile_app\android\app\src\main\kotlin\com\example\voice_assistant\LLMBridge.kt`
    - 删除未使用的构造参数 `context`，构造函数改为无参。
  - `D:\temp\pojie\mobile_app\android\app\src\main\kotlin\com\example\voice_assistant\MainActivity.kt`
    - 同步把 `LLMBridge(this)` 调整为 `LLMBridge()`。
  - `D:\temp\pojie\mobile_app\lib\theme\glass_theme.dart`
    - 删除未引用组件 `GlassContainer`、`NeonButton`。
  - `D:\temp\pojie\mobile_app\lib\theme\minimal_theme.dart`
    - 删除未引用组件 `MinimalCard`、`MinimalButton`。
- 本轮明确没有删除的内容：
  - `D:\temp\pojie\mobile_app\lib\widgets\card_components.dart` 中的 `AppCard` / `TransactionCard` 仍待处理，原因是文件存在历史编码问题，后续应单独精拆，避免误伤 `NoteCard`。
  - `D:\temp\pojie\mobile_app\lib\utils\time_parser.dart` 中的 `TimeParserUtil` 本轮未删，原因是该文件尾部与历史乱码粘连，补丁风险高，需要单独收尾。
- 编译验证：
  - 清理 `build` 后重新执行 `android/gradlew.bat assembleDebug`。
  - 最终结果为 `BUILD SUCCESSFUL`，说明本轮删除未破坏当前主应用构建链路。
