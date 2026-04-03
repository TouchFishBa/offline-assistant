# 原生悬浮窗统一改造实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 统一三处重复的小记功能，保留原生悬浮窗，删除Flutter悬浮窗及相关UI，改造原生悬浮窗为球形UI并打通LLM处理流程

**Architecture:** 原生悬浮窗作为全局入口，通过Canvas绘制球形UI，通过EventChannel接收唤醒词和识别结果，通过新增MethodChannel接收LLM处理完成回调

**Tech Stack:** Android Kotlin, Flutter Dart, Platform Channels (EventChannel/MethodChannel), Canvas, VAD, Wake Word Detection

---

## 文件结构映射

### 新增文件
- 无（复用现有原生悬浮窗框架）

### 修改文件
```
mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/
  ├── XiaojiOverlayWindow.kt          # 球形UI + Canvas绘制 + 状态动画
  └── MainActivity.kt                 # 新增MethodChannel处理

mobile_app/lib/providers/app_provider.dart  # 移除GlobalWakeTrigger调用，增加overlay channel回调
mobile_app/lib/main.dart             # 移除悬浮窗相关import和widget
mobile_app/lib/screens/home/home_screen.dart  # 移除右上角按钮
```

### 删除文件
```
mobile_app/lib/widgets/global_wake/
  ├── floating_window.dart
  ├── voice_interaction_ui.dart
  └── lock_screen_ui.dart

mobile_app/lib/services/global_wake/
  ├── floating_window_manager.dart
  ├── global_wake_provider.dart
  └── global_wake_trigger.dart

mobile_app/lib/widgets/xiaoji_interaction_screen.dart
mobile_app/lib/screens/global_wake_settings.dart
```

---

## 任务分解

### 阶段一：代码清理（删除冗余）

#### Task 1: 删除Flutter悬浮窗模块

**Files:**
- 删除：`mobile_app/lib/widgets/global_wake/floating_window.dart`
- 删除：`mobile_app/lib/widgets/global_wake/voice_interaction_ui.dart`
- 删除：`mobile_app/lib/widgets/global_wake/lock_screen_ui.dart`
- 删除：`mobile_app/lib/services/global_wake/floating_window_manager.dart`
- 删除：`mobile_app/lib/services/global_wake/global_wake_provider.dart`
- 删除：`mobile_app/lib/services/global_wake/global_wake_trigger.dart`

- [ ] **Step 1: 确认删除文件列表**
  - 使用glob验证这些文件存在
  - 确保无其他依赖（已完成grep分析）

- [ ] **Step 2: 删除所有6个文件**
  ```bash
  rm mobile_app/lib/widgets/global_wake/floating_window.dart
  rm mobile_app/lib/widgets/global_wake/voice_interaction_ui.dart
  rm mobile_app/lib/widgets/global_wake/lock_screen_ui.dart
  rm mobile_app/lib/services/global_wake/floating_window_manager.dart
  rm mobile_app/lib/services/global_wake/global_wake_provider.dart
  rm mobile_app/lib/services/global_wake/global_wake_trigger.dart
  ```

- [ ] **Step 3: 验证删除成功**
  ```bash
  ls mobile_app/lib/widgets/global_wake/  # 应为空或不存在
  ls mobile_app/lib/services/global_wake/  # 应为空或不存在
  ```

- [ ] **Step 4: 清理空目录（如有）**
  ```bash
  rmdir mobile_app/lib/widgets/global_wake 2>/dev/null || true
  rmdir mobile_app/lib/services/global_wake 2>/dev/null || true
  ```

- [ ] **Step 5: 提交更改**
  ```bash
  git add -u
  git commit -m "chore: delete flutter overlay module (phase1-1)"
  ```

---

#### Task 2: 删除小记全屏交互界面和设置页面

**Files:**
- 删除：`mobile_app/lib/widgets/xiaoji_interaction_screen.dart`
- 删除：`mobile_app/lib/screens/global_wake_settings.dart`

- [ ] **Step 1: 确认删除文件存在且无重要引用**
  ```bash
  grep -r "xiaoji_interaction_screen" mobile_app/lib --include="*.dart" || echo "No references"
  grep -r "global_wake_settings" mobile_app/lib --include="*.dart" || echo "No references"
  ```

