# 全局语音助手唤醒功能实现计划

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 实现一个能随时随地唤醒的全局语音助手UI界面，支持APP内、后台和锁屏状态下的唤醒

**Architecture:** 使用sherpa-onnx-1.12.29.aar + 前台服务 + 悬浮窗/锁屏界面

**Tech Stack:** Flutter + Android原生服务 + sherpa-onnx + 现有LLM/STT/TTS模块

---

## 任务分解

### 任务1：创建基础目录结构和文件

**文件：**
- Create: `mobile_app/lib/services/global_wake/`
- Create: `mobile_app/lib/services/global_wake/global_wake_foreground_service.dart`
- Create: `mobile_app/lib/services/global_wake/global_wake_provider.dart`
- Create: `mobile_app/lib/services/global_wake/floating_window_manager.dart`
- Create: `mobile_app/lib/services/global_wake/lock_screen_manager.dart`
- Create: `mobile_app/lib/widgets/global_wake/`
- Create: `mobile_app/lib/widgets/global_wake/floating_window.dart`
- Create: `mobile_app/lib/widgets/global_wake/lock_screen_ui.dart`
- Create: `mobile_app/lib/widgets/global_wake/voice_interaction_ui.dart`
- Create: `mobile_app/lib/screens/global_wake_settings.dart`

**Step 1: 创建目录结构**

```bash
mkdir -p mobile_app/lib/services/global_wake
mkdir -p mobile_app/lib/widgets/global_wake
```

**Step 2: 创建空的Dart文件**

```bash
touch mobile_app/lib/services/global_wake/global_wake_foreground_service.dart
touch mobile_app/lib/services/global_wake/global_wake_provider.dart
touch mobile_app/lib/services/global_wake/floating_window_manager.dart
touch mobile_app/lib/services/global_wake/lock_screen_manager.dart
touch mobile_app/lib/widgets/global_wake/floating_window.dart
touch mobile_app/lib/widgets/global_wake/lock_screen_ui.dart
touch mobile_app/lib/widgets/global_wake/voice_interaction_ui.dart
touch mobile_app/lib/screens/global_wake_settings.dart
```

**Step 3: 提交初始结构**

```bash
git add mobile_app/lib/services/global_wake/ mobile_app/lib/widgets/global_wake/ mobile_app/lib/screens/global_wake_settings.dart
git commit -m "feat: add global wake directory structure and empty files"
```

---

### 任务2：实现GlobalWakeProvider状态管理

**文件：**
- Create: `mobile_app/lib/services/global_wake/global_wake_provider.dart`
- Modify: `mobile_app/lib/main.dart` (注册Provider)

**Step 1: 编写GlobalWakeProvider类**

```dart
// mobile_app/lib/services/global_wake/global_wake_provider.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class GlobalWakeProvider extends ChangeNotifier {
  // 服务状态
  bool _isServiceRunning = false;
  bool _isListening = false;
  
  // 语音交互状态
  bool _isRecording = false;
  bool _isProcessing = false;
  String _recognizedText = '';
  String _resultText = '';
  
  // 界面状态
  bool _showFloatingWindow = false;
  bool _showLockScreenUI = false;
  bool _showVoiceInteractionUI = false;
  
  // 自定义唤醒词
  List<String> _customWakeWords = ['小记'];
  double _sensitivity = 0.25;
  
  // Getters
  bool get isServiceRunning => _isServiceRunning;
  bool get isListening => _isListening;
  bool get isRecording => _isRecording;
  bool get isProcessing => _isProcessing;
  String get recognizedText => _recognizedText;
  String get resultText => _resultText;
  bool get showFloatingWindow => _showFloatingWindow;
  bool get showLockScreenUI => _showLockScreenUI;
  bool get showVoiceInteractionUI => _showVoiceInteractionUI;
  List<String> get customWakeWords => _customWakeWords;
  double get sensitivity => _sensitivity;
  
  // 启动服务
  Future<void> startService() async {
    _isServiceRunning = true;
    _isListening = true;
    notifyListeners();
  }
  
  // 停止服务
  Future<void> stopService() async {
    _isServiceRunning = false;
    _isListening = false;
    notifyListeners();
  }
  
  // 唤醒词检测回调
  void onWakeWordDetected(String wakeWord) {
    _showFloatingWindow = true;
    _showVoiceInteractionUI = true;
    notifyListeners();
  }
  
  // 开始录音
  Future<void> startRecording() async {
    _isRecording = true;
    _recognizedText = '';
    _resultText = '';
    notifyListeners();
  }
  
  // 停止录音
  Future<void> stopRecording() async {
    _isRecording = false;
    notifyListeners();
  }
  
  // 更新识别文本
  void updateRecognizedText(String text) {
    _recognizedText = text;
    notifyListeners();
  }
  
  // 更新结果文本
  void updateResultText(String text, bool isSuccess) {
    _resultText = isSuccess ? '✅ $text' : '❌ $text';
    _isProcessing = false;
    notifyListeners();
  }
  
  // 开始处理
  void startProcessing() {
    _isProcessing = true;
    notifyListeners();
  }
  
  // 添加自定义唤醒词
  void addCustomWakeWord(String wakeWord) {
    if (!_customWakeWords.contains(wakeWord)) {
      _customWakeWords.add(wakeWord);
      notifyListeners();
    }
  }
  
  // 删除自定义唤醒词
  void removeCustomWakeWord(String wakeWord) {
    _customWakeWords.remove(wakeWord);
    notifyListeners();
  }
  
  // 设置灵敏度
  void setSensitivity(double value) {
    _sensitivity = value;
    notifyListeners();
  }
  
  // 隐藏悬浮窗
  void hideFloatingWindow() {
    _showFloatingWindow = false;
    _showVoiceInteractionUI = false;
    notifyListeners();
  }
  
  // 显示悬浮窗
  void showFloatingWindowUI() {
    _showFloatingWindow = true;
    _showVoiceInteractionUI = true;
    notifyListeners();
  }
}
```

