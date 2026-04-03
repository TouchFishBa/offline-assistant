# 后台唤醒功能实现计划

> **For Claude:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development

**Goal:** 实现应用在后台/退出状态下通过唤醒词激活的功能，包括唤醒UI交互流程、功耗控制和离线语音识别

**Architecture:** 使用 Flutter 插件方案实现后台唤醒服务，结合 sherpa-onnx 进行离线唤醒词检测，在 Android 上使用 Foreground Service，在 iOS 上使用 Background Audio 模式

**Tech Stack:** 
- sherpa-onnx (离线唤醒词检测)
- flutter_background_service (后台服务)
- battery_plus (电量监控)
- flutter_foreground_task (Android前台任务)

---

## 阶段一：现有代码分析和优化

### Task 1: 分析现有唤醒功能代码

**Files:**
- Modify: `lib/services/wake_word_service.dart`
- Modify: `lib/services/tts_service.dart`
- Modify: `lib/widgets/xiaoji_interaction_screen.dart`

**Step 1: 分析当前唤醒流程**

当前唤醒流程：
1. WakeWordService 使用 sherpa-onnx 的 KeywordSpotter 进行唤醒词检测
2. 检测到唤醒词后触发 _wakeWordController 事件
3. AppProvider 监听到事件后设置 wakeWordTriggered = true
4. XiaojiInteractionScreen 检测到事件后显示唤醒UI

问题分析：
- 当前只能在应用前台运行，无法在后台/退出状态唤醒
- 音频播放后需要自动删除（已有清理机制，需确认）
- 需要添加功耗控制机制

**Step 2: 确认音频清理机制**

检查 TTSService 中的音频文件清理逻辑：
- _cleanupOldAudioFiles() 方法会在初始化时清理旧文件
- _cleanupAllGeneratedFiles() 方法在 dispose 时清理
- 播放完成后文件保留（可以优化为播放后立即删除）

---

## 阶段二：后台服务实现

### Task 2: 添加 Flutter 后台服务插件依赖

**Files:**
- Modify: `pubspec.yaml`
- Modify: `android/app/build.gradle.kts`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Step 1: 添加 pubspec.yaml 依赖**

```yaml
dependencies:
  flutter_background_service: ^5.0.10
  flutter_background_service_android: ^6.2.7
  flutter_foreground_task: ^8.15.0
  battery_plus: ^6.0.3
  workmanager: ^0.5.2
```

**Step 2: 修改 AndroidManifest.xml 添加权限**

```xml
<!-- 后台服务权限 -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MICROPHONE" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />
```

**Step 3: 创建 Android 后台服务实现**

创建文件: `android/app/src/main/kotlin/.../WakeWordBackgroundService.kt`

```kotlin
class WakeWordBackgroundService : Service() {
    override fun onCreate() {
        super.onCreate()
        startForeground(NOTIFICATION_ID, createNotification())
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // 初始化唤醒词检测
        // 开始监听
        return START_STICKY
    }
    
    private fun createNotification(): Notification {
        // 创建前台服务通知
    }
}
```

---

## 阶段三：唤醒UI交互流程优化

### Task 3: 优化唤醒UI显示逻辑

**Files:**
- Modify: `lib/widgets/xiaoji_interaction_screen.dart`
- Modify: `lib/providers/app_provider.dart`

**Step 1: 修改唤醒触发逻辑**

当前问题：需要手动打开 XiaojiInteractionScreen

修改为：
1. 后台服务检测到唤醒词后，通过 MethodChannel 通知 Flutter
2. Flutter 端接收通知后，显示全屏唤醒UI
3. 不启动主应用，只显示唤醒交互界面

**Step 2: 实现唤醒UI状态显示**

在 XiaojiInteractionScreen 中：
- 唤醒状态指示：显示"我在"动画
- 指令输入提示：显示"请说话"
- 操作结果展示：根据处理结果显示不同内容

**Step 3: 实现3秒超时机制**

在 _onListeningStopped 中：
- 启动 3 秒超时定时器
- 超时后显示友好提示
- 自动关闭UI

---

## 阶段四：功耗控制实现

### Task 4: 实现动态功耗调节

**Files:**
- Create: `lib/services/power_management_service.dart`
- Modify: `lib/services/wake_word_service.dart`

**Step 1: 创建功耗管理服务**

```dart
class PowerManagementService {
    // 根据电量调整唤醒检测频率
    // 高电量：持续监听
    // 低电量：降低检测频率
    
    // 实现动态调整机制
}
```

**Step 2: 集成到 WakeWordService**

在 WakeWordService 中：
- 根据电量调整检测阈值
- 实现静音检测优化
- 控制 CPU 使用率

---

## 阶段五：测试和优化

### Task 5: 功能测试

**Step 1: 测试后台唤醒**

- 应用进入后台，测试能否通过唤醒词激活
- 应用完全退出，测试能否通过唤醒词激活

**Step 2: 测试UI交互**

- 唤醒词触发后 UI 是否正确显示
- 指令处理是否在 3 秒内完成
- 结果显示是否正确

**Step 3: 测试功耗**

- 测试不同电量下的功耗表现
- 验证动态调整机制是否生效

---

## 关键文件清单

| 文件 | 操作 | 说明 |
|------|------|------|
| `pubspec.yaml` | Modify | 添加后台服务依赖 |
| `android/app/src/main/AndroidManifest.xml` | Modify | 添加后台服务权限 |
| `lib/services/wake_word_service.dart` | Modify | 优化唤醒词检测 |
| `lib/services/tts_service.dart` | Modify | 音频播放后自动删除 |
| `lib/services/power_management_service.dart` | Create | 功耗管理服务 |
| `lib/widgets/xiaoji_interaction_screen.dart` | Modify | 优化唤醒UI流程 |
| `lib/providers/app_provider.dart` | Modify | 集成后台服务回调 |
| `android/app/src/main/kotlin/.../WakeWordBackgroundService.kt` | Create | Android后台服务 |

---

## 执行顺序

1. 首先优化现有代码（音频清理、UI流程）
2. 添加插件依赖
3. 实现 Android 后台服务
4. 实现 iOS 后台服务（可选）
5. 实现功耗控制
6. 测试和优化

---

## 注意事项

1. Android 后台服务需要在系统设置中手动授权
2. iOS 后台唤醒需要使用 Background Audio 模式
3. 功耗控制需要在真实设备上测试
4. 离线唤醒词模型已集成在 sherpa-onnx 中