- [ ] **Step 2: 删除文件**
  ```bash
  rm mobile_app/lib/widgets/xiaoji_interaction_screen.dart
  rm mobile_app/lib/screens/global_wake_settings.dart
  ```

- [ ] **Step 3: 提交**
  ```bash
  git add -u
  git commit -m "chore: delete xiaoji interaction screen and settings page (phase1-2)"
  ```

---

#### Task 3: 修改main.dart移除悬浮窗引用

**Files:**
- Modify: `mobile_app/lib/main.dart`

- [ ] **Step 1: 读取当前main.dart内容并定位修改点**
  - Line 6: 删除 `import 'services/global_wake/global_wake_provider.dart';`
  - Line 50: 删除 `ChangeNotifierProvider(create: (context) => GlobalWakeProvider())`
  - Line 60-66: 删除 `Stack(children: [MainNavigation(), const FloatingWindow()])`，改为直接返回 `MainNavigation()`
  - Line 70: 删除全局路由 `'/global-wake-settings'`

- [ ] **Step 2: 执行修改**
  - 使用edit工具精确删除对应行
  - 确保语法正确

- [ ] **Step 3: 编译验证**
  ```bash
  cd mobile_app
  flutter analyze  # 应无错误
  ```

- [ ] **Step 4: 提交**
  ```bash
  git add lib/main.dart
  git commit -m "refactor: remove floating window from main app (phase1-3)"
  ```

---

#### Task 4: 修改home_screen.dart移除右上角按钮

**Files:**
- Modify: `mobile_app/lib/screens/home/home_screen.dart`

- [ ] **Step 1: 定位并删除按钮**
  - 删除 Line 190-196 的 `IconButton(Icons.voice_chat)`
  - 删除 Line 148-151 的 `_showXiaojiInteractionScreen()` 方法
  - 删除 import: `import '../../widgets/xiaoji_interaction_screen.dart';`

- [ ] **Step 2: 验证无语法错误**
  ```bash
  flutter analyze mobile_app/lib/screens/home/home_screen.dart
  ```

- [ ] **Step 3: 提交**
  ```bash
  git add lib/screens/home/home_screen.dart
  git commit -m "refactor: remove voice_chat button from home screen (phase1-4)"
  ```

---

#### Task 5: 修改app_provider.dart移除GlobalWakeTrigger

**Files:**
- Modify: `mobile_app/lib/providers/app_provider.dart`

- [ ] **Step 1: 删除import**
  - 删除 `import '../services/global_wake/global_wake_trigger.dart';`

- [ ] **Step 2: 删除所有GlobalWakeTrigger调用**
  - 搜索 `GlobalWakeTrigger.` 并删除相关行（约2处：Line 945 trigger, Line 975 hideFloatingWindow）
  - 注意：保留 `_wakeWordService.startListening()` 等逻辑

- [ ] **Step 3: 验证analyze**
  ```bash
  flutter analyze mobile_app/lib/providers/app_provider.dart
  ```

- [ ] **Step 4: 提交**
  ```bash
  git add lib/providers/app_provider.dart
  git commit -m "refactor: remove GlobalWakeTrigger calls from AppProvider (phase1-5)"
  ```

---

### 阶段二：原生悬浮窗UI改造