**Step 2: 在main.dart中注册Provider**

```dart
// 修改 mobile_app/lib/main.dart
// 在 MultiProvider 中添加 GlobalWakeProvider

import 'package:provider/provider.dart';
import 'package:voice_assistant/services/global_wake/global_wake_provider.dart';

// 在 MultiProvider 的 providers 列表中添加：
ChangeNotifierProvider(
  create: (context) => GlobalWakeProvider(),
),
```

**Step 3: 运行测试确保无错误**

```bash
cd mobile_app && flutter analyze
```

**Step 4: 提交代码**

```bash
git add mobile_app/lib/services/global_wake/global_wake_provider.dart mobile_app/lib/main.dart
git commit -m "feat: implement GlobalWakeProvider state management"
```

---

### 任务3：实现GlobalWakeForegroundService

**文件：**
- Create: `mobile_app/lib/services/global_wake/global_wake_foreground_service.dart`
- Modify: `mobile_app/android/app/src/main/AndroidManifest.xml` (添加服务声明和权限)

**Step 1: 编写GlobalWakeForegroundService类**

```dart
// mobile_app/lib/services/global_wake/global_wake_foreground_service.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class GlobalWakeForegroundService {
  static final GlobalWakeForegroundService _instance = 
      GlobalWakeForegroundService._internal();
  factory GlobalWakeForegroundService() => _instance;
  GlobalWakeForegroundService._internal();
  
  static const MethodChannel _channel = 
      MethodChannel('com.example.voice_assistant/global_wake');
  
  bool _isInitialized = false;
  bool _isRunning = false;
  
  final _wakeWordController = StreamController<String>.broadcast();
  Stream<String> get onWakeWord => _wakeWordController.stream;
  
  // 初始化服务
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // 初始化原生服务
      await _channel.invokeMethod('initialize');
      _isInitialized = true;
      debugPrint('[GlobalWakeForegroundService] 初始化成功');
    } catch (e) {
      debugPrint('[GlobalWakeForegroundService] 初始化失败: $e');
    }
  }
  
  // 启动服务
  Future<void> startService() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    try {
      await _channel.invokeMethod('startService');
      _isRunning = true;
      debugPrint('[GlobalWakeForegroundService] 服务已启动');
    } catch (e) {
      debugPrint('[GlobalWakeForegroundService] 启动服务失败: $e');
    }
  }
  
  // 停止服务
  Future<void> stopService() async {
    try {
      await _channel.invokeMethod('stopService');
      _isRunning = false;
      debugPrint('[GlobalWakeForegroundService] 服务已停止');
    } catch (e) {
      debugPrint('[GlobalWakeForegroundService] 停止服务失败: $e');
    }
  }
  
  // 开始监听唤醒词
  Future<void> startListening() async {
    try {
      await _channel.invokeMethod('startListening');
      debugPrint('[GlobalWakeForegroundService] 开始监听唤醒词');
    } catch (e) {
      debugPrint('[GlobalWakeForegroundService] 开始监听失败: $e');
    }
  }
  
  // 停止监听唤醒词
  Future<void> stopListening() async {
    try {
      await _channel.invokeMethod('stopListening');
      debugPrint('[GlobalWakeForegroundService] 停止监听唤醒词');
    } catch (e) {
      debugPrint('[GlobalWakeForegroundService] 停止监听失败: $e');
    }
  }
  
  // 添加自定义唤醒词
  Future<void> addCustomWakeWord(String wakeWord) async {
    try {
      await _channel.invokeMethod('addCustomWakeWord', {'wakeWord': wakeWord});
      debugPrint('[GlobalWakeForegroundService] 添加自定义唤醒词: $wakeWord');
    } catch (e) {
      debugPrint('[GlobalWakeForegroundService] 添加自定义唤醒词失败: $e');
    }
  }
  
  // 设置灵敏度
  Future<void> setSensitivity(double sensitivity) async {
    try {
      await _channel.invokeMethod('setSensitivity', {'sensitivity': sensitivity});
      debugPrint('[GlobalWakeForegroundService] 设置灵敏度: $sensitivity');
    } catch (e) {
      debugPrint('[GlobalWakeForegroundService] 设置灵敏度失败: $e');
    }
  }
  
  // 释放资源
  Future<void> dispose() async {
    await stopService();
    await _wakeWordController.close();
    _isInitialized = false;
    debugPrint('[GlobalWakeForegroundService] 资源已释放');
  }
}
```

