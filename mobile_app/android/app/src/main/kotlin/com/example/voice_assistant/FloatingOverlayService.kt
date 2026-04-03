package com.example.voice_assistant

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Binder
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

class FloatingOverlayService : Service(), EventChannel.StreamHandler {
    companion object {
        private const val TAG = "FloatingOverlayService"
        private const val NOTIFICATION_ID = 1001
        private const val LOCKSCREEN_NOTIFICATION_ID = 1002
        private const val CHANNEL_EVENT = "com.xiaoji/floating_overlay_event"
        private const val CHANNEL_METHOD = "com.xiaoji/floating_overlay_method"
        private const val CHANNEL_SERVICE = "floating_overlay_channel"
        private const val CHANNEL_FULLSCREEN = "floating_overlay_fullscreen_channel"
        private const val VIEW_TYPE_COLLAPSED = 0

        var instance: FloatingOverlayService? = null
            private set
    }

    private val binder = LocalBinder()

    inner class LocalBinder : Binder() {
        fun getService(): FloatingOverlayService = this@FloatingOverlayService
    }

    override fun onBind(intent: Intent?): IBinder = binder

    private var windowManager: WindowManager? = null
    private var collapsedView: View? = null
    private var expandedView: View? = null
    private var currentViewType = VIEW_TYPE_COLLAPSED
    private var collapsedBackground: GradientDrawable? = null
    private var collapsedEmoji: TextView? = null
    private var currentState = "idle"
    private var isOverlayShown = false

    private var eventChannel: EventChannel? = null
    private var methodChannel: MethodChannel? = null
    private var eventSink: EventChannel.EventSink? = null

    private val scope = CoroutineScope(Dispatchers.Main + SupervisorJob())

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "onCreate")
        instance = this
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        initChannels()
        createNotificationChannels()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                createServiceNotification(),
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            )
        } else {
            startForeground(NOTIFICATION_ID, createServiceNotification())
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "onStartCommand: ${intent?.action}")
        when (intent?.action) {
            "ACTION_SHOW_UI" -> showFloatingUI()
            "ACTION_HIDE_UI" -> hideFloatingUI()
            "ACTION_WAKE_SCREEN" -> wakeScreenAndShowOverlay()
            "ACTION_STOP_SERVICE" -> stopSelf()
        }
        return START_STICKY
    }

    override fun onDestroy() {
        Log.d(TAG, "onDestroy")
        instance = null
        hideFloatingUI()
        eventChannel?.setStreamHandler(null)
        scope.cancel()
        super.onDestroy()
    }

    private fun initChannels() {
        Log.d(TAG, "initChannels")
    }

    fun setEventChannel(channel: EventChannel) {
        eventChannel = channel
        eventChannel?.setStreamHandler(this)
        Log.d(TAG, "EventChannel set: $CHANNEL_EVENT")
    }

    fun setMethodChannel(channel: MethodChannel) {
        methodChannel = channel
        methodChannel?.setMethodCallHandler { call, result ->
            handleMethodCallFromMain(call, result)
        }
        Log.d(TAG, "MethodChannel set: $CHANNEL_METHOD")
    }

    fun handleMethodCallFromMain(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result
    ) {
        when (call.method) {
            "startService" -> {
                startFloatingService()
                result.success(true)
            }
            "stopService" -> {
                stopFloatingService()
                result.success(true)
            }
            "showUI" -> {
                showFloatingUI()
                result.success(true)
            }
            "wakeScreen" -> {
                wakeScreenAndShowOverlay()
                result.success(true)
            }
            "hideUI" -> {
                hideFloatingUI()
                result.success(true)
            }
            "checkOverlayPermission" -> {
                result.success(checkOverlayPermission())
            }
            "requestOverlayPermission" -> {
                requestOverlayPermission()
                result.success(true)
            }
            "openOverlaySettings" -> {
                openOverlaySettings()
                result.success(true)
            }
            "statusUpdate" -> {
                val status = call.argument<String>("status")
                val data = call.argument<String>("data")
                Log.d(TAG, "statusUpdate: status=$status data=$data")
                result.success(true)
            }
            "updateOverlayState" -> {
                val state = call.argument<String>("state") ?: "idle"
                updateOverlayState(state)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        Log.d(TAG, "onListen: $arguments")
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        Log.d(TAG, "onCancel")
        eventSink = null
    }

    private fun sendEventToFlutter(data: Map<String, Any>) {
        scope.launch {
            try {
                eventSink?.success(data)
            } catch (e: Exception) {
                Log.e(TAG, "sendEventToFlutter failed", e)
            }
        }
    }

    fun sendWakeWordEvent(keyword: String) {
        sendEventToFlutter(mapOf("keyword" to keyword))
    }

    fun sendASRResult(text: String) {
        sendEventToFlutter(mapOf("text" to text))
    }

    fun sendLLMReply(text: String) {
        sendEventToFlutter(mapOf("text" to text))
    }

    private fun startFloatingService() {
        Log.d(TAG, "startFloatingService")
    }

    private fun stopFloatingService() {
        Log.d(TAG, "stopFloatingService")
        hideFloatingUI()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun checkOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                android.net.Uri.parse("package:$packageName")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        }
    }

    private fun openOverlaySettings() {
        requestOverlayPermission()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }

        val notificationManager = getSystemService(NotificationManager::class.java)

        val serviceChannel = NotificationChannel(
            CHANNEL_SERVICE,
            "小记悬浮窗",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "小记语音助手悬浮窗服务"
            setShowBadge(false)
        }
        notificationManager.createNotificationChannel(serviceChannel)

        val fullscreenChannel = NotificationChannel(
            CHANNEL_FULLSCREEN,
            "小记锁屏唤醒",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "用于锁屏状态下拉起小记悬浮窗"
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setShowBadge(false)
        }
        notificationManager.createNotificationChannel(fullscreenChannel)
    }

    private fun createServiceNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_SERVICE)
            .setContentTitle("小记语音助手")
            .setContentText("悬浮窗服务运行中")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .build()
    }

    private fun wakeScreenAndShowOverlay() {
        Log.d(TAG, "wakeScreenAndShowOverlay")
        acquireWakeLock()
        showFloatingUI()

        if (isDeviceLocked()) {
            Log.d(TAG, "device still locked, launching full-screen intent")
            showLockscreenNotification()
        }
    }

    private fun acquireWakeLock() {
        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
        @Suppress("DEPRECATION")
        val wakeLock = powerManager.newWakeLock(
            PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
            "voice_assistant:floating_overlay_wake"
        )
        wakeLock.acquire(3000)
        if (wakeLock.isHeld) {
            wakeLock.release()
        }
    }

    private fun isDeviceLocked(): Boolean {
        val keyguardManager = getSystemService(KeyguardManager::class.java)
        return keyguardManager?.isDeviceLocked == true
    }

    private fun showLockscreenNotification() {
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            LockScreenOverlayActivity.createIntent(this),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(this, CHANNEL_FULLSCREEN)
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentTitle("小记已唤醒")
            .setContentText("正在锁屏上显示悬浮窗")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .setFullScreenIntent(pendingIntent, true)
            .build()

        val notificationManager = getSystemService(NotificationManager::class.java)
        notificationManager.notify(LOCKSCREEN_NOTIFICATION_ID, notification)
    }

    fun dismissLockscreenNotification() {
        val notificationManager = getSystemService(NotificationManager::class.java)
        notificationManager.cancel(LOCKSCREEN_NOTIFICATION_ID)
    }

    fun showFloatingUI() {
        Log.d(TAG, "showFloatingUI")
        if (!checkOverlayPermission()) {
            Log.w(TAG, "overlay permission missing")
            requestOverlayPermission()
            return
        }

        if (isOverlayShown && collapsedView != null) {
            Log.d(TAG, "overlay already shown")
            return
        }

        collapsedView = createCollapsedView()
        addViewToWindow(collapsedView)
        isOverlayShown = true
        currentViewType = VIEW_TYPE_COLLAPSED
    }

    fun hideFloatingUI() {
        Log.d(TAG, "hideFloatingUI")
        try {
            collapsedView?.let {
                windowManager?.removeView(it)
                collapsedView = null
            }
            expandedView?.let {
                windowManager?.removeView(it)
                expandedView = null
            }
            isOverlayShown = false
        } catch (e: Exception) {
            Log.e(TAG, "hideFloatingUI failed", e)
        }
    }

    fun updateOverlayState(state: String) {
        currentState = state
        collapsedBackground?.colors = getStateColors(state)
        Log.d(TAG, "updateOverlayState: $state")
    }

    private fun getStateColors(state: String): IntArray {
        return when (state) {
            "responding" -> intArrayOf(
                android.graphics.Color.parseColor("#4CAF50"),
                android.graphics.Color.parseColor("#388E3C")
            )
            "listening" -> intArrayOf(
                android.graphics.Color.parseColor("#2196F3"),
                android.graphics.Color.parseColor("#1976D2")
            )
            "processing" -> intArrayOf(
                android.graphics.Color.parseColor("#FF9800"),
                android.graphics.Color.parseColor("#F57C00")
            )
            "replying" -> intArrayOf(
                android.graphics.Color.parseColor("#9C27B0"),
                android.graphics.Color.parseColor("#7B1FA2")
            )
            "error" -> intArrayOf(
                android.graphics.Color.parseColor("#F44336"),
                android.graphics.Color.parseColor("#D32F2F")
            )
            else -> intArrayOf(
                android.graphics.Color.parseColor("#607D8B"),
                android.graphics.Color.parseColor("#455A64")
            )
        }
    }

    private fun createCollapsedView(): View {
        val size = resources.getDimensionPixelSize(R.dimen.floating_button_size)

        val container = FrameLayout(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.WRAP_CONTENT
            )
        }

        val backgroundDrawable = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            colors = getStateColors(currentState)
        }

        val background = LinearLayout(this).apply {
            layoutParams = FrameLayout.LayoutParams(size, size)
            this.background = backgroundDrawable
            elevation = 6f
        }
        collapsedBackground = backgroundDrawable

        val emojiText = TextView(this).apply {
            text = "\uD83E\uDD16"
            textSize = 22f
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(size, size)
        }
        collapsedEmoji = emojiText

        container.addView(background)
        container.addView(emojiText)
        return container
    }

    private fun addViewToWindow(view: View?) {
        if (view == null) {
            return
        }

        val layoutParams = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.END
            x = 16
            y = (100 * resources.displayMetrics.density).toInt()
        }

        try {
            windowManager?.addView(view, layoutParams)
        } catch (e: Exception) {
            Log.e(TAG, "addViewToWindow failed", e)
        }
    }
}