#### Task 6: 改造XiaojiOverlayWindow.kt为球形Canvas绘制

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/XiaojiOverlayWindow.kt`

- [ ] **Step 1: 分析现有实现**
  - 当前使用XML布局 `xiaoji_overlay.xml`（方形卡片）
  - 状态通过 `setState(State)` 切换
  - 使用 `AnimationController` 实现动画（pulse、breathe）

- [ ] **Step 2: 设计球形Canvas View**
  - 创建内部类 `BallView(context)` 继承 `View`
  - 重写 `onDraw(Canvas canvas)` 绘制：
    - 背景渐变球体（根据状态颜色）
    - 中央🤖 Logo（可先用emoji字符串绘制，或Bitmap）
    - 特效层（波纹、光晕）
  - 尺寸：直径 80dp（可配置）

- [ ] **Step 3: 替换overlayView内容**
  - 修改 `show()` 方法：
    ```kotlin
    overlayView = BallView(context)  // 替换LayoutInflater.inflate
    ```
  - 或保留FrameLayout作为容器，内部添加BallView

- [ ] **Step 4: 实现状态颜色映射**
  ```kotlin
  private fun getStateColor(state: State): Int {
      return when (state) {
          State.idle -> Color.parseColor("#9E9E9E")
          State.wakeup -> Color.parseColor("#4CAF50")
          State.recording -> Color.parseColor("#F44336")
          State.processing -> Color.parseColor("#FF9800")
          State.speaking -> Color.parseColor("#9C27B0")
          State.error -> Color.parseColor("#B71C1C")
      }
  }
  ```

- [ ] **Step 5: 适配动画**
  - 保持现有 `AnimationController` 机制
  - 在 `BallView` 的 `onDraw` 中使用 `animation.value` 绘制动态效果
  - 不同状态启动不同动画：
    - recording: 快速脉冲波纹
    - processing: 旋转流光（使用Matrix旋转Canvas）
    - speaking: 音频波形（需要从VadRecorderService获取音量数据？或静态）
    - wakeup: 单次放大脉冲

- [ ] **Step 6: 绘制Logo**
  - 简单方案：`canvas.drawText("🤖", x, y, textPaint)` 绘制emoji
  - 高级方案：加载Bitmap `BitmapFactory.decodeResource(resources, R.drawable.ic_robot_logo)`
  - Logo颜色根据状态tint：`PorterDuffColorFilter`

- [ ] **Step 7: 调整位置和大小**
  - 初始位置：`lp.y = dpToPx(80)`（保持）
  - BallView尺寸：`80dp` 直径 → 在 `onMeasure` 中设定

- [ ] **Step 8: 保持拖拽功能**
  - 现有 `makeDraggable()` 依赖 `overlayView` 的触摸监听，需保留
  - BallView的 `onTouchEvent` 需正确处理拖拽

- [ ] **Step 9: 测试UI效果**
  - 运行App，触发唤醒词，观察球体显示
  - 验证各状态颜色切换
  - 检查动画流畅度

- [ ] **Step 10: 提交**
  ```bash
  git add mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/XiaojiOverlayWindow.kt
  git commit -m "feat: spherical overlay UI with Canvas (phase2-1)"
  ```

---

#### Task 7: 改造xiaoji_overlay.xml（可选）

**Files:**
- Modify: `mobile_app/android/app/src/main/res/layout/xiaoji_overlay.xml`

- [ ] **决策点**：如果Task6完全用Canvas绘制，此XML可清空或删除
  - 方案A：清空内容，只保留根容器（BallView直接添加到WindowManager）
  - 方案B：删除XML引用，代码中创建BallView

- [ ] **Step 1: 检查XiaojiOverlayWindow.show()是否还使用inflate**
  - 如果已改为 `BallView(context)`，XML不再需要

- [ ] **Step 2: 删除或清空XML（选其一）**
  ```bash
  # 方案A：清空
  echo '<?xml version="1.0" encoding="utf-8"?><FrameLayout xmlns:android="http://schemas.android.com/apk/res/android" />' > mobile_app/android/app/src/main/res/layout/xiaoji_overlay.xml
  
  # 方案B：删除（如果代码不再引用）
  rm mobile_app/android/app/src/main/res/layout/xiaoji_overlay.xml
  ```

- [ ] **Step 3: 提交**
  ```bash
  git add mobile_app/android/app/src/main/res/layout/xiaoji_overlay.xml
  git commit -m "chore: clear unused overlay layout (phase2-2)"
  ```

---

### 阶段三：打通Flutter→原生回调

#### Task 8: MainActivity新增MethodChannel

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/MainActivity.kt`

- [ ] **Step 1: 读取MainActivity.kt找到现有Channel**
  - 已有EventChannel：`com.example.voice_assistant/wake_word`
  - 已有MethodChannel：`com.example.voice_assistant/llm`

- [ ] **Step 2: 新增overlay控制Channel**
  ```kotlin
  // 在configureFlutterEngine或onCreate中
  val overlayChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.voice_assistant/overlay")
  overlayChannel.setMethodCallHandler { call, result ->
      when (call.method) {
          "updateState" -> {
              val state = call.argument<String>("state")
              XiaojiOverlayWindow.instance?.setState(
                  XiaojiOverlayWindow.State.valueOf(state!!)
              )
              result.success(null)
          }
          "showResult" -> {
              val text = call.argument<String>("text")
              XiaojiOverlayWindow.instance?.showResult(text!!)  // 需实现showResult
              result.success(null)
          }
          "destroy" -> {
              XiaojiOverlayWindow.instance?.destroy()
              result.success(null)
          }
          else -> result.notImplemented()
      }
  }
  ```