**Step 2: 修改AndroidManifest.xml**

```xml
<!-- mobile_app/android/app/src/main/AndroidManifest.xml -->
<!-- 在 <manifest> 标签内添加权限 -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MICROPHONE" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
<uses-permission android:name="android.permission.DISABLE_KEYGUARD" />
<uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />

<!-- 在 <application> 标签内添加服务声明 -->
<service
    android:name=".GlobalWakeForegroundService"
    android:enabled="true"
    android:exported="false"
    android:foregroundServiceType="microphone" />
```

**Step 3: 运行测试确保无错误**

```bash
cd mobile_app && flutter analyze
```

**Step 4: 提交代码**

```bash
git add mobile_app/lib/services/global_wake/global_wake_foreground_service.dart mobile_app/android/app/src/main/AndroidManifest.xml
git commit -m "feat: implement GlobalWakeForegroundService and update AndroidManifest"
```

---

### 任务4：实现悬浮窗组件

**文件：**
- Create: `mobile_app/lib/widgets/global_wake/floating_window.dart`
- Create: `mobile_app/lib/services/global_wake/floating_window_manager.dart`

**Step 1: 编写FloatingWindow组件**

```dart
// mobile_app/lib/widgets/global_wake/floating_window.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/services/global_wake/global_wake_provider.dart';

class FloatingWindow extends StatefulWidget {
  const FloatingWindow({super.key});

  @override
  State<FloatingWindow> createState() => _FloatingWindowState();
}

class _FloatingWindowState extends State<FloatingWindow> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  Offset _position = const Offset(100, 100);
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    setState(() {
      _isDragging = true;
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _position += details.delta;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    setState(() {
      _isDragging = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GlobalWakeProvider>(
      builder: (context, provider, child) {
        if (!provider.showFloatingWindow) {
          return const SizedBox.shrink();
        }

        return Positioned(
          left: _position.dx,
          top: _position.dy,
          child: GestureDetector(
            onPanStart: _onDragStart,
            onPanUpdate: _onDragUpdate,
            onPanEnd: _onDragEnd,
            child: Container(
              width: 300,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 标题栏
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '语音助手',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          provider.hideFloatingWindow();
                        },
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  
                  // 状态显示
                  Text(
                    provider.isRecording ? '正在听...' : 
                    provider.isProcessing ? '处理中...' : '就绪',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  
                  // 音波动画
                  if (provider.isRecording)
                    AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '🎤 ${provider.recognizedText}',
                              style: const TextStyle(fontSize: 12),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        );
                      },
                    ),
                  
                  // 结果显示
                  if (provider.resultText.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        provider.resultText,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 8),
                  
                  // 操作按钮
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          provider.hideFloatingWindow();
                        },
                        child: const Text('关闭'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          if (provider.isRecording) {
                            provider.stopRecording();
                          } else {
                            provider.startRecording();
                          }
                        },
                        child: Text(provider.isRecording ? '停止' : '录音'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
```

