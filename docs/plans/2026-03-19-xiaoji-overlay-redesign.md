# 小记悬浮窗唤醒模块重构计划

> **重构目标**：用真正的悬浮窗替代现有全屏 VoiceInteractionActivity，实现轻量级唤醒交互
> **版本**：v3.0（基于 sherpa-onnx AAR 完整能力分析）

---

## 一、sherpa-onnx-1.12.29.aar 能力全景

`sherpa-onnx` 是一个完整的离线语音 AI 引擎，支持以下能力，全部在 Android 本地运行，**不需要网络**：

| 类 | 功能 | 说明 |
|---|---|---|
| `KeywordSpotter` | 唤醒词检测 | 给定关键词，检测是否说出 |
| `Vad` (SileroVad) | 语音活动检测 | 检测语音开始/结束，静音自动停 |
| `OnlineRecognizer` | 流式语音识别 | 16kHz PCM → 文字 |
| `OfflineRecognizer` | 离线语音识别 | 整段音频 → 文字 |
| `KokoroTts` | TTS 语音合成 | 文字 → 音频（24kHz FloatArray） |

**关键参数（来自官方 Android 示例）：**

| 组件 | 参数 | 值 |
|------|------|-----|
| VAD | `minSilenceDurationMs` | **1500**（静音 1.5s 自动结束） |
| VAD | `maxSpeechDurationS` | 15（最长录音 15s） |
| VAD | `threshold` | 0.5（语音概率阈值） |
| VAD | 采样率 | 16000 Hz |
| ASR | 采样率 | 16000 Hz |
| TTS | 采样率 | 24000 Hz |
| 音频格式 | PCM | 16-bit, 单声道 |

**模型初始化（helper 函数）：**

```kotlin
// 从 assets 加载模型配置的官方方法
val vadConfig = getVadModelConfig(type = 0)  // Silero VAD
val kwsConfig = getKwsModelConfig(type = 0)  // 中文 Zipformer
val ttsModelDir = getTtsModelDir(type = 0)   // kokoro-v1.0
```

---

## 二、整体架构

```
┌─────────────────────────────────────────────────────────────────┐
│              WakeWordService (Kotlin, Foreground Service)         │
│                                                                   │
│  ┌──────────────────────────────────────────────────────────┐    │
│  │              AudioRecord (16kHz, 持续录音)               │    │
│  └──────────────────┬───────────────────────────────────────┘    │
│                     │                                              │
│         ┌──────────┴──────────┐                                 │
│         ▼                     ▼                                  │
│  ┌─────────────┐      ┌──────────────┐                          │
│  │KeywordSpotter│      │   Vad       │                          │
│  │  唤醒词检测  │      │(Silero VAD) │                          │
│  │             │      │             │                          │
│  │ 命中?       │      │ 1.5s静音→结束│                          │
│  └──────┬──────┘      └──────┬───────┘                          │
│         │                    │                                   │
│         ▼                    ▼                                   │
│  ┌─────────────────────────────────────────────┐                │
│  │         XiaojiOverlayWindow (悬浮窗)          │                │
│  │  WindowManager TYPE_APPLICATION_OVERLAY      │                │
│  │  状态机: idle→wakeup→recording→speaking→close │                │
│  └──────────────────┬──────────────────────────┘                │
│                     │                                              │
│                     ▼                                              │
│  ┌─────────────────────────────────────────────┐                │
│  │         OnlineRecognizer (流式 ASR)           │                │
│  │         16kHz PCM → 中文文字                  │                │
│  └──────────────────┬──────────────────────────┘                │
│                     │                                              │
│                     │ MethodChannel "xiaoji_command"              │
│                     ▼                                              │
│  ┌─────────────────────────────────────────────┐                │
│  │              Flutter 层 (AppProvider)         │                │
│  │  LlmService → 解析指令 → 执行 App 业务        │                │
│  └──────────────────┬──────────────────────────┘                │
│                     │                                              │
│                     │ MethodChannel "xiaoji_tts"                   │
│                     ▼                                              │
│  ┌─────────────────────────────────────────────┐                │
│  │         KokoroTts + AudioTrack (TTS)        │                │
│  │         文字 → 24kHz音频 → 播放              │                │
│  └─────────────────────────────────────────────┘                │
└─────────────────────────────────────────────────────────────────┘
```

---

## 三、完整交互流程

```
1. 用户说"小记"
   ↓
2. KeywordSpotter 检测到唤醒词
   ↓
3. VAD 开始接收 AudioRecord 数据
   ↓
4. XiaojiOverlayWindow 显示"我在呢"（悬浮窗 wakeup 状态）
   ↓
5. KokoroTts 播报"我在"（AudioTrack 播放）
   ↓
6. VAD 检测语音活动：
   - 用户说话 → VAD 持续接收音频
   - 1.5s 静音 → 自动结束录音
   ↓
7. OnlineRecognizer 流式 ASR → 文字
   ↓
8. MethodChannel 通知 Flutter：xiaoji_command { text: "记录一笔开支" }
   ↓
9. Flutter 层：
   - LlmService.generate(text) → [FIN] 金额|类别
   - 执行记账业务 → 数据库
   - notifyDataChanged()
   - 返回结果文本："已记录您的开支"
   ↓
10. MethodChannel 通知 Kotlin：speak("已记录您的开支")
    ↓
11. KokoroTts 播报结果（AudioTrack）
    ↓
12. 悬浮窗显示"播报完毕" 1.5s → 缩略为 32dp 小球 → 5s 后自动销毁
    ↓
13. WakeWordService 恢复后台监听（重新启动 AudioRecord 循环）
```

---

## 四、实施步骤

### 阶段一：悬浮窗核心（Kotlin）

#### 任务 1：创建 XiaojiOverlayWindow

**新建文件：**
- `kotlin/.../XiaojiOverlayWindow.kt`

**核心逻辑：**
```kotlin
class XiaojiOverlayWindow(private val context: Context) {
    companion object {
        @Volatile var instance: XiaojiOverlayWindow? = null
    }

    enum class State { idle, wakeup, recording, speaking, closing }
    @Volatile var currentState: State = State.idle

    private var rootView: View? = null
    private var windowManager: WindowManager? = null
    private var params: WindowManager.LayoutParams? = null

    fun show(keyword: String) {
        instance?.hide()
        instance = this

        val inflater = context.getSystemService(Context.LAYOUT_INFLATER_SERVICE) as LayoutInflater
        rootView = inflater.inflate(R.layout.xiaoji_overlay, null)
        windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager

        val screenHeight = context.resources.displayMetrics.heightPixels
        params = WindowManager.LayoutParams(
            width = WindowManager.LayoutParams.MATCH_PARENT,
            height = WindowManager.LayoutParams.WRAP_CONTENT,
            maxHeight = (screenHeight / 3).coerceAtMost(dpToPx(400)),
            type = WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            flags = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            format = PixelFormat.TRANSLUCENT,
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL,
            y = dpToPx(80)
        )

        windowManager?.addView(rootView, params)
        setState(State.wakeup)
    }

    fun setState(state: State) {
        currentState = state
        // 更新悬浮窗 UI（图标、文案、动画）
    }

    fun hide() {
        try {
            rootView?.let { windowManager?.removeView(it) }
        } catch (e: Exception) { }
        rootView = null
        currentState = State.idle
        instance = null
    }

    private fun dpToPx(dp: Int): Int = (dp * context.resources.displayMetrics.density).toInt()
}
```

#### 任务 2：悬浮窗布局

**新建文件：**
- `res/layout/xiaoji_overlay.xml`
- `res/drawable/xiaoji_bg_rounded.xml`
- `res/values/xiaoji_colors.xml`

**布局结构：**
```
根布局 CardView（圆角16dp，背景 #E8F4FD）
├── 拖动手柄（顶部灰色条）
├── 主体区域
│   ├── 左侧：动画图标（脉冲/麦克风/加载/波形）
│   └── 右侧：状态文案 + 录音计时
└── 底部进度条（recording 态显示）
```

**状态对应 UI：**

| 状态 | 图标 | 文案 |
|------|------|------|
| wakeup | 小鸡 + 脉冲动画 | "我在呢" |
| recording | 麦克风 + 呼吸动画 | "正在听..." |
| speaking | 波形动画 | 播报文案 |

#### 任务 3：悬浮窗状态机

```kotlin
// 悬浮窗状态与 Flutter 的通信协议
// Flutter → Kotlin (MethodChannel: xiaoji_overlay)
overlayChannel.invokeMethod('updateState', {
    state: 'recording' | 'speaking' | 'closing',
    text: '正在听...',
    progress: 0.5,
})

// Kotlin → Flutter (MethodChannel: xiaoji_command)
commandChannel.invokeMethod('onVoiceText', { text: '记录一笔开支' })
commandChannel.invokeMethod('onTtsComplete', {})
```

---

### 阶段二：重构 WakeWordService

#### 任务 4：唤醒命中后展示悬浮窗 + 启动录音链路

**修改文件：** `kotlin/.../WakeWordService.kt`

**改动：**
1. 唤醒命中后，调用 `XiaojiOverlayWindow.show()` 而非启动 `VoiceInteractionActivity`
2. 发送广播或直接调用，启动 VadRecorder
3. 新增震动反馈：`Vibrator.vibrate(20ms)`

```kotlin
// sendWakeWordBroadcast 中改为：
private fun sendWakeWordBroadcast(keyword: String) {
    isPaused = true
    audioRecord?.stop()
    audioRecord = null

    // 震动 20ms
    val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
    vibrator.vibrate(VibrationEffect.createOneShot(20, VibrationEffect.DEFAULT_AMPLITUDE))

    // 显示悬浮窗
    XiaojiOverlayWindow(context).show(keyword)

    // 启动 VAD 录音链路
    val intent = Intent(this, VadRecorderService::class.java)
    startService(intent)
}
```

#### 任务 5：创建 VadRecorderService（VAD + ASR 主控制器）

**新建文件：** `kotlin/.../VadRecorderService.kt`

**核心逻辑：**
```kotlin
class VadRecorderService : Service() {
    private lateinit var vad: Vad
    private lateinit var asr: OnlineRecognizer
    private var audioRecord: AudioRecord? = null
    private val sampleRate = 16000

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        initModels()
        startRecording()
        return START_NOT_STICKY
    }

    private fun initModels() {
        val vadConfig = getVadModelConfig(0)  // Silero VAD
        vad = Vad(this.assets, vadConfig)

        val asrConfig = getOnlineRecognizerConfig(0)  // SenseVoice/Paraformer
        asr = OnlineRecognizer(this.assets, asrConfig)
    }

    private fun startRecording() {
        // 启动 AudioRecord
        audioRecord = AudioRecord(
            MediaRecorder.AudioSource.MIC,
            sampleRate,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            bufferSize
        )
        audioRecord?.startRecording()

        // 通知悬浮窗开始录音
        XiaojiOverlayWindow.instance?.setState(State.recording)
        // 通知 Flutter 开始录音 UI
        commandChannel.invokeMethod('onRecordingStart', {})

        thread {
            processAudio()
        }
    }

    private fun processAudio() {
        val buffer = ShortArray(bufferSize)
        while (audioRecord != null) {
            val count = audioRecord?.read(buffer, 0, buffer.size) ?: break
            if (count <= 0) continue

            // 转换为 FloatArray
            val samples = FloatArray(count) { buffer[it] / 32768.0f }

            // VAD 接收音频
            vad.acceptWaveform(samples)
            while (!vad.empty()) {
                val segment = vad.front()
                val speechSamples = segment.samples

                // ASR 流式识别
                asr.acceptWaveform(speechSamples, sampleRate)
                while (asr.isReady(stream)) {
                    asr.decode(stream)
                    val text = asr.getResult(stream).text
                    if (text.isNotBlank()) {
                        // 发送给 Flutter
                        commandChannel.invokeMethod('onVoiceText', mapOf('text' to text))
                    }
                }

                vad.pop()
            }
        }
    }

    override fun onDestroy() {
        audioRecord?.stop()
        audioRecord?.release()
        vad.release()
        asr.release()
    }
}
```

---

### 阶段三：Flutter 层集成

#### 任务 6：MethodChannel 双向通信

**修改文件：** `WakeWordService.kt` 和 `WakeWordService.dart`

**Dart 端：**
```dart
// 新增 channel
static const _commandChannel = MethodChannel('com.example.voice_assistant/xiaoji_command');

// 监听 Kotlin 发来的语音文字
_commandChannel.setMethodCallHandler((call) async {
    switch (call.method) {
        case 'onVoiceText':
            final text = call.arguments['text'] as String;
            await _handleVoiceCommand(text);
            break;
        case 'onRecordingStart':
            overlayChannel.invokeMethod('updateState', {'state': 'recording'});
            break;
    }
});

Future<void> _handleVoiceCommand(String text) async {
    overlayChannel.invokeMethod('updateState', {'state': 'processing'});

    // LLM 解析
    final llmResponse = await _llmService.generate(text);
    final cmdType = _parseCommandType(llmResponse);

    String ttsText;
    switch (cmdType) {
        case 'ledger':
            await _executeLedger(llmResponse);
            ttsText = '已记录您的开支';
        case 'todo':
            await _executeTodo(llmResponse);
            ttsText = '已添加待办事项';
        case 'note':
            await _executeNote(llmResponse);
            ttsText = '已保存笔记';
        case 'query':
            final result = await _executeQuery(llmResponse);
            ttsText = '已查到${result.summary}，共${result.count}条';
        default:
            ttsText = '已收到';
    }

    notifyDataChanged();

    // 通知 Kotlin 播报 TTS
    commandChannel.invokeMethod('speak', {'text': ttsText});
    overlayChannel.invokeMethod('updateState', {'state': 'speaking', 'text': ttsText});
}
```

**Kotlin 端（VadRecorderService 中）：**
```kotlin
private val commandChannel = MethodChannel(
    FlutterEngine(this).dartExecutor.binaryMessenger,
    "com.example.voice_assistant/xiaoji_command"
)

commandChannel.setMethodCallHandler { call, result ->
    when (call.method) {
        "speak" -> {
            val text = call.argument<String>("text") ?: return@setMethodCallHandler
            speakText(text)
            result.success(null)
        }
    }
}

private fun speakText(text: String) {
    val tts = KokoroTts(
        assetManager = assets,
        modelDir = "kokoro-v1.0",
        speed = 1.0f
    )
    val audioData = tts.generate(text)
    playAudio(audioData.samples, audioData.sampleRate)
}

private fun playAudio(samples: FloatArray, sampleRate: Int) {
    val audioTrack = AudioTrack.Builder()
        .setAudioFormat(AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setSampleRate(sampleRate)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
        .build()

    val shortSamples = ShortArray(samples.size) { (samples[it] * 32767).toInt().toShort() }
    audioTrack.play()
    audioTrack.write(shortSamples, 0, shortSamples.size)
    audioTrack.stop()
    audioTrack.release()
}
```

---

### 阶段四：清理旧代码

#### 任务 7：移除 VoiceInteractionActivity

**修改 AndroidManifest.xml：**
```xml
<!-- 注释掉 VoiceInteractionActivity -->
<!-- <activity android:name=".VoiceInteractionActivity" ... /> -->

<!-- 新增 VadRecorderService -->
<service android:name=".VadRecorderService" android:exported="false" />
```

**保留但重构：**
- `WakeWordService.kt` — 唤醒命中逻辑改为显示悬浮窗
- `MainActivity.kt` — 移除 VoiceInteractionActivity 启动逻辑
- `BootReceiver.kt` — 保留开机自启

---

### 阶段五：测试

#### 任务 8：测试清单

1. ✅ 唤醒词"小记"检测（KeywordSpotter）
2. ✅ 悬浮窗显示"我在呢" + 脉冲动画
3. ✅ KokoroTts 播报"我在"（AudioTrack）
4. ✅ VAD 1.5s 静音自动结束录音
5. ✅ OnlineRecognizer 流式 ASR 识别
6. ✅ Flutter 层 LLM 解析 + App 业务执行
7. ✅ 结果 TTS 播报（KokoroTts + AudioTrack）
8. ✅ 悬浮窗缩略为 32dp 小球
9. ✅ 5s 后自动销毁
10. ✅ 多次唤醒实例管理（只保留最新悬浮窗）
11. ✅ 锁屏状态下悬浮窗显示
12. ✅ WakeWordService 恢复后台监听

---

## 五、文件清单

| 操作 | 文件路径 |
|------|---------|
| **新建** | `kotlin/.../XiaojiOverlayWindow.kt` |
| **新建** | `kotlin/.../VadRecorderService.kt` |
| **新建** | `res/layout/xiaoji_overlay.xml` |
| **新建** | `res/drawable/xiaoji_bg_rounded.xml` |
| **新建** | `res/values/xiaoji_colors.xml` |
| **修改** | `kotlin/.../WakeWordService.kt` |
| **修改** | `AndroidManifest.xml` |
| **修改** | `lib/services/wake_word_service.dart` |
| **修改** | `lib/providers/app_provider.dart` |

---

## 六、技术要点

### 麦克风生命周期管理

```
WakeWordService 后台监听（AudioRecord 循环）
    ↓ 唤醒命中
isPaused = true，AudioRecord 停止/释放
    ↓
VadRecorderService 接管麦克风（新的 AudioRecord）
    ↓
ASR 完成，Flutter 处理
    ↓
VadRecorderService 销毁
    ↓
WakeWordService 恢复监听（重新创建 AudioRecord）
```

### 悬浮窗 WindowManager 配置

```kotlin
val params = WindowManager.LayoutParams(
    type = WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,  // Android 8+
    flags = FLAG_NOT_FOCUSABLE or FLAG_LAYOUT_NO_LIMITS,
    format = PixelFormat.TRANSLUCENT,
    gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL,
    y = dpToPx(80),
    maxHeight = (screenHeight / 3).coerceAtMost(dpToPx(400))
)
```

### 锁屏兼容

当 `isKeyguardLocked` 时，悬浮窗默认在锁屏上方显示（`TYPE_APPLICATION_OVERLAY` 特性），不需要额外 FLAG。

### 唤醒词配置

只保留"小记"：
```
xiao ji @小记
```

后续在设置页添加唤醒词时：
1. 用户输入中文 → `_chineseToPinyin()` 转拼音
2. 写入 `keywords.txt`
3. 重新加载 `KeywordSpotter`