- [ ] **Step 3: 确保FlutterEngine已初始化**
  - overlayChannel需在 `FlutterEngine` 创建后设置
  - 如果使用 `Application` 中创建的Engine，需获取正确实例

- [ ] **Step 4: 编译验证**
  ```bash
  cd mobile_app/android
  ./gradlew assembleDebug  # 应无编译错误
  ```

- [ ] **Step 5: 提交**
  ```bash
  git add mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/MainActivity.kt
  git commit -m "feat: add overlay MethodChannel for Flutter callbacks (phase3-1)"
  ```

---

#### Task 9: 实现XiaojiOverlayWindow.showResult方法

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/XiaojiOverlayWindow.kt`

- [ ] **Step 1: 在BallView中增加结果文本显示**
  - 新增 `String resultText = ""`
  - 新增 `TextPaint` 用于绘制文字
  - 在 `onDraw` 中绘制：球体下方显示 `resultText`（单行/两行，超出省略）

- [ ] **Step 2: 添加方法**
  ```kotlin
  fun showResult(text: String) {
      handler.post {
          resultText = text
          // 触发重绘
          overlayView?.invalidate()
          // 可选：延迟自动关闭（或等TTS完成）
      }
  }
  ```

- [ ] **Step 3: 调整布局高度**
  - 当前固定高度 `lp.height = WRAP_CONTENT`，BallView需要足够空间显示文字
  - BallView `onMeasure` 计算：球体直径 + 文字高度 + padding

- [ ] **Step 4: 测试显示效果**
  - 运行测试，通过adb调用 `showResult("测试结果")` 验证

- [ ] **Step 5: 提交**
  ```bash
  git add XiaojiOverlayWindow.kt
  git commit -m "feat: add result text display in overlay (phase3-2)"
  ```

---

#### Task 10: AppProvider集成MethodChannel并发送回调

**Files:**
- Modify: `mobile_app/lib/providers/app_provider.dart`

- [ ] **Step 1: 添加overlay channel常量**
  ```dart
  static const overlayChannel = MethodChannel('com.example.voice_assistant/overlay');
  ```

- [ ] **Step 2: 在LLM处理完成后调用回调**
  - 定位 `_processQueue()` 中LLM返回后的代码
  - 在命令执行完成、结果更新后：
    ```dart
    // 更新UI状态（原逻辑）
    refreshData();
    
    // 新增：通知原生悬浮窗
    try {
      await overlayChannel.invokeMethod('updateState', {'state': 'speaking'});
      await overlayChannel.invokeMethod('showResult', {'text': resultText});
    } catch (e) {
      debugPrint('Overlay callback failed: $e');
    }
    ```

- [ ] **Step 3: 处理TTS完成后的destroy**
  - 目前TTS在VadRecorderService中播放，播放完成后需调用 `destroy`
  - 方案：VadRecorderService TTS onCompletion发送广播 → AppProvider监听 → 调用 `overlayChannel.invokeMethod('destroy')`
  - 或：让原生悬浮窗在TTS完成后自动destroy（当前逻辑）

- [ ] **Step 4: 异常处理**
  - 如果原生悬浮窗未显示（权限问题），MethodChannel可能无响应，需try-catch

- [ ] **Step 5: 测试**
  ```bash
  flutter run
  # 说唤醒词，观察原生悬浮窗是否按流程执行
  ```

- [ ] **Step 6: 提交**
  ```bash
  git add lib/providers/app_provider.dart
  git commit -m "feat: integrate overlay callbacks after LLM processing (phase3-3)"
  ```

---

#### Task 11: 调整VadRecorderService与原生悬浮窗状态同步

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/VadRecorderService.kt`

- [ ] **Step 1: 确认现有状态调用**
  - `XiaojiOverlayWindow.instance?.setState(State.recording)` 已调用
  - `setState(State.processing)` 在 `processSpeechBuffer()` 发送WAV后调用（需确认）
  - `setState(State.speaking)` 在TTS开始时调用（Line 337）
  - `destroy()` 在TTS完成或ACTION_DESTROY时调用

