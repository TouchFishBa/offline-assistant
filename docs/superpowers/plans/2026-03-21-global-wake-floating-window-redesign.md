# 全局悬浮窗唤醒功能重构实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 实现全局悬浮窗唤醒功能，支持APP内、后台、锁屏状态下的随时唤醒

**Architecture:** 采用 OverlayService + LockScreenActivity 双架构，OverlayService 处理 App 后台悬浮窗，LockScreenActivity 处理锁屏状态下的唤醒界面

**Tech Stack:** Flutter + Android原生(Kotlin) + sherpa-onnx

---

## 文件结构

```
mobile_app/
├── android/app/src/main/
│   ├── kotlin/com/example/voice_assistant/
│   │   ├── LockScreenActivity.kt          # [新建] 锁屏唤醒Activity
│   │   ├── OverlayService.kt              # [重构] 后台悬浮窗服务
│   │   ├── PermissionHelper.kt           # [增强] 权限管理工具
│   │   └── WakeWordService.kt             # [修改] 唤醒词检测服务
│   ├── res/layout/
│   │   └── activity_lock_screen.xml      # [新建] 锁屏Activity布局
│   └── AndroidManifest.xml                # [修改] 注册LockScreenActivity
└── lib/
    ├── services/global_wake/
    │   ├── global_wake_provider.dart       # [修改] 统一状态管理
    │   └── lock_screen_manager.dart       # [修改] 适配LockScreenActivity
    ├── widgets/
    │   ├── overlay_permission_dialog.dart  # [修改] 完善权限引导
    │   └── battery_optimization_dialog.dart # [修改] 完善权限引导
    └── screens/
        └── global_wake_settings.dart      # [修改] 统一权限引导入口
```

---

## 任务列表

### 任务 1: 创建 LockScreenActivity

**Files:**
- Create: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/LockScreenActivity.kt`
- Create: `mobile_app/android/app/src/main/res/layout/activity_lock_screen.xml`
- Modify: `mobile_app/android/app/src/main/AndroidManifest.xml`

---

- [ ] **Step 1: 创建 LockScreenActivity Kotlin 类**

```kotlin
// mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/LockScreenActivity.kt
package com.example.voice_assistant

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.PixelFormat
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.WindowManager
import android.widget.Button
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat

class LockScreenActivity : AppCompatActivity() {
    
    companion object {
        const val ACTION_SHOW = "com.example.voice_assistant.SHOW_LOCK_SCREEN"
        const val ACTION_HIDE = "com.example.voice_assistant.HIDE_LOCK_SCREEN"
        
        fun show(context: Context) {
            val intent = Intent(context, LockScreenActivity::class.java).apply {
                action = ACTION_SHOW
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        }
        
        fun hide(context: Context) {
            val intent = Intent(context, LockScreenActivity::class.java).apply {
                action = ACTION_HIDE
            }
            context.startActivity(intent)
        }
    }
    
    private var isListening = false
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // 配置窗口显示在锁屏上
        setupWindowParams()
        
        setContentView(R.layout.activity_lock_screen)
        
        setupViews()
        setupBroadcastReceiver()
        
        // 震动反馈
        vibrate()
        
        // 发送广播通知 Flutter 开始录音
        sendBroadcast(Intent("com.example.voice_assistant.START_RECORDING_FROM_LOCK_SCREEN"))
    }
    
    private fun setupWindowParams() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            window.type = WindowManager.LayoutParams.TYPE_KEYGUARD_DIALOG
        } else {
            @Suppress("DEPRECATION")
            window.type = WindowManager.LayoutParams.TYPE_PHONE
        }
        
        window.attributes = window.attributes.apply {
            flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            format = PixelFormat.TRANSLUCENT
        }
        
        // 隐藏系统栏
        WindowCompat.setDecorFitsSystemWindows(window, false)
        WindowInsetsControllerCompat(window, window.decorView).apply {
            hide(WindowInsetsCompat.Type.systemBars())
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        }
    }
    
    private fun setupViews() {
        val closeBtn = findViewById<Button>(R.id.btn_close)
        val stopBtn = findViewById<Button>(R.id.btn_stop_recording)
        
        closeBtn.setOnClickListener {
            finish()
        }
        
        stopBtn.setOnClickListener {
            sendBroadcast(Intent("com.example.voice_assistant.STOP_RECORDING_FROM_LOCK_SCREEN"))
            finish()
        }
    }
    
    private fun setupBroadcastReceiver() {
        val filter = IntentFilter().apply {
            addAction("com.example.voice_assistant.WAKE_WORD_DETECTED")
            addAction("com.example.voice_assistant.LOCK_SCREEN_RESULT")
        }
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(lockScreenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(lockScreenReceiver, filter)
        }
    }
    
    private val lockScreenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                "com.example.voice_assistant.LOCK_SCREEN_RESULT" -> {
                    val success = intent.getBooleanExtra("success", false)
                    // 显示结果后自动关闭
                    if (success) {
                        // 延迟关闭，等待TTS播放
                        android.os.Handler(mainLooper).postDelayed({
                            finish()
                        }, 2000)
                    }
                }
            }
        }
    }
    
    private fun vibrate() {
        try {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vibratorManager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vibratorManager.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            
            if (vibrator.hasVibrator()) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createOneShot(50, VibrationEffect.DEFAULT_AMPLITUDE))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(50)
                }
            }
        } catch (e: Exception) {
            // 忽略震动失败
        }
    }
    
    override fun onDestroy() {
        super.onDestroy()
        try {
            unregisterReceiver(lockScreenReceiver)
        } catch (e: Exception) {}
    }
    
    override fun onBackPressed() {
        // 禁用返回键
        // super.onBackPressed()
    }
}
```

---

- [ ] **Step 2: 创建 LockScreenActivity 布局文件**

```xml
<!-- mobile_app/android/app/src/main/res/layout/activity_lock_screen.xml -->
<?xml version="1.0" encoding="utf-8"?>
<androidx.constraintlayout.widget.ConstraintLayout 
    xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#E6000000"
    android:padding="24dp">

    <!-- 标题栏 -->
    <LinearLayout
        android:id="@+id/title_bar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:gravity="center_vertical"
        app:layout_constraintTop_toTopOf="parent"
        android:layout_marginTop="48dp">

        <ImageView
            android:layout_width="32dp"
            android:layout_height="32dp"
            android:src="@android:drawable/ic_btn_speak_now"
            android:contentDescription="语音助手" />

        <TextView
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:layout_marginStart="12dp"
            android:text="小记语音助手"
            android:textColor="@android:color/white"
            android:textSize="20sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btn_close"
            android:layout_width="40dp"
            android:layout_height="40dp"
            android:background="@android:drawable/ic_menu_close_clear_cancel"
            android:backgroundTint="@android:color/white"
            android:contentDescription="关闭" />
    </LinearLayout>

    <!-- 状态显示 -->
    <TextView
        android:id="@+id/tv_status"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="正在听..."
        android:textColor="@android:color/white"
        android:textSize="24sp"
        android:textStyle="bold"
        app:layout_constraintBottom_toTopOf="@id/tv_recognized_text"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintTop_toBottomOf="@id/title_bar"
        app:layout_constraintVertical_chainStyle="packed" />

    <!-- 识别文本 -->
    <TextView
        android:id="@+id/tv_recognized_text"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="24dp"
        android:gravity="center"
        android:text=""
        android:textColor="#CCFFFFFF"
        android:textSize="16sp"
        android:maxLines="3"
        android:ellipsize="end"
        app:layout_constraintBottom_toTopOf="@id/btn_stop_recording"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintTop_toBottomOf="@id/tv_status" />

    <!-- 停止录音按钮 -->
    <Button
        android:id="@+id/btn_stop_recording"
        android:layout_width="200dp"
        android:layout_height="56dp"
        android:layout_marginTop="48dp"
        android:backgroundTint="#FF5722"
        android:text="停止录音"
        android:textColor="@android:color/white"
        android:textSize="18sp"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintTop_toBottomOf="@id/tv_recognized_text" />

</androidx.constraintlayout.widget.ConstraintLayout>
```

---

- [ ] **Step 3: 注册 LockScreenActivity 到 AndroidManifest.xml**

在 `<application>` 标签内添加：

```xml
<activity
    android:name=".LockScreenActivity"
    android:exported="false"
    android:showWhenLocked="true"
    android:turnScreenOn="true"
    android:excludeFromRecents="true"
    android:launchMode="singleInstance"
    android:taskAffinity=""
    android:theme="@style/LockScreenTheme" />
```

并添加样式（如果还没有）：

```xml
<style name="LockScreenTheme" parent="Theme.AppCompat.Dialog">
    <item name="android:windowBackground">@android:color/transparent</item>
    <item name="android:windowIsTranslucent">true</item>
    <item name="android:windowNoTitle">true</item>
    <item name="android:windowAnimationStyle">@android:style/Animation.Dialog</item>
</style>
```

---

- [ ] **Step 4: 提交代码**

```bash
git add android/app/src/main/kotlin/com/example/voice_assistant/LockScreenActivity.kt
git add android/app/src/main/res/layout/activity_lock_screen.xml
git add android/app/src/main/AndroidManifest.xml
git commit -m "feat: add LockScreenActivity for lock screen wake-up"
```

---

### 任务 2: 重构 OverlayService

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/OverlayService.kt`

---

- [ ] **Step 1: 重构 OverlayService 使用 TYPE_APPLICATION_OVERLAY 并支持锁屏显示**

```kotlin
// mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/OverlayService.kt
package com.example.voice_assistant

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat

class OverlayService : Service() {
    
    companion object {
        const val CHANNEL_ID = "overlay_channel"
        const val NOTIFICATION_ID = 2
        
        const val ACTION_SHOW = "com.example.voice_assistant.SHOW_OVERLAY"
        const val ACTION_HIDE = "com.example.voice_assistant.HIDE_OVERLAY"
        const val ACTION_START_RECORDING = "com.example.voice_assistant.START_RECORDING"
        
        private var windowManager: WindowManager? = null
        private var overlayView: View? = null
        private var isShowing = false
        
        fun showOverlay(context: Context) {
            val intent = Intent(context, OverlayService::class.java).apply {
                action = ACTION_SHOW
            }
            context.startService(intent)
        }
        
        fun hideOverlay(context: Context) {
            val intent = Intent(context, OverlayService::class.java).apply {
                action = ACTION_HIDE
            }
            context.startService(intent)
        }
    }
    
    override fun onBind(intent: Intent?): IBinder? = null
    
    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
    }
    
    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "悬浮窗服务",
            NotificationManager.IMPORTANCE_LOW
        )
        val notificationManager = getSystemService(NotificationManager::class.java)
        notificationManager.createNotificationChannel(channel)
        
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("小记语音助手")
            .setContentText("悬浮窗服务运行中")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
        
        startForeground(NOTIFICATION_ID, notification)
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_SHOW -> showOverlayView()
            ACTION_HIDE -> hideOverlayView()
            ACTION_START_RECORDING -> {
                sendBroadcast(Intent("com.example.voice_assistant.START_RECORDING_FROM_OVERLAY"))
            }
        }
        return START_STICKY
    }
    
    private fun showOverlayView() {
        if (isShowing) {
            updateOverlayView()
            return
        }
        
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_INSET_DECOR or
                    WindowManager.LayoutParams.FLAG_ALT_FOCUSABLE_IM or
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.CENTER
            x = 0
            y = 0
        }
        
        overlayView = createOverlayView()
        
        try {
            windowManager?.addView(overlayView, params)
            isShowing = true
            android.util.Log.i("OverlayService", "Overlay 已显示")
            
            // 通知 Flutter 开始录音
            sendBroadcast(Intent("com.example.voice_assistant.START_RECORDING_FROM_OVERLAY"))
        } catch (e: Exception) {
            android.util.Log.e("OverlayService", "显示 Overlay 失败: $e")
        }
    }
    
    private fun createOverlayView(): View {
        val container = FrameLayout(this).apply {
            setBackgroundColor(0xF2000000.toInt()) // 半透明黑色背景
        }
        
        val contentView = android.widget.LinearLayout(this).apply {
            orientation = android.widget.LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(40, 32, 40, 32)
            setBackgroundResource(android.R.drawable.dialog_holo_light_frame)
        }
        
        val titleText = TextView(this).apply {
            text = "🎤 小记语音助手"
            textSize = 18f
            setTextColor(0xFF333333.toInt())
            gravity = Gravity.CENTER
        }
        
        val statusText = TextView(this).apply {
            text = "正在听..."
            textSize = 14f
            setTextColor(0xFF666666.toInt())
            gravity = Gravity.CENTER
            setPadding(0, 16, 0, 16)
        }
        
        val closeButton = Button(this).apply {
            text = "关闭"
            setOnClickListener {
                sendBroadcast(Intent("com.example.voice_assistant.HIDE_OVERLAY_FROM_UI"))
                hideOverlayView()
            }
        }
        
        contentView.addView(titleText)
        contentView.addView(statusText)
        contentView.addView(closeButton)
        
        container.addView(contentView)
        
        return container
    }
    
    private fun updateOverlayView() {
        overlayView?.invalidate()
    }
    
    private fun hideOverlayView() {
        if (!isShowing) return
        
        try {
            overlayView?.let {
                windowManager?.removeView(it)
            }
            overlayView = null
            isShowing = false
            android.util.Log.i("OverlayService", "Overlay 已隐藏")
        } catch (e: Exception) {
            android.util.Log.e("OverlayService", "隐藏 Overlay 失败: $e")
        }
        
        stopForeground(true)
        stopSelf()
    }
    
    override fun onDestroy() {
        hideOverlayView()
        super.onDestroy()
    }
}
```

---

- [ ] **Step 2: 提交代码**

```bash
git add android/app/src/main/kotlin/com/example/voice_assistant/OverlayService.kt
git commit -m "refactor: enhance OverlayService with TYPE_APPLICATION_OVERLAY and lock screen support"
```

---

### 任务 3: 增强 PermissionHelper

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/PermissionHelper.kt`

---

- [ ] **Step 1: 添加锁屏权限和屏幕唤醒方法**

在 `PermissionHelper.kt` 中添加以下方法：

```kotlin
// 检查设备是否锁屏
fun isDeviceLocked(context: Context): Boolean {
    val keyguardManager = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
    return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
        keyguardManager.isDeviceLocked
    } else {
        @Suppress("DEPRECATION")
        keyguardManager.isKeyguardLocked
    }
}

// 唤醒屏幕
fun wakeUpScreen(context: Context) {
    val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
    val wakeLock = powerManager.newWakeLock(
        PowerManager.FULL_WAKE_LOCK or
        PowerManager.ACQUIRE_CAUSES_WAKEUP or
        PowerManager.ON_AFTER_RELEASE,
        "WakeUpScreen"
    )
    wakeLock.acquire(1000) // 1秒后自动释放
}

// 解锁屏幕（如果需要）
fun unlockScreen(context: Context) {
    val keyguardManager = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
        keyguardManager.requestDismissKeyguard(context, object : KeyguardManager.KeyguardDismissCallback() {
            override fun onDismissError() {
                android.util.Log.e("PermissionHelper", "解锁屏幕失败")
            }
            override fun onDismissSucceeded() {
                android.util.Log.i("PermissionHelper", "屏幕已解锁")
            }
        })
    }
}
```

---

- [ ] **Step 2: 提交代码**

```bash
git add android/app/src/main/kotlin/com/example/voice_assistant/PermissionHelper.kt
git commit -m "feat: add lock screen permission and screen wake methods to PermissionHelper"
```

---

### 任务 4: 修改 WakeWordService

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/WakeWordService.kt`

---

- [ ] **Step 1: 修改唤醒词检测后的处理逻辑，区分锁屏状态**

找到 `sendWakeWordBroadcast` 方法，修改为：

```kotlin
private fun sendWakeWordBroadcast(keyword: String) {
    android.util.Log.i("WakeWordService", "检测到唤醒词: $keyword，准备发送到Flutter")

    // 震动反馈
    try {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibratorManager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (vibrator.hasVibrator()) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(20, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(20)
            }
        }
    } catch (e: Exception) {}

    try {
        val isLocked = isDeviceLocked()

        // 根据锁屏状态决定显示方式
        if (isLocked) {
            android.util.Log.i("WakeWordService", "设备已锁屏，启动 LockScreenActivity")
            LockScreenActivity.show(this)
        } else {
            android.util.Log.i("WakeWordService", "设备未锁屏，显示 OverlayService")
            OverlayService.showOverlay(this)
        }

        // 发送广播到 Flutter
        val broadcastIntent = Intent("com.example.voice_assistant.WAKE_WORD_DETECTED").apply {
            putExtra("keyword", keyword)
            putExtra("is_locked", isLocked)
        }
        sendBroadcast(broadcastIntent)

    } catch (e: Exception) {
        android.util.Log.e("WakeWordService", "处理唤醒词失败: $e")
        e.printStackTrace()
    }
}
```

---

- [ ] **Step 2: 提交代码**

```bash
git add android/app/src/main/kotlin/com/example/voice_assistant/WakeWordService.kt
git commit -m "feat: differentiate lock screen and overlay behavior on wake word detection"
```

---

### 任务 5: 更新 Flutter 层 - GlobalWakeProvider

**Files:**
- Modify: `mobile_app/lib/services/global_wake/global_wake_provider.dart`

---

- [ ] **Step 1: 更新 GlobalWakeProvider 添加锁屏状态判断**

在 `GlobalWakeProvider` 中添加新方法：

```dart
// 锁屏唤醒处理
void onWakeWordDetectedFromLockScreen(String wakeWord) {
    debugPrint('GlobalWakeProvider 锁屏唤醒: $wakeWord');
    _showLockScreenUI = true;
    _showVoiceInteractionUI = true;
    _isRecording = true;
    notifyListeners();
}

// 显示锁屏界面
void _showLockScreenUI() {
    _showLockScreenUI = true;
    notifyListeners();
}

// 显示悬浮窗
void _showFloatingWindow() {
    _showFloatingWindow = true;
    _showVoiceInteractionUI = true;
    notifyListeners();
}
```

并修改 `onWakeWordDetected` 方法以区分锁屏状态：

```dart
void onWakeWordDetected(String wakeWord, bool isLocked) {
    debugPrint('GlobalWakeProvider 收到唤醒词: $wakeWord, isLocked=$isLocked');
    if (isLocked) {
        _showLockScreenUI = true;
    } else {
        _showFloatingWindow = true;
    }
    _showVoiceInteractionUI = true;
    notifyListeners();
}
```

---

- [ ] **Step 2: 提交代码**

```bash
git add lib/services/global_wake/global_wake_provider.dart
git commit -m "feat: add lock screen UI state to GlobalWakeProvider"
```

---

### 任务 6: 更新 Flutter 层 - LockScreenManager

**Files:**
- Modify: `mobile_app/lib/services/global_wake/lock_screen_manager.dart`

---

- [ ] **Step 1: 更新 LockScreenManager 适配 Android LockScreenActivity**

```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:voice_assistant/widgets/global_wake/lock_screen_ui.dart';

class LockScreenManager {
    static final LockScreenManager _instance = LockScreenManager._internal();
    factory LockScreenManager() => _instance;
    LockScreenManager._internal();

    static const MethodChannel _channel =
        MethodChannel('com.example.voice_assistant/lock_screen');

    static const MethodChannel _permissionChannel =
        MethodChannel('com.example.voice_assistant/permission');

    OverlayEntry? _overlayEntry;
    bool _isShowing = false;

    Future<void> show(BuildContext context) async {
        if (_isShowing) return;

        try {
            // 唤醒屏幕
            await _permissionChannel.invokeMethod('wakeUpScreen');
            
            // 尝试解锁屏幕
            await _permissionChannel.invokeMethod('unlockScreen');

            // 使用 Flutter Overlay 显示锁屏界面
            _overlayEntry = OverlayEntry(
                builder: (context) => const LockScreenUI(),
            );

            Overlay.of(context).insert(_overlayEntry!);
            _isShowing = true;
        } catch (e) {
            debugPrint('[LockScreenManager] 显示锁屏界面失败: $e');
            // 如果 Flutter Overlay 失败，调用 Android 原生 Activity
            await _channel.invokeMethod('showLockScreen');
        }
    }

    Future<void> hide() async {
        if (!_isShowing) return;

        _overlayEntry?.remove();
        _overlayEntry = null;
        _isShowing = false;
    }

    Future<bool> isLockScreen() async {
        try {
            final result = await _permissionChannel.invokeMethod<bool>('isDeviceLocked');
            return result ?? false;
        } catch (e) {
            debugPrint('[LockScreenManager] 检查锁屏状态失败: $e');
            return false;
        }
    }
}
```

---

- [ ] **Step 2: 提交代码**

```bash
git add lib/services/global_wake/lock_screen_manager.dart
git commit -m "refactor: update LockScreenManager to work with native LockScreenActivity"
```

---

### 任务 7: 统一权限引导流程

**Files:**
- Modify: `mobile_app/lib/widgets/overlay_permission_dialog.dart`
- Modify: `mobile_app/lib/widgets/battery_optimization_dialog.dart`
- Modify: `mobile_app/lib/screens/global_wake_settings.dart`
- Create: `mobile_app/lib/widgets/permission_guide_dialog.dart` (统一权限引导)

---

- [ ] **Step 1: 创建统一权限引导对话框**

```dart
// mobile_app/lib/widgets/permission_guide_dialog.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionGuideDialog extends StatefulWidget {
    final VoidCallback? onAllGranted;
    final VoidCallback? onDenied;

    const PermissionGuideDialog({
        super.key,
        this.onAllGranted,
        this.onDenied,
    });

    @override
    State<PermissionGuideDialog> createState() => _PermissionGuideDialogState();
}

class _PermissionGuideDialogState extends State<PermissionGuideDialog> {
    int _currentStep = 0;
    bool _isProcessing = false;

    final List<_PermissionStep> _steps = [
        _PermissionStep(
            icon: Icons.mic,
            title: '麦克风权限',
            description: '用于语音识别和唤醒词检测',
            color: Colors.red,
            checkCallback: () => Permission.microphone.status.isGranted,
            requestCallback: () => Permission.microphone.request(),
        ),
        _PermissionStep(
            icon: Icons.layers,
            title: '悬浮窗权限',
            description: '在后台显示唤醒界面',
            color: Colors.blue,
            checkCallback: () async {
                if (!Platform.isAndroid) return true;
                try {
                    final result = await const MethodChannel('com.example.voice_assistant/permission')
                        .invokeMethod<bool>('checkOverlayPermission');
                    return result ?? false;
                } catch (e) {
                    return false;
                }
            },
            requestCallback: () async {
                if (!Platform.isAndroid) return true;
                try {
                    final result = await const MethodChannel('com.example.voice_assistant/permission')
                        .invokeMethod<bool>('requestOverlayPermission');
                    return result ?? false;
                } catch (e) {
                    return false;
                }
            },
            settingsCallback: () async {
                if (!Platform.isAndroid) return;
                try {
                    await const MethodChannel('com.example.voice_assistant/permission')
                        .invokeMethod('openOverlaySettings');
                } catch (e) {}
            },
        ),
        _PermissionStep(
            icon: Icons.battery_charging_full,
            title: '电池优化白名单',
            description: '确保后台持续运行',
            color: Colors.green,
            checkCallback: () async {
                if (!Platform.isAndroid) return true;
                try {
                    final result = await const MethodChannel('com.example.voice_assistant/permission')
                        .invokeMethod<bool>('isIgnoringBatteryOptimizations');
                    return result ?? false;
                } catch (e) {
                    return false;
                }
            },
            requestCallback: () async {
                if (!Platform.isAndroid) return true;
                try {
                    final result = await const MethodChannel('com.example.voice_assistant/permission')
                        .invokeMethod<bool>('requestBatteryOptimizationExemption');
                    return result ?? false;
                } catch (e) {
                    return false;
                }
            },
            settingsCallback: () async {
                if (!Platform.isAndroid) return;
                try {
                    await const MethodChannel('com.example.voice_assistant/permission')
                        .invokeMethod('openBatterySettings');
                } catch (e) {}
            },
        ),
    ];

    Future<void> _processCurrentStep() async {
        if (_isProcessing) return;
        
        setState(() => _isProcessing = true);
        
        final step = _steps[_currentStep];
        
        // 检查是否已授权
        bool granted = await step.checkCallback();
        
        if (granted) {
            _moveToNextStep();
            return;
        }
        
        // 请求授权
        granted = await step.requestCallback();
        
        if (granted) {
            _moveToNextStep();
        } else {
            // 打开设置页面
            step.settingsCallback?.call();
            
            // 再次检查
            granted = await step.checkCallback();
            if (granted) {
                _moveToNextStep();
            } else {
                // 用户拒绝，询问是否继续
                if (mounted) {
                    final shouldContinue = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                            title: const Text('权限未完成'),
                            content: const Text('是否跳过此权限？部分功能可能无法正常使用。'),
                            actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('取消'),
                                ),
                                TextButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('跳过'),
                                ),
                            ],
                        ),
                    );
                    
                    if (shouldContinue == true) {
                        _moveToNextStep();
                    }
                }
            }
        }
        
        setState(() => _isProcessing = false);
    }

    void _moveToNextStep() {
        if (_currentStep < _steps.length - 1) {
            setState(() {
                _currentStep++;
            });
        } else {
            // 所有步骤完成
            widget.onAllGranted?.call();
            Navigator.of(context).pop();
        }
    }

    @override
    Widget build(BuildContext context) {
        final step = _steps[_currentStep];
        
        return AlertDialog(
            backgroundColor: const Color(0xFF1A1A2E),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
                children: [
                    Icon(step.icon, color: step.color, size: 28),
                    const SizedBox(width: 12),
                    Text(
                        '权限设置 (${_currentStep + 1}/${_steps.length})',
                        style: const TextStyle(color: Colors.white, fontSize: 20),
                    ),
                ],
            ),
            content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    Text(
                        step.title,
                        style: TextStyle(
                            color: step.color,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                        ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                        step.description,
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                        value: (_currentStep + 1) / _steps.length,
                        backgroundColor: Colors.grey[800],
                        valueColor: AlwaysStoppedAnimation<Color>(step.color),
                    ),
                ],
            ),
            actions: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                    onPressed: _isProcessing ? null : _processCurrentStep,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: step.color,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                        ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                            ),
                        )
                        : const Text('去授权', style: TextStyle(color: Colors.white)),
                ),
            ],
        );
    }
}

class _PermissionStep {
    final IconData icon;
    final String title;
    final String description;
    final Color color;
    final Future<bool> Function() checkCallback;
    final Future<bool> Function() requestCallback;
    final VoidCallback? settingsCallback;

    _PermissionStep({
        required this.icon,
        required this.title,
        required this.description,
        required this.color,
        required this.checkCallback,
        required this.requestCallback,
        this.settingsCallback,
    });
}
```

---

- [ ] **Step 2: 更新 GlobalWakeSettingsScreen 使用统一权限引导**

修改 `_buildStatusCard` 方法中的启动按钮逻辑：

```dart
ElevatedButton(
    onPressed: provider.isServiceRunning
        ? null
        : () async {
            // 显示统一权限引导
            final allGranted = await showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (context) => const PermissionGuideDialog(),
            );
            
            if (allGranted == true) {
                await provider.startService();
            }
        },
    // ... 其余代码
)
```

---

- [ ] **Step 3: 提交代码**

```bash
git add lib/widgets/permission_guide_dialog.dart
git add lib/screens/global_wake_settings.dart
git commit -m "feat: add unified permission guide dialog"
```

---

### 任务 8: 添加 MethodChannel 处理原生方法调用

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/MainActivity.kt`

---

- [ ] **Step 1: 在 MainActivity 中添加 MethodChannel 处理**

在 `MainActivity.kt` 的 `configureFlutterEngine` 方法中添加：

```kotlin
override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    
    // 权限相关 MethodChannel
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.voice_assistant/permission").setMethodCallHandler { call, result ->
        when (call.method) {
            "checkOverlayPermission" -> {
                result.success(PermissionHelper.checkOverlayPermission(this))
            }
            "requestOverlayPermission" -> {
                result.success(PermissionHelper.requestOverlayPermission(this))
            }
            "openOverlaySettings" -> {
                PermissionHelper.openOverlaySettings(this)
                result.success(true)
            }
            "isIgnoringBatteryOptimizations" -> {
                result.success(PermissionHelper.isIgnoringBatteryOptimizations(this))
            }
            "requestBatteryOptimizationExemption" -> {
                result.success(PermissionHelper.requestBatteryOptimizationExemption(this))
            }
            "openBatterySettings" -> {
                PermissionHelper.openBatterySettings(this)
                result.success(true)
            }
            "wakeUpScreen" -> {
                PermissionHelper.wakeUpScreen(this)
                result.success(true)
            }
            "unlockScreen" -> {
                PermissionHelper.unlockScreen(this)
                result.success(true)
            }
            "isDeviceLocked" -> {
                result.success(PermissionHelper.isDeviceLocked(this))
            }
            else -> result.notImplemented()
        }
    }
}
```

---

- [ ] **Step 2: 提交代码**

```bash
git add android/app/src/main/kotlin/com/example/voice_assistant/MainActivity.kt
git commit -m "feat: add permission MethodChannel handlers to MainActivity"
```

---

## 编译验证

完成所有任务后，执行以下编译命令验证：

```bash
cd mobile_app
flutter pub get
flutter build apk --debug
```

预期结果：编译成功，生成 `build/app/outputs/flutter-apk/app-debug.apk`

---

## 执行方式选择

**计划完成并保存至 `docs/superpowers/plans/2026-03-21-global-wake-floating-window-redesign.md`**

**两种执行选项：**

**1. Subagent-Driven (推荐)** - 每个任务由新的 subagent 执行，任务间有检查点，快速度迭代

**2. Inline Execution** - 在当前会话中执行任务，使用 executing-plans 技能，带检查点的批量执行

**选择哪种方式？**