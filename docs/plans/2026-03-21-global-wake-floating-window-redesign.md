# 全局悬浮窗唤醒功能重构设计方案

> **目标**: 实现全局悬浮窗唤醒功能，支持APP内、后台、锁屏状态下的随时唤醒
> **日期**: 2026-03-21
> **方案**: 方案A - OverlayService + LockScreenActivity

---

## 1. 现状分析

### 1.1 现有架构

```
┌─────────────────────────────────────────────────────────────┐
│                     Flutter 层                               │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │ FloatingWindow  │  │ LockScreenManager│  │GlobalWake   │ │
│  │ Manager        │  │ (Flutter Overlay)│  │Provider     │ │
│  └────────┬────────┘  └────────┬────────┘  └──────┬──────┘ │
└───────────┼────────────────────┼──────────────────┼────────┘
            │                    │                  │
┌───────────┼────────────────────┼──────────────────┼────────┐
│           ▼                    ▼                  ▼        │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │ OverlayService  │  │ LockScreenManager│  │WakeWordService│ │
│  │ (Android原生)    │  │ (Flutter Overlay │  │(sherpa-onnx)  │ │
│  │ TYPE_APPLICATION│  │ 不可在后台显示)  │  │后台持续运行   │ │
│  │ _OVERLAY        │  │                 │  │              │ │
│  └─────────────────┘  └─────────────────┘  └──────────────┘ │
└───────────────────────────────────────────────────────────┘
```

### 1.2 现有问题

1. **Flutter Overlay 局限性**: `LockScreenManager` 使用 Flutter Overlay，但 App 在后台时 Overlay 无法显示
2. **锁屏唤醒缺失**: 当前只能通过 App 内触发，后台和锁屏时无法唤醒 UI
3. **权限引导不完整**: 缺少锁屏显示权限的明确引导

---

## 2. 重构目标

### 2.1 功能目标

| 场景 | 当前状态 | 目标状态 |
|------|---------|---------|
| App 内唤醒 | ✅ 可用 | ✅ 保持 |
| 后台运行时唤醒 | ⚠️ 仅检测，无UI | ✅ 显示原生悬浮窗 |
| 锁屏状态唤醒 | ❌ 不可用 | ✅ 显示锁屏浮动层 |

### 2.2 交互目标

- **唤醒方式**: 一键触发录音（唤醒后自动开始录音）
- **权限引导**: 启动服务时一次性引导所有必要权限

---

## 3. 重构方案

### 3.1 新架构设计

```
┌─────────────────────────────────────────────────────────────┐
│                     Flutter 层                               │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │ FloatingWindow  │  │ PermissionHelper │  │GlobalWake   │ │
│  │ Manager        │  │ (统一权限管理)    │  │Provider     │ │
│  └────────┬────────┘  └─────────────────┘  └──────┬──────┘ │
└───────────┼──────────────────────────────────────────┼────────┘
            │                                          │
┌───────────┼──────────────────────────────────────────┼────────┐
│           ▼                                          ▼        │
│  ┌─────────────────┐  ┌─────────────────┐  ┌──────────────┐ │
│  │ OverlayService  │  │LockScreenActivity│  │WakeWordService│ │
│  │ (App后台悬浮窗) │  │ (锁屏浮动层)    │  │(sherpa-onnx)  │ │
│  │ TYPE_APPLICATION│  │ showWhenLocked   │  │后台持续运行   │ │
│  │ _OVERLAY        │  │ turnScreenOn     │  │              │ │
│  │ +FLAG_SHOW_     │  │ TYPE_KEYGUARD_   │  │              │ │
│  │  WHEN_LOCKED    │  │ DIALOG          │  │              │ │
│  └─────────────────┘  └─────────────────┘  └──────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### 3.2 核心组件

#### 3.2.1 LockScreenActivity (新建)

**职责**: 在锁屏状态下显示浮动交互界面

**实现要点**:
```kotlin
// AndroidManifest.xml 配置
<activity
    android:name=".LockScreenActivity"
    android:exported="false"
    android:showWhenLocked="true"
    android:turnScreenOn="true"
    android:theme="@style/LockScreenTheme"
    android:launchMode="singleInstance"
    android:excludeFromRecents="true"
    android:taskAffinity=""
/>

// 窗口参数
window.attributes = WindowManager.LayoutParams(
    type = WindowManager.LayoutParams.TYPE_KEYGUARD_DIALOG,
    flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
)
```

**布局结构**:
```
┌────────────────────────────────┐
│  [动画图标]  小记语音助手       │  ← 标题栏 + 关闭按钮
├────────────────────────────────┤
│                                │
│     🎤 正在听...               │  ← 状态显示
│     "今天消费了50元"           │  ← 识别文本显示
│                                │
├────────────────────────────────┤
│     [ 停止录音 ]  [ 取消 ]     │  ← 操作按钮
└────────────────────────────────┘
```

#### 3.2.2 OverlayService (重构)

**职责**: 在 App 后台运行时显示悬浮窗

**改动点**:
1. 使用 `TYPE_APPLICATION_OVERLAY` (Android 8.0+)
2. 添加 `FLAG_SHOW_WHEN_LOCKED` 支持锁屏显示
3. 实现语音交互 UI

#### 3.2.3 PermissionHelper (增强)

**职责**: 统一的权限检查和引导

**新增方法**:
- `checkKeyguardPermission()` - 检查锁屏显示权限
- `requestKeyguardPermission()` - 请求锁屏显示权限
- `wakeUpScreen()` - 唤醒屏幕
- `isDeviceLocked()` - 检查设备锁屏状态

#### 3.2.4 GlobalWakeProvider (适配)

**职责**: 管理全局唤醒状态和触发

**新增逻辑**:
```dart
// 根据设备状态选择显示方式
void onWakeWordDetected(String wakeWord, bool isLocked) {
    if (isLocked) {
        // 启动 LockScreenActivity
        _showLockScreenUI();
    } else {
        // 显示悬浮窗或Overlay
        _showFloatingWindow();
    }
}
```

### 3.3 唤醒流程

```
┌──────────────────────────────────────────────────────────────┐
│                      唤醒流程                                 │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│  1. WakeWordService 检测到唤醒词                              │
│          │                                                   │
│          ▼                                                   │
│  2. 判断设备锁屏状态 (isDeviceLocked)                        │
│          │                    │                              │
│       [锁屏]                   [未锁屏]                       │
│          │                    │                              │
│          ▼                    ▼                              │
│  3. 启动 LockScreenActivity    3. 启动 OverlayService        │
│     - showWhenLocked          - TYPE_APPLICATION_OVERLAY    │
│     - turnScreenOn            - FLAG_SHOW_WHEN_LOCKED        │
│          │                           │                      │
│          ▼                           ▼                      │
│  4. 显示锁屏浮动层 UI          4. 显示后台悬浮窗 UI         │
│     - 自动开始录音              - 自动开始录音               │
│     - 用户可交互                - 用户可交互                 │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 权限矩阵

| 权限 | 用途 | 引导时机 | 引导方式 |
|------|------|---------|---------|
| RECORD_AUDIO | 录音 | 首次启动 | permission_handler |
| SYSTEM_ALERT_WINDOW | 悬浮窗 | 首次启动 | 系统设置跳转 |
| FOREGROUND_SERVICE | 后台服务 | 自动授予 | 系统权限 |
| WAKE_LOCK | 屏幕唤醒 | 首次启动 | permission_handler |
| REQUEST_IGNORE_BATTERY_OPTIMIZATIONS | 电池优化 | 首次启动 | 系统设置跳转 |

---

## 4. 实现计划

### 4.1 第一阶段：Android 原生层重构 (1-2天)

1. **创建 LockScreenActivity**
   - 创建布局 `activity_lock_screen.xml`
   - 实现 `LockScreenActivity.kt`
   - 配置 AndroidManifest

2. **重构 OverlayService**
   - 更新窗口类型为 `TYPE_APPLICATION_OVERLAY`
   - 添加锁屏显示支持
   - 完善语音交互 UI

3. **增强 PermissionHelper**
   - 添加锁屏权限方法
   - 添加屏幕唤醒方法

### 4.2 第二阶段：Flutter 层适配 (1天)

1. **更新 GlobalWakeProvider**
   - 添加锁屏状态判断
   - 实现锁屏/悬浮窗显示逻辑

2. **更新权限引导流程**
   - 一次性引导所有权限
   - 完善权限状态检测

### 4.3 第三阶段：测试与优化 (1天)

1. 功能测试
   - App 内唤醒测试
   - 后台唤醒测试
   - 锁屏唤醒测试
   - 各厂商兼容性测试

2. 权限测试
   - 首次启动权限引导
   - 权限拒绝恢复
   - 权限撤销处理

---

## 5. 风险与对策

| 风险 | 影响 | 对策 |
|------|------|------|
| 部分厂商锁屏权限限制 | OPPO/VIVO 等厂商可能限制锁屏Activity | 使用 `TYPE_KEYGUARD_DIALOG` 替代，添加厂商适配 |
| 电池优化导致服务被杀死 | 华为/小米等厂商 | 引导用户加入白名单，提供厂商特定指引 |
| 悬浮窗权限被拒绝 | 无法显示悬浮窗 | 降级为通知栏提醒，引导用户重新授权 |

---

## 6. 待决策项

- [ ] 是否需要支持自定义唤醒动画？
- [ ] 锁屏界面是否需要支持手势操作？
- [ ] 是否需要 TTS 语音反馈？

---

**预计总时间**: 3-4天
**重构方式**: 渐进式重构，保持向后兼容