- [ ] **Step 2: 补充processing状态**
  - 确保VAD结束后立即 `setState(State.processing)`，在发送WAV广播**之前或同时**
  - 保持processing直到收到Flutter回调（覆盖）或TTS开始

- [ ] **Step 3: 保持清理逻辑**
  - `onDestroy` 中的清理工作不变

- [ ] **Step 4: 测试状态流转**
  - recording（红）→ processing（橙）→ speaking（紫）→ destroy

- [ ] **Step 5: 提交**
  ```bash
  git add mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/VadRecorderService.kt
  git commit -m "fix: ensure state transition to processing after VAD end (phase3-4)"
  ```

---

### 阶段四：验证与优化

#### Task 12: 全流程测试

- [ ] **Step 1: 编译安装测试包**
  ```bash
  cd mobile_app
  flutter build apk --debug
  adb install -r build/app/outputs/flutter-apk/app-debug.apk
  ```

- [ ] **Step 2: 测试唤醒词流程**
  - 授予悬浮窗权限（首次）
  - 确保WakeWordService在运行
  - 说"小记"
  - 观察：
    - 球形悬浮窗出现（粉色/绿色）？
    - 立即录音（红色脉冲）
    - 静音1.5秒后自动结束
    - 保持橙色processing
    - LLM处理后变为紫色speaking并显示结果
    - TTS播报后自动关闭

- [ ] **Step 3: 测试拖拽和关闭**
  - 拖拽球体移动位置
  - 点击X关闭

- [ ] **Step 4: 后台和锁屏测试**
  - 应用退到后台，说唤醒词，悬浮窗应显示
  - 锁屏状态下，唤醒词测试（可能需要先解锁）

- [ ] **Step 5: 错误处理测试**
  - LLM失败时，悬浮窗应显示error状态（红色闪烁）
  - 权限拒绝时，应有降级（打开App页面）

- [ ] **Step 6: 收集日志**
  ```bash
  adb logcat | grep -E "(XiaojiOverlay|WakeWord|VadRecorder|GlobalWake)"
  ```

- [ ] **Step 7: 修复发现的问题**
  - 根据测试结果逐一修复

- [ ] **Step 8: 提交测试通过**
  ```bash
  git add .
  git commit -m "test: verify full overlay workflow (phase4-1)"
  ```

---

#### Task 13: 清理残留和优化

- [ ] **Step 1: 搜索删除代码的残留引用**
  ```bash
  grep -r "GlobalWakeProvider" mobile_app/lib --include="*.dart"
  grep -r "floating_window" mobile_app/lib --include="*.dart"
  grep -r "xiaoji_interaction_screen" mobile_app/lib --include="*.dart"
  ```
  - 确保无残留

- [ ] **Step 2: 优化Canvas绘制性能**
  - 避免onDraw中创建对象（ Paint, Shader应复用）
  - 动画使用硬件加速
  - 减少invalidate调用频率

- [ ] **Step 3: 优化动画流畅度**
  - 使用ValueAnimator而非每帧计算复杂效果
  - 锁屏时降低帧率（可选）

- [ ] **Step 4: 提交优化**
  ```bash
  git add .
  git commit -m "perf: optimize overlay rendering and remove dead code (phase4-2)"
  ```

---

### 阶段五：文档与交付

#### Task 14: 更新README和注释

- [ ] **Step 1: 更新项目README说明悬浮窗方案**
- [ ] **Step 2: 在代码关键处添加注释**
  - XiaojiOverlayWindow状态说明
  - Flutter→原生通信协议
- [ ] **Step 3: 提交文档更新**
  ```bash
  git add README.md mobile_app/README.md
  git commit -m "docs: update overlay documentation (phase5-1)"
  ```

---

## 验收清单

- [ ] 所有删除文件已移除且无编译错误
- [ ] 原生悬浮窗显示为球形，中央有🤖
- [ ] 6种状态颜色正确，动画流畅
- [ ] 拖拽功能正常
- [ ] 唤醒词触发流程完整：
  - 出现 → 录音（1.5s静音结束） → 等待LLM（橙色） → 显示结果（紫色） → TTS → 关闭
- [ ] MethodChannel回调工作正常
- [ ] 后台和锁屏（权限允许时）正常工作
- [ ] 无冗余代码残留

---

**计划完成，等待execution handoff。**