# flutter_overlay_window 方案实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 使用 flutter_overlay_window 插件在后台/锁屏状态下显示 Flutter 悬浮窗

**Architecture:** 使用 flutter_overlay_window 插件，通过 Foreground Service 在其他应用上层显示 Flutter UI

**Tech Stack:** flutter_overlay_window ^0.5.0 + Flutter + Android

---

## 文件结构

```
mobile_app/
├── android/app/src/main/
│   └── AndroidManifest.xml                # [修改] 添加权限和OverlayService
├── lib/
│   ├── main.dart                          # [修改] 添加悬浮窗入口点
│   └── overlay/
│       └── overlay_entry.dart            # [新建] 悬浮窗独立入口
└── pubspec.yaml                           # [修改] 添加 flutter_overlay_window 依赖
```

---

## 任务列表

### 任务 1: 添加依赖和配置

**Files:**
- Modify: `mobile_app/pubspec.yaml`
- Modify: `mobile_app/android/app/src/main/AndroidManifest.xml`

---

- [ ] **Step 1: 添加 flutter_overlay_window 依赖到 pubspec.yaml**

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_overlay_window: ^0.5.0  # 添加这一行
```

---

- [ ] **Step 2: 修改 AndroidManifest.xml 添加权限和 OverlayService**

在 `<application>` 标签内添加：

```xml
<!-- 权限 -->
<uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MICROPHONE"/>

<!-- OverlayService -->
<service 
    android:name="flutter.overlay.window.flutter_overlay_window.OverlayService" 
    android:exported="false"
    android:foregroundServiceType="specialUse">
    <property 
        android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
        android:value="voice assistant overlay for wake word detection"/>
</service>
```

---

- [ ] **Step 3: 运行 flutter pub get**

```bash
cd mobile_app
flutter pub get
```

---

- [ ] **Step 4: 提交代码**

```bash
git add pubspec.yaml
git add android/app/src/main/AndroidManifest.xml
git commit -m "feat: add flutter_overlay_window dependency and Android configuration"
```

---

### 任务 2: 创建悬浮窗入口点

**Files:**
- Create: `mobile_app/lib/overlay/overlay_entry.dart`

---

- [ ] **Step 1: 创建 overlay_entry.dart**

```dart
// mobile_app/lib/overlay/overlay_entry.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

@pragma('vm:entry-point')
void overlayMain() {
  runApp(const OverlayApp());
}

class OverlayApp extends StatelessWidget {
  const OverlayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voice Assistant Overlay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const OverlayHomePage(),
    );
  }
}

class OverlayHomePage extends StatefulWidget {
  const OverlayHomePage({super.key});

  @override
  State<OverlayHomePage> createState() => _OverlayHomePageState();
}

class _OverlayHomePageState extends State<OverlayHomePage> {
  String _status = '等待唤醒...';
  String _recognizedText = '';
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _initOverlayListener();
  }

  void _initOverlayListener() {
    FlutterOverlayWindow.overlayListener.listen((event) {
      debugPrint('Overlay received event: $event');
      // 处理来自主应用的消息
      if (event == 'wake_word_detected') {
        setState(() {
          _status = '正在听...';
          _isListening = true;
        });
      } else if (event == 'recording_started') {
        setState(() {
          _status = '录音中...';
        });
      } else if (event == 'recording_stopped') {
        setState(() {
          _status = '处理中...';
          _isListening = false;
        });
      } else if (event.startsWith('text:')) {
        setState(() {
          _recognizedText = event.substring(5);
        });
      }
    });
  }

  Future<void> _closeOverlay() async {
    await FlutterOverlayWindow.closeOverlay();
  }

  Future<void> _shareStatus(String status) async {
    await FlutterOverlayWindow.shareData(status);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 标题栏
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _isListening ? Colors.green : Colors.grey,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '小记语音助手',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _closeOverlay,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            // 状态
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _status,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _isListening ? Colors.green : Colors.grey,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 识别文本
            if (_recognizedText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _recognizedText,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 24),
            // 操作按钮
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: Icons.close,
                    label: '关闭',
                    color: Colors.grey,
                    onTap: _closeOverlay,
                  ),
                  _buildActionButton(
                    icon: Icons.mic,
                    label: '录音',
                    color: _isListening ? Colors.red : Colors.blue,
                    onTap: () {
                      if (_isListening) {
                        _shareStatus('stop_recording');
                      } else {
                        _shareStatus('start_recording');
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.1),
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
```

---

- [ ] **Step 2: 提交代码**

```bash
git add lib/overlay/overlay_entry.dart
git commit -m "feat: add flutter_overlay_window entry point"
```

---

### 任务 3: 修改主应用以集成 flutter_overlay_window

**Files:**
- Modify: `mobile_app/lib/main.dart`
- Modify: `mobile_app/lib/services/global_wake/global_wake_provider.dart`

---

- [ ] **Step 1: 在 main.dart 中添加 overlayMain 入口点引用**

在 main.dart 文件中添加：

```dart
// 在文件顶部添加
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

// 在 main() 函数中确保 flutter_overlay_window 已初始化
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 初始化 flutter_overlay_window
  final hasPermission = await FlutterOverlayWindow.isPermissionGranted();
  if (!hasPermission) {
    // 可以在这里请求权限，或者让用户在设置中手动开启
    debugPrint('Overlay permission not granted');
  }
  
  runApp(const MyApp());
}
```

---

- [ ] **Step 2: 修改 WakeWordService 或 OverlayService 在检测到唤醒词时显示悬浮窗**

在 `WakeWordService.kt` 中，修改 `sendWakeWordBroadcast` 方法：

```kotlin
// 在检测到唤醒词后调用
private fun showFlutterOverlay() {
    try {
        val intent = Intent(this, OverlayService::class.java).apply {
            action = "com.example.voice_assistant.SHOW_FLUTTER_OVERLAY"
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            this.startForegroundService(intent)
        } else {
            this.startService(intent)
        }
    } catch (e: Exception) {
        android.util.Log.e("WakeWordService", "showFlutterOverlay failed: $e")
    }
}
```

---

- [ ] **Step 3: 修改 OverlayService 处理 Flutter 悬浮窗显示**

在 `OverlayService.kt` 中添加 ACTION_SHOW_FLUTTER_OVERLAY 处理：

```kotlin
// 添加常量
const val ACTION_SHOW_FLUTTER_OVERLAY = "com.example.voice_assistant.SHOW_FLUTTER_OVERLAY"

// 在 onStartCommand 中添加
when (action) {
    ACTION_SHOW_FLUTTER_OVERLAY -> {
        showFlutterOverlayWindow()
    }
    // ... 其他 action 处理
}

// 添加新方法
private fun showFlutterOverlayWindow() {
    try {
        // 使用 flutter_overlay_window 显示悬浮窗
        val intent = Intent().apply {
            action = FlutterOverlayWindow.ACTION_SHOW
            putExtra(FlutterOverlayWindow.EXTRA_HEIGHT, 400) // 悬浮窗高度
            putExtra(FlutterOverlayWindow.EXTRA_WIDTH, 300)  // 悬浮窗宽度
            putExtra(FlutterOverlayWindow.EXTRA_TITLE, "小记语音助手")
            putExtra(FlutterOverlayWindow.EXTRA_CONTENT, "唤醒窗口")
        }
        startService(intent)
        
        // 发送广播通知 Flutter 开始录音
        sendBroadcast(Intent("com.example.voice_assistant.START_RECORDING_FROM_OVERLAY"))
    } catch (e: Exception) {
        android.util.Log.e("OverlayService", "showFlutterOverlayWindow failed: $e")
        // 降级到原生视图
        showOverlayView()
    }
}
```

---

- [ ] **Step 4: 在 GlobalWakeProvider 中添加 flutter_overlay_window 调用**

修改 `global_wake_provider.dart` 添加：

```dart
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

class GlobalWakeProvider extends ChangeNotifier {
  // 添加方法显示 Flutter 悬浮窗
  Future<void> showFlutterOverlay() async {
    try {
      final hasPermission = await FlutterOverlayWindow.isPermissionGranted();
      if (!hasPermission) {
        final granted = await FlutterOverlayWindow.requestPermission();
        if (!granted) {
          debugPrint('Overlay permission not granted');
          return;
        }
      }
      
      await FlutterOverlayWindow.showOverlay(
        height: 400,
        width: 300,
        alignment: OverlayAlignment.center,
        enableDrag: true,
      );
      
      // 通知 Flutter 开始录音
      await FlutterOverlayWindow.shareData('wake_word_detected');
    } catch (e) {
      debugPrint('showFlutterOverlay failed: $e');
    }
  }
  
  // 添加关闭悬浮窗方法
  Future<void> closeFlutterOverlay() async {
    try {
      await FlutterOverlayWindow.closeOverlay();
    } catch (e) {
      debugPrint('closeFlutterOverlay failed: $e');
    }
  }
}
```

---

- [ ] **Step 5: 提交代码**

```bash
git add lib/main.dart
git add lib/services/global_wake/global_wake_provider.dart
git commit -m "feat: integrate flutter_overlay_window with GlobalWakeProvider"
```

---

### 任务 4: 编译验证

---

- [ ] **Step 1: 运行 flutter pub get**

```bash
cd mobile_app
flutter pub get
```

---

- [ ] **Step 2: 运行 flutter build apk --debug**

```bash
cd mobile_app
flutter build apk --debug
```

预期结果：编译成功，生成 APK

---

- [ ] **Step 3: 提交验证结果**

```bash
git add -A
git commit -m "chore: verify flutter_overlay_window integration builds successfully"
```

---

## 执行方式选择

**计划完成并保存至 `docs/superpowers/plans/2026-03-22-flutter-overlay-window-implementation.md`**

**两种执行选项：**

**1. Subagent-Driven (推荐)** - 每个任务由新的 subagent 执行，任务间有检查点，快速度迭代

**2. Inline Execution** - 在当前会话中执行任务，使用 executing-plans 技能，带检查点的批量执行

**选择哪种方式？**