**Step 2: 编写FloatingWindowManager**

```dart
// mobile_app/lib/services/global_wake/floating_window_manager.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/services/global_wake/global_wake_provider.dart';
import 'package:voice_assistant/widgets/global_wake/floating_window.dart';

class FloatingWindowManager {
  static final FloatingWindowManager _instance = FloatingWindowManager._internal();
  factory FloatingWindowManager() => _instance;
  FloatingWindowManager._internal();
  
  OverlayEntry? _overlayEntry;
  
  // 显示悬浮窗
  void show(BuildContext context) {
    if (_overlayEntry != null) return;
    
    _overlayEntry = OverlayEntry(
      builder: (context) => const FloatingWindow(),
    );
    
    Overlay.of(context).insert(_overlayEntry!);
  }
  
  // 隐藏悬浮窗
  void hide() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }
  
  // 更新悬浮窗
  void update() {
    _overlayEntry?.markNeedsBuild();
  }
}
```

**Step 3: 运行测试确保无错误**

```bash
cd mobile_app && flutter analyze
```

**Step 4: 提交代码**

```bash
git add mobile_app/lib/widgets/global_wake/floating_window.dart mobile_app/lib/services/global_wake/floating_window_manager.dart
git commit -m "feat: implement floating window component and manager"
```

---

### 任务5：实现锁屏界面组件

**文件：**
- Create: `mobile_app/lib/widgets/global_wake/lock_screen_ui.dart`
- Create: `mobile_app/lib/services/global_wake/lock_screen_manager.dart`

**Step 1: 编写LockScreenUI组件**

```dart
// mobile_app/lib/widgets/global_wake/lock_screen_ui.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/services/global_wake/global_wake_provider.dart';

class LockScreenUI extends StatefulWidget {
  const LockScreenUI({super.key});

  @override
  State<LockScreenUI> createState() => _LockScreenUIState();
}

class _LockScreenUIState extends State<LockScreenUI> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    
    // 保持屏幕常亮
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _animationController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GlobalWakeProvider>(
      builder: (context, provider, child) {
        if (!provider.showLockScreenUI) {
          return const SizedBox.shrink();
        }

        return Material(
          color: Colors.black.withOpacity(0.9),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 标题
                  const Text(
                    '语音助手',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // 音波动画
                  AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red.withOpacity(
                            0.3 * (1 - _animationController.value),
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.mic,
                            size: 80,
                            color: Colors.white,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                  
                  // 状态显示
                  Text(
                    provider.isRecording ? '正在听...' : 
                    provider.isProcessing ? '处理中...' : '就绪',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // 识别文本
                  if (provider.recognizedText.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        provider.recognizedText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const SizedBox(height: 16),
                  
                  // 结果显示
                  if (provider.resultText.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        provider.resultText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const SizedBox(height: 32),
                  
                  // 操作按钮
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          provider.hideFloatingWindow();
                          SystemNavigator.pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey,
                        ),
                        child: const Text('关闭'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          if (provider.isRecording) {
                            provider.stopRecording();
                          } else {
                            provider.startRecording();
                          }
                        },
                        child: Text(provider.isRecording ? '停止' : '录音'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
```

**Step 2: 编写LockScreenManager**

```dart
// mobile_app/lib/services/global_wake/lock_screen_manager.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/services/global_wake/global_wake_provider.dart';
import 'package:voice_assistant/widgets/global_wake/lock_screen_ui.dart';

class LockScreenManager {
  static final LockScreenManager _instance = LockScreenManager._internal();
  factory LockScreenManager() => _instance;
  LockScreenManager._internal();
  
  static const MethodChannel _channel = 
      MethodChannel('com.example.voice_assistant/lock_screen');
  
  OverlayEntry? _overlayEntry;
  bool _isShowing = false;
  
  // 显示锁屏界面
  Future<void> show(BuildContext context) async {
    if (_isShowing) return;
    
    try {
      // 唤醒屏幕
      await _channel.invokeMethod('wakeUpScreen');
      
      // 解锁屏幕
      await _channel.invokeMethod('unlockScreen');
      
      // 显示覆盖层
      _overlayEntry = OverlayEntry(
        builder: (context) => const LockScreenUI(),
      );
      
      Overlay.of(context).insert(_overlayEntry!);
      _isShowing = true;
    } catch (e) {
      debugPrint('[LockScreenManager] 显示锁屏界面失败: $e');
    }
  }
  
  // 隐藏锁屏界面
  Future<void> hide() async {
    if (!_isShowing) return;
    
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isShowing = false;
  }
  
  // 检查是否在锁屏状态
  Future<bool> isLockScreen() async {
    try {
      final result = await _channel.invokeMethod('isLockScreen');
      return result ?? false;
    } catch (e) {
      debugPrint('[LockScreenManager] 检查锁屏状态失败: $e');
      return false;
    }
  }
}
```

**Step 3: 运行测试确保无错误**

```bash
cd mobile_app && flutter analyze
```

**Step 4: 提交代码**

```bash
git add mobile_app/lib/widgets/global_wake/lock_screen_ui.dart mobile_app/lib/services/global_wake/lock_screen_manager.dart
git commit -m "feat: implement lock screen UI component and manager"
```

---

### 任务6：实现语音交互界面组件

**文件：**
- Create: `mobile_app/lib/widgets/global_wake/voice_interaction_ui.dart`

**Step 1: 编写VoiceInteractionUI组件**

```dart
// mobile_app/lib/widgets/global_wake/voice_interaction_ui.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/services/global_wake/global_wake_provider.dart';

class VoiceInteractionUI extends StatefulWidget {
  const VoiceInteractionUI({super.key});

  @override
  State<VoiceInteractionUI> createState() => _VoiceInteractionUIState();
}

class _VoiceInteractionUIState extends State<VoiceInteractionUI> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GlobalWakeProvider>(
      builder: (context, provider, child) {
        if (!provider.showVoiceInteractionUI) {
          return const SizedBox.shrink();
        }

        return Container(
          width: 320,
          padding: const EdgeInsets.all(24),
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
              // 标题
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '语音输入',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      provider.hideFloatingWindow();
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // 音波动画
              SizedBox(
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 外圈脉冲
                    AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Container(
                          width: 100 + (_animationController.value * 20),
                          height: 100 + (_animationController.value * 20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.red.withOpacity(
                              0.3 * (1 - _animationController.value),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    // 中间圆形
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.red.shade400,
                            Colors.red.shade600,
                          ],
                        ),
                      ),
                      child: const Icon(
                        Icons.mic,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // 状态显示
              Text(
                provider.isRecording ? '正在听...' : 
                provider.isProcessing ? '处理中...' : '就绪',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 12),
              
              // 识别文本
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: provider.recognizedText.isNotEmpty
                      ? Colors.grey.shade100
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  provider.recognizedText.isNotEmpty
                      ? provider.recognizedText
                      : '请说话...',
                  style: const TextStyle(fontSize: 14),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),
              
              // 结果显示
              if (provider.resultText.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    provider.resultText,
                    style: const TextStyle(fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 16),
              
              // 操作按钮
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      provider.hideFloatingWindow();
                    },
                    child: const Text('取消'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (provider.isRecording) {
                        provider.stopRecording();
                      } else {
                        provider.startRecording();
                      }
                    },
                    child: Text(provider.isRecording ? '停止' : '录音'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
```

**Step 2: 运行测试确保无错误**

```bash
cd mobile_app && flutter analyze
```

**Step 3: 提交代码**

```bash
git add mobile_app/lib/widgets/global_wake/voice_interaction_ui.dart
git commit -m "feat: implement voice interaction UI component"
```

---

### 任务7：实现唤醒词配置界面

**文件：**
- Create: `mobile_app/lib/screens/global_wake_settings.dart`

**Step 1: 编写GlobalWakeSettings界面**

```dart
// mobile_app/lib/screens/global_wake_settings.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/services/global_wake/global_wake_provider.dart';

class GlobalWakeSettings extends StatefulWidget {
  const GlobalWakeSettings({super.key});

  @override
  State<GlobalWakeSettings> createState() => _GlobalWakeSettingsState();
}

class _GlobalWakeSettingsState extends State<GlobalWakeSettings> {
  final TextEditingController _wakeWordController = TextEditingController();

  @override
  void dispose() {
    _wakeWordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('唤醒词设置'),
      ),
      body: Consumer<GlobalWakeProvider>(
        builder: (context, provider, child) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 服务开关
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '全局唤醒服务',
                          style: TextStyle(fontSize: 16),
                        ),
                        Switch(
                          value: provider.isServiceRunning,
                          onChanged: (value) {
                            if (value) {
                              provider.startService();
                            } else {
                              provider.stopService();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // 当前唤醒词
                const Text(
                  '当前唤醒词',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: provider.customWakeWords.map((wakeWord) {
                    return Chip(
                      label: Text(wakeWord),
                      onDeleted: () {
                        provider.removeCustomWakeWord(wakeWord);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                
                // 添加新唤醒词
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _wakeWordController,
                        decoration: const InputDecoration(
                          hintText: '输入新唤醒词',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final wakeWord = _wakeWordController.text.trim();
                        if (wakeWord.isNotEmpty) {
                          provider.addCustomWakeWord(wakeWord);
                          _wakeWordController.clear();
                        }
                      },
                      child: const Text('添加'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // 灵敏度设置
                const Text(
                  '灵敏度设置',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    const Text('低'),
                    Expanded(
                      child: Slider(
                        value: provider.sensitivity,
                        min: 0.1,
                        max: 0.5,
                        divisions: 4,
                        label: provider.sensitivity.toStringAsFixed(2),
                        onChanged: (value) {
                          provider.setSensitivity(value);
                        },
                      ),
                    ),
                    const Text('高'),
                  ],
                ),
                const SizedBox(height: 16),
                
                // 测试唤醒词
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '测试唤醒词',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '说"小记"试试...',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {
                            // TODO: 实现测试功能
                          },
                          child: const Text('开始测试'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
```

**Step 2: 运行测试确保无错误**

```bash
cd mobile_app && flutter analyze
```

**Step 3: 提交代码**

```bash
git add mobile_app/lib/screens/global_wake_settings.dart
git commit -m "feat: implement wake word settings screen"
```

---

### 任务8：集成所有组件

**文件：**
- Modify: `mobile_app/lib/main.dart` (集成全局唤醒组件)
- Modify: `mobile_app/lib/screens/home_screen.dart` (添加设置入口)

**Step 1: 在main.dart中集成**

```dart
// 修改 mobile_app/lib/main.dart
// 在 MyApp 的 build 方法中添加初始化代码

@override
Widget build(BuildContext context) {
  return MaterialApp(
    // ... 其他配置 ...
    home: Builder(
      builder: (context) {
        // 初始化全局唤醒服务
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final globalWakeProvider = Provider.of<GlobalWakeProvider>(context, listen: false);
          globalWakeProvider.startService();
        });
        return const HomeScreen();
      },
    ),
  );
}
```

**Step 2: 在HomeScreen中添加设置入口**

```dart
// 修改 mobile_app/lib/screens/home_screen.dart
// 在 AppBar 的 actions 中添加设置按钮

actions: [
  IconButton(
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const GlobalWakeSettings(),
        ),
      );
    },
    icon: const Icon(Icons.settings),
  ),
  // ... 其他按钮 ...
],
```

**Step 3: 运行测试确保无错误**

```bash
cd mobile_app && flutter analyze
```

**Step 4: 提交代码**

```bash
git add mobile_app/lib/main.dart mobile_app/lib/screens/home_screen.dart
git commit -m "feat: integrate all global wake components"
```

---

### 任务9：测试和优化

**文件：**
- Test: 测试所有功能

**Step 1: 运行完整测试**

```bash
cd mobile_app && flutter test
```

**Step 2: 构建APK测试**

```bash
cd mobile_app && flutter build apk --debug
```

**Step 3: 在设备上测试**

```bash
cd mobile_app && flutter run
```

**Step 4: 提交最终代码**

```bash
git add .
git commit -m "feat: complete global wake voice assistant implementation"
```

---

## 执行说明

1. **按顺序执行任务**：从任务1开始，按顺序完成每个任务
2. **每个任务都要测试**：在提交前运行 `flutter analyze` 确保无错误
3. **频繁提交**：每个任务完成后都要提交代码
4. **测试功能**：在设备上测试所有功能是否正常工作

## 注意事项

1. **权限问题**：确保在AndroidManifest.xml中添加所有必要权限
2. **原生代码**：部分功能需要原生Android代码实现
3. **电池优化**：智能电池优化策略需要额外实现
4. **锁屏界面**：锁屏界面显示需要系统权限支持