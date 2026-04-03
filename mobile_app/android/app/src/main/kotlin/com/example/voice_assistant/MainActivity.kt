package com.example.voice_assistant

import android.Manifest
import android.app.KeyguardManager
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.AudioTrack
import android.view.WindowManager
import android.os.IBinder
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.FlutterInjector
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*
import kotlinx.coroutines.channels.Channel
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import kotlin.coroutines.cancellation.CancellationException

class MainActivity : FlutterActivity() {
    private val TAG = "MainActivity"
    private val CHANNEL = "com.example.voice_assistant/llm"
    private val AUDIO_CHANNEL = "com.example.voice_assistant/audio"
    private val ASSET_CHANNEL = "com.example.voice_assistant/assets"
    private val FLOATING_OVERLAY_EVENT_CHANNEL = "com.xiaoji/floating_overlay_event"
    private val FLOATING_OVERLAY_METHOD_CHANNEL = "com.xiaoji/floating_overlay_method"

    private lateinit var llmBridge: LLMBridge
    private val scope = CoroutineScope(Dispatchers.Main + SupervisorJob())

    // 悬浮窗相关
    private var floatingOverlayService: FloatingOverlayService? = null
    private var isFloatingOverlayServiceBound: Boolean = false
    private var floatingEventChannel: EventChannel? = null
    private var floatingMethodChannel: MethodChannel? = null
    // 待执行的悬浮窗操作队列（服务未绑定时排队）
    private val pendingFloatingActions = mutableListOf<String>()

    // 音频播放相关
    private var audioTrack: AudioTrack? = null
    private var audioPlayerJob: Job? = null
    private var playbackSemaphore: CompletableDeferred<Boolean>? = null
    private val audioTrackLock = Any()
    private var pcmStreamChannel: Channel<ByteArray>? = null
    private var pcmStreamJob: Job? = null
    private var pcmStreamBytesWritten: Long = 0L
    private var pcmStreamSampleRate: Int = 24000
    private var pcmStreamChannels: Int = 1

    // AudioFocus 管理
    private var audioFocusRequest: AudioFocusRequest? = null

    private fun requestAudioFocusForPlayback() {
        val audioManager = getSystemService(AUDIO_SERVICE) as AudioManager
        val focusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            .setAcceptsDelayedFocusGain(false)
            .build()
        audioFocusRequest = focusRequest
        audioManager.requestAudioFocus(focusRequest)
    }

    private fun abandonAudioFocusForPlayback() {
        val focusRequest = audioFocusRequest ?: return
        val audioManager = getSystemService(AUDIO_SERVICE) as AudioManager
        audioManager.abandonAudioFocusRequest(focusRequest)
        audioFocusRequest = null
        // 强制重置音频模式，确保系统音频路由恢复到正常录音状态
        audioManager.mode = AudioManager.MODE_NORMAL
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        llmBridge = LLMBridge(this)

        // 初始化悬浮窗通道
        initFloatingOverlayChannels(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "loadModel" -> {
                    val modelPath = call.argument<String>("modelPath")
                    val systemPrompt = call.argument<String>("systemPrompt") ?: ""
                    if (modelPath != null) {
                        scope.launch(Dispatchers.Default) {
                            try {
                                val success = llmBridge.loadModel(modelPath, systemPrompt)
                                withContext(Dispatchers.Main) {
                                    result.success(success)
                                }
                            } catch (e: Exception) {
                                withContext(Dispatchers.Main) {
                                    result.error("LOAD_MODEL_ERROR", e.message, null)
                                }
                            }
                        }
                    } else {
                        result.error("INVALID_ARGUMENT", "模型路径不能为空", null)
                    }
                }
                "prepareBuiltinModel" -> {
                    val assetPath = call.argument<String>("assetPath")
                    val fileName = call.argument<String>("fileName") ?: "model.gguf"
                    if (assetPath.isNullOrBlank()) {
                        result.error("INVALID_ARGUMENT", "assetPath 不能为空", null)
                    } else {
                        scope.launch(Dispatchers.IO) {
                            try {
                                val preparedPath = prepareBuiltinModelAsset(assetPath, fileName)
                                withContext(Dispatchers.Main) {
                                    result.success(preparedPath)
                                }
                            } catch (e: Exception) {
                                withContext(Dispatchers.Main) {
                                    result.error("PREPARE_MODEL_ERROR", e.message, null)
                                }
                            }
                        }
                    }
                }
                "generate" -> {
                    val userInput = call.argument<String>("userInput") ?: ""
                    scope.launch(Dispatchers.Default) {
                        try {
                            val response = llmBridge.generate(userInput)
                            withContext(Dispatchers.Main) {
                                result.success(response)
                            }
                        } catch (e: Exception) {
                            withContext(Dispatchers.Main) {
                                result.error("GENERATION_ERROR", e.message, null)
                            }
                        }
                    }
                }
                "destroy" -> {
                    llmBridge.destroy()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ASSET_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "prepareSenseVoiceModel" -> {
                    scope.launch(Dispatchers.IO) {
                        try {
                            val modelDir = prepareSenseVoiceAssets()
                            withContext(Dispatchers.Main) {
                                result.success(modelDir)
                            }
                        } catch (e: Exception) {
                            withContext(Dispatchers.Main) {
                                result.error("PREPARE_SENSEVOICE_ERROR", e.message, null)
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 注册音频播放 Plugin
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "playAudio" -> {
                    val filePath = call.argument<String>("filePath")
                    if (filePath != null) {
                        playWavFile(filePath, result)
                    } else {
                        result.error("INVALID_PATH", "音频文件路径不能为空", null)
                    }
                }
                "playPcm16" -> {
                    val pcmBytes = call.argument<ByteArray>("pcmBytes")
                    val sampleRate = call.argument<Int>("sampleRate") ?: 24000
                    val channels = call.argument<Int>("channels") ?: 1
                    if (pcmBytes == null || pcmBytes.isEmpty()) {
                        result.error("INVALID_AUDIO", "pcmBytes is empty", null)
                    } else {
                        playPcm16(pcmBytes, sampleRate, channels, result)
                    }
                }
                "startPcmStream" -> {
                    val sampleRate = call.argument<Int>("sampleRate") ?: 24000
                    val channels = call.argument<Int>("channels") ?: 1
                    startPcmStream(sampleRate, channels, result)
                }
                "appendPcmStream" -> {
                    val pcmBytes = call.argument<ByteArray>("pcmBytes")
                    if (pcmBytes == null || pcmBytes.isEmpty()) {
                        result.error("INVALID_AUDIO", "pcmBytes is empty", null)
                    } else {
                        appendPcmStream(pcmBytes, result)
                    }
                }
                "finishPcmStream" -> {
                    finishPcmStream(result)
                }
                "stopAudio" -> {
                    stopAudioPlayback()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * 播放 WAV 音频文件
     */
    private fun playWavFile(filePath: String, result: MethodChannel.Result) {
        // 如果已有播放正在进行，直接中断旧播放并切到最新请求。
        // 对唤醒场景来说，最新的一次反馈优先级更高。
        val currentSemaphore = playbackSemaphore
        if (currentSemaphore != null && !currentSemaphore.isCompleted) {
            android.util.Log.d("AudioPlayback", "已有播放在进行，停止旧播放并切换到新请求: $filePath")
            currentSemaphore.complete(false)
            stopAudioPlayback()
        }

        // 创建新的信号量
        val newSemaphore = CompletableDeferred<Boolean>()
        playbackSemaphore = newSemaphore

        // 取消之前的播放
        audioPlayerJob?.cancel()
        stopAudioPlayback()

        audioPlayerJob = scope.launch(Dispatchers.IO) {
            var localTrack: AudioTrack? = null
            try {
                requestAudioFocusForPlayback()

                val file = File(filePath)
                if (!file.exists()) {
                    withContext(Dispatchers.Main) {
                        result.error("FILE_NOT_FOUND", "音频文件不存在: $filePath", null)
                    }
                    newSemaphore.complete(false)
                    return@launch
                }

                val randomAccessFile = RandomAccessFile(file, "r")

                // 读取 WAV 文件头
                val header = ByteArray(44)
                randomAccessFile.readFully(header)

                // 解析 WAV 头
                val sampleRate = readInt32(header, 24)
                val bitsPerSample = readInt16(header, 34)
                val numChannels = readInt16(header, 22)

                // 创建 AudioTrack
                val audioFormat = when (bitsPerSample) {
                    16 -> AudioFormat.ENCODING_PCM_16BIT
                    8 -> AudioFormat.ENCODING_PCM_8BIT
                    else -> {
                        withContext(Dispatchers.Main) {
                            result.error("UNSUPPORTED_FORMAT", "不支持的音频格式: $bitsPerSample bits", null)
                        }
                        newSemaphore.complete(false)
                        return@launch
                    }
                }

                val channelConfig = if (numChannels == 1) {
                    AudioFormat.CHANNEL_OUT_MONO
                } else {
                    AudioFormat.CHANNEL_OUT_STEREO
                }
                val dataSize = (file.length() - 44L).coerceAtLeast(0L)
                val bytesPerFrame = ((bitsPerSample / 8) * numChannels).coerceAtLeast(1)
                val playbackDurationMs = if (sampleRate > 0) {
                    ((dataSize * 1000L) / (sampleRate.toLong() * bytesPerFrame.toLong())).coerceAtLeast(0L)
                } else {
                    0L
                }

                val bufferSize = AudioTrack.getMinBufferSize(sampleRate, channelConfig, audioFormat)
                if (bufferSize <= 0) {
                    withContext(Dispatchers.Main) {
                        result.error("INVALID_BUFFER_SIZE", "无效音频缓冲区: $bufferSize", null)
                    }
                    if (!newSemaphore.isCompleted) {
                        newSemaphore.complete(false)
                    }
                    return@launch
                }

                localTrack = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setSampleRate(sampleRate)
                            .setEncoding(audioFormat)
                            .setChannelMask(channelConfig)
                            .build()
                    )
                    .setBufferSizeInBytes(bufferSize)
                    .build()

                synchronized(audioTrackLock) {
                    audioTrack = localTrack
                }
                localTrack.play()

                // 读取并播放音频数据
                val buffer = ByteArray(bufferSize)
                var bytesRead = 0
                try {
                    while (isActive && randomAccessFile.read(buffer).also { bytesRead = it } > 0) {
                        val wrote = localTrack.write(buffer, 0, bytesRead)
                        if (wrote < 0) {
                            throw IllegalStateException("AudioTrack 写入失败: $wrote")
                        }
                    }
                } finally {
                    randomAccessFile.close()
                }

                // AudioTrack 在流式播放下不会自动切到 STOPPED，这里按音频时长等待，
                // 避免播放已结束但状态仍停留在 PLAYING，导致后续请求被误判为占用中。
                localTrack.let { track ->
                    track.flush()
                    delay(playbackDurationMs + 120L)
                }

                safeStopAndReleaseAudioTrack(localTrack)
                synchronized(audioTrackLock) {
                    if (audioTrack === localTrack) {
                        audioTrack = null
                    }
                }

                // 仅清理一次性的 TTS 临时文件，保留欢迎语缓存文件。
                if (file.name.startsWith("tts_")) {
                    try {
                        file.delete()
                    } catch (e: Exception) {
                        // 忽略删除错误
                    }
                }

                withContext(Dispatchers.Main) {
                    result.success(true)
                }
                if (!newSemaphore.isCompleted) {
                    newSemaphore.complete(true)
                }
            } catch (e: CancellationException) {
                safeStopAndReleaseAudioTrack(localTrack)
                synchronized(audioTrackLock) {
                    if (audioTrack === localTrack) {
                        audioTrack = null
                    }
                }
                if (!newSemaphore.isCompleted) {
                    newSemaphore.complete(false)
                }
            } catch (e: Exception) {
                safeStopAndReleaseAudioTrack(localTrack)
                synchronized(audioTrackLock) {
                    if (audioTrack === localTrack) {
                        audioTrack = null
                    }
                }
                withContext(Dispatchers.Main) {
                    result.error("PLAYBACK_ERROR", e.message, null)
                }
                if (!newSemaphore.isCompleted) {
                    newSemaphore.complete(false)
                }
            } finally {
                abandonAudioFocusForPlayback()
                if (playbackSemaphore === newSemaphore) {
                    playbackSemaphore = null
                }
            }
        }
    }

    private fun playPcm16(
        pcmBytes: ByteArray,
        sampleRate: Int,
        channels: Int,
        result: MethodChannel.Result
    ) {
        val currentSemaphore = playbackSemaphore
        if (currentSemaphore != null && !currentSemaphore.isCompleted) {
            result.success(false)
            return
        }

        val newSemaphore = CompletableDeferred<Boolean>()
        playbackSemaphore = newSemaphore

        audioPlayerJob?.cancel()
        stopAudioPlayback()

        audioPlayerJob = scope.launch(Dispatchers.IO) {
            var localTrack: AudioTrack? = null
            try {
                requestAudioFocusForPlayback()

                val channelConfig =
                    if (channels <= 1) AudioFormat.CHANNEL_OUT_MONO else AudioFormat.CHANNEL_OUT_STEREO
                val audioFormat = AudioFormat.ENCODING_PCM_16BIT
                val bufferSize = AudioTrack.getMinBufferSize(sampleRate, channelConfig, audioFormat)
                if (bufferSize <= 0) {
                    withContext(Dispatchers.Main) {
                        result.error("INVALID_BUFFER_SIZE", "invalid buffer size: $bufferSize", null)
                    }
                    newSemaphore.complete(false)
                    return@launch
                }

                localTrack = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setSampleRate(sampleRate)
                            .setEncoding(audioFormat)
                            .setChannelMask(channelConfig)
                            .build()
                    )
                    .setBufferSizeInBytes(bufferSize)
                    .build()

                synchronized(audioTrackLock) {
                    audioTrack = localTrack
                }
                localTrack.play()

                var offset = 0
                while (isActive && offset < pcmBytes.size) {
                    val toWrite = minOf(bufferSize, pcmBytes.size - offset)
                    val wrote = localTrack.write(pcmBytes, offset, toWrite, AudioTrack.WRITE_BLOCKING)
                    if (wrote < 0) {
                        throw IllegalStateException("AudioTrack write failed: $wrote")
                    }
                    offset += wrote
                }

                val bytesPerSample = 2
                val frameCount = pcmBytes.size / (bytesPerSample * maxOf(1, channels))
                val waitMs = ((frameCount * 1000L) / sampleRate).coerceAtMost(20_000L)
                delay(waitMs + 30L)

                safeStopAndReleaseAudioTrack(localTrack)
                synchronized(audioTrackLock) {
                    if (audioTrack === localTrack) {
                        audioTrack = null
                    }
                }
                withContext(Dispatchers.Main) {
                    result.success(true)
                }
                if (!newSemaphore.isCompleted) {
                    newSemaphore.complete(true)
                }
            } catch (e: CancellationException) {
                safeStopAndReleaseAudioTrack(localTrack)
                synchronized(audioTrackLock) {
                    if (audioTrack === localTrack) {
                        audioTrack = null
                    }
                }
                if (!newSemaphore.isCompleted) {
                    newSemaphore.complete(false)
                }
            } catch (e: Exception) {
                safeStopAndReleaseAudioTrack(localTrack)
                synchronized(audioTrackLock) {
                    if (audioTrack === localTrack) {
                        audioTrack = null
                    }
                }
                withContext(Dispatchers.Main) {
                    result.error("PLAYBACK_ERROR", e.message, null)
                }
                if (!newSemaphore.isCompleted) {
                    newSemaphore.complete(false)
                }
            } finally {
                abandonAudioFocusForPlayback()
                if (playbackSemaphore === newSemaphore) {
                    playbackSemaphore = null
                }
            }
        }
    }

    /**
     * 停止音频播放
     */
    private fun startPcmStream(
        sampleRate: Int,
        channels: Int,
        result: MethodChannel.Result
    ) {
        try {
            stopAudioPlayback()
            requestAudioFocusForPlayback()

            val channelConfig =
                if (channels <= 1) AudioFormat.CHANNEL_OUT_MONO else AudioFormat.CHANNEL_OUT_STEREO
            val audioFormat = AudioFormat.ENCODING_PCM_16BIT
            val bufferSize = AudioTrack.getMinBufferSize(sampleRate, channelConfig, audioFormat)
            if (bufferSize <= 0) {
                result.error("INVALID_BUFFER_SIZE", "invalid buffer size: $bufferSize", null)
                return
            }

            val playbackBufferSize = maxOf(bufferSize * 6, 48 * 1024)
            val startupThresholdBytes = maxOf(playbackBufferSize * 3 / 4, 24 * 1024)

            val track = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setSampleRate(sampleRate)
                        .setEncoding(audioFormat)
                        .setChannelMask(channelConfig)
                        .build()
                )
                .setBufferSizeInBytes(playbackBufferSize)
                .build()

            val streamChannel = Channel<ByteArray>(Channel.UNLIMITED)
            pcmStreamBytesWritten = 0L
            pcmStreamSampleRate = sampleRate
            pcmStreamChannels = channels
            pcmStreamChannel = streamChannel

            synchronized(audioTrackLock) {
                audioTrack = track
            }

            pcmStreamJob = scope.launch(Dispatchers.IO) {
                var playbackStarted = false
                val startupBuffer = ArrayList<Byte>(playbackBufferSize)

                try {
                    for (chunk in streamChannel) {
                        if (!playbackStarted) {
                            startupBuffer.addAll(chunk.toList())
                            if (startupBuffer.size < startupThresholdBytes) {
                                continue
                            }

                            val bufferedBytes = startupBuffer.toByteArray()
                            var startupOffset = 0
                            while (isActive && startupOffset < bufferedBytes.size) {
                                val wrote = track.write(
                                    bufferedBytes,
                                    startupOffset,
                                    bufferedBytes.size - startupOffset,
                                    AudioTrack.WRITE_BLOCKING,
                                )
                                if (wrote < 0) {
                                    throw IllegalStateException("AudioTrack write failed: $wrote")
                                }
                                startupOffset += wrote
                                pcmStreamBytesWritten += wrote.toLong()
                            }
                            startupBuffer.clear()
                            track.play()
                            playbackStarted = true
                            continue
                        }

                        var offset = 0
                        while (isActive && offset < chunk.size) {
                            val wrote = track.write(
                                chunk,
                                offset,
                                chunk.size - offset,
                                AudioTrack.WRITE_BLOCKING,
                            )
                            if (wrote < 0) {
                                throw IllegalStateException("AudioTrack write failed: $wrote")
                            }
                            offset += wrote
                            pcmStreamBytesWritten += wrote.toLong()
                        }
                    }

                    if (!playbackStarted && startupBuffer.isNotEmpty()) {
                        val bufferedBytes = startupBuffer.toByteArray()
                        var startupOffset = 0
                        while (isActive && startupOffset < bufferedBytes.size) {
                            val wrote = track.write(
                                bufferedBytes,
                                startupOffset,
                                bufferedBytes.size - startupOffset,
                                AudioTrack.WRITE_BLOCKING,
                            )
                            if (wrote < 0) {
                                throw IllegalStateException("AudioTrack write failed: $wrote")
                            }
                            startupOffset += wrote
                            pcmStreamBytesWritten += wrote.toLong()
                        }
                        startupBuffer.clear()
                        track.play()
                        playbackStarted = true
                    }

                    val bytesPerSample = 2
                    val frameCount =
                        pcmStreamBytesWritten / (bytesPerSample.toLong() * maxOf(1, pcmStreamChannels).toLong())
                    val waitMs = ((frameCount * 1000L) / pcmStreamSampleRate.toLong()).coerceAtMost(20_000L)
                    delay(waitMs + 30L)
                } finally {
                    safeStopAndReleaseAudioTrack(track)
                    synchronized(audioTrackLock) {
                        if (audioTrack === track) {
                            audioTrack = null
                        }
                    }
                }
            }

            result.success(true)
        } catch (e: Exception) {
            stopAudioPlayback()
            result.error("STREAM_START_ERROR", e.message, null)
        }
    }

    private fun appendPcmStream(pcmBytes: ByteArray, result: MethodChannel.Result) {
        val streamChannel = pcmStreamChannel
        if (streamChannel == null || streamChannel.isClosedForSend) {
            result.error("STREAM_NOT_STARTED", "pcm stream has not started", null)
            return
        }

        val offered = streamChannel.trySend(pcmBytes)
        if (offered.isSuccess) {
            result.success(true)
        } else {
            result.error("STREAM_APPEND_ERROR", "failed to enqueue pcm chunk", null)
        }
    }

    private fun finishPcmStream(result: MethodChannel.Result) {
        val streamChannel = pcmStreamChannel
        val streamJob = pcmStreamJob

        pcmStreamChannel = null
        streamChannel?.close()

        if (streamJob == null) {
            result.success(true)
            return
        }

        scope.launch(Dispatchers.IO) {
            try {
                streamJob.join()
                withContext(Dispatchers.Main) {
                    result.success(true)
                }
            } catch (e: CancellationException) {
                withContext(Dispatchers.Main) {
                    result.success(false)
                }
            } catch (e: Exception) {
                withContext(Dispatchers.Main) {
                    result.error("STREAM_FINISH_ERROR", e.message, null)
                }
            } finally {
                pcmStreamJob = null
                pcmStreamBytesWritten = 0L
                abandonAudioFocusForPlayback()
            }
        }
    }

    private fun stopAudioPlayback() {
        pcmStreamChannel?.close()
        pcmStreamChannel = null
        pcmStreamJob?.cancel()
        pcmStreamJob = null
        pcmStreamBytesWritten = 0L
        audioPlayerJob?.cancel()
        synchronized(audioTrackLock) {
            safeStopAndReleaseAudioTrack(audioTrack)
            audioTrack = null
        }
        abandonAudioFocusForPlayback()
    }

    private fun safeStopAndReleaseAudioTrack(track: AudioTrack?) {
        if (track == null) return
        try {
            if (track.playState == AudioTrack.PLAYSTATE_PLAYING) {
                track.stop()
            }
        } catch (_: Exception) {
        }
        try {
            track.release()
        } catch (_: Exception) {
        }
    }

    /**
     * 从字节数组读取 16 位整数（小端序）
     */
    private fun readInt16(data: ByteArray, offset: Int): Int {
        return (data[offset].toInt() and 0xFF) or
                ((data[offset + 1].toInt() and 0xFF) shl 8)
    }

    /**
     * 从字节数组读取 32 位整数（小端序）
     */
    private fun readInt32(data: ByteArray, offset: Int): Int {
        return (data[offset].toInt() and 0xFF) or
                ((data[offset + 1].toInt() and 0xFF) shl 8) or
                ((data[offset + 2].toInt() and 0xFF) shl 16) or
                ((data[offset + 3].toInt() and 0xFF) shl 24)
    }

    /**
     * 初始化悬浮窗通道
     */
    private fun initFloatingOverlayChannels(flutterEngine: FlutterEngine) {
        // 创建 EventChannel
        floatingEventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, FLOATING_OVERLAY_EVENT_CHANNEL)

        // 创建 MethodChannel
        floatingMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FLOATING_OVERLAY_METHOD_CHANNEL)

        // 设置 MethodChannel 处理器
        floatingMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    startFloatingOverlayService()
                    result.success(true)
                }
                "stopService" -> {
                    stopFloatingOverlayService()
                    result.success(true)
                }
                "showUI" -> {
                    android.util.Log.d(TAG, "MainActivity received showUI, floatingOverlayService=$floatingOverlayService")
                    if (floatingOverlayService != null) {
                        floatingOverlayService?.showFloatingUI()
                    } else {
                        pendingFloatingActions.add("showUI")
                        android.util.Log.d(TAG, "服务未绑定，showUI 加入队列，当前队列: ${pendingFloatingActions.size}")
                    }
                    result.success(true)
                }
                "hideUI" -> {
                    if (floatingOverlayService != null) {
                        floatingOverlayService?.hideFloatingUI()
                    } else {
                        pendingFloatingActions.add("hideUI")
                    }
                    result.success(true)
                }
                "checkOverlayPermission" -> {
                    val hasPermission = checkOverlayPermission()
                    result.success(hasPermission)
                }
                "requestOverlayPermission" -> {
                    requestOverlayPermission()
                    result.success(true)
                }
                "openOverlaySettings" -> {
                    openOverlaySettings()
                    result.success(true)
                }
                "wakeScreen" -> {
                    android.util.Log.d(TAG, "MainActivity received wakeScreen, floatingOverlayService=$floatingOverlayService")
                    wakeScreen()
                    result.success(true)
                }
                "statusUpdate" -> {
                    val status = call.argument<String>("status")
                    val data = call.argument<String>("data")
                    android.util.Log.d("FloatingOverlay", "收到状态更新：$status, data: $data")
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        // 注意：不在这里自动启动服务，等 Flutter 端明确调用 startService 时才启动
        // 这样可以确保 RECORD_AUDIO 等权限已经授予
    }

    /**
     * 启动悬浮窗服务
     */
    private fun startFloatingOverlayService() {
        // Android 14+ 要求 FOREGROUND_SERVICE_MICROPHONE 类型需要 RECORD_AUDIO 权限
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                android.util.Log.w("FloatingOverlay", "RECORD_AUDIO 权限未授予，无法启动悬浮窗服务")
                return
            }
        }

        val intent = Intent(this, FloatingOverlayService::class.java)
        startService(intent)

        // 绑定服务
        if (!isFloatingOverlayServiceBound) {
            isFloatingOverlayServiceBound =
                bindService(intent, serviceConnection, android.content.Context.BIND_AUTO_CREATE)
        }
    }

    /**
     * 停止悬浮窗服务
     */
    private fun stopFloatingOverlayService() {
        val intent = Intent(this, FloatingOverlayService::class.java)
        stopService(intent)
        if (isFloatingOverlayServiceBound) {
            try {
                unbindService(serviceConnection)
            } catch (_: IllegalArgumentException) {
            } finally {
                isFloatingOverlayServiceBound = false
            }
        }
        floatingOverlayService = null
    }

    /**
     * 服务连接回调
     */
    private val serviceConnection = object : android.content.ServiceConnection {
        override fun onServiceConnected(name: android.content.ComponentName?, service: IBinder?) {
            val binder = service as FloatingOverlayService.LocalBinder
            isFloatingOverlayServiceBound = true
            floatingOverlayService = binder.getService()

            // 设置通道到服务
            floatingEventChannel?.let { channel ->
                floatingOverlayService?.setEventChannel(channel)
            }
            floatingMethodChannel?.let { channel ->
                floatingOverlayService?.setMethodChannel(channel)
            }

            android.util.Log.d("FloatingOverlay", "服务已绑定，执行 ${pendingFloatingActions.size} 个待处理操作")
            // 处理队列中的操作
            for (action in pendingFloatingActions) {
                when (action) {
                    "showUI" -> floatingOverlayService?.showFloatingUI()
                    "hideUI" -> floatingOverlayService?.hideFloatingUI()
                    "wakeScreen" -> wakeScreen()
                }
            }
            pendingFloatingActions.clear()
        }

        override fun onServiceDisconnected(name: android.content.ComponentName?) {
            isFloatingOverlayServiceBound = false
            floatingOverlayService = null
            android.util.Log.d("FloatingOverlay", "服务已断开")
        }
    }

    /**
     * 检查悬浮窗权限
     */
    private fun checkOverlayPermission(): Boolean {
        return if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
            android.provider.Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    /**
     * 请求悬浮窗权限
     */
    private fun requestOverlayPermission() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
            if (!android.provider.Settings.canDrawOverlays(this)) {
                val intent = android.content.Intent(
                    android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    android.net.Uri.parse("package:$packageName")
                )
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
            }
        }
    }

    /**
     * 打开悬浮窗设置页
     */
    private fun openOverlaySettings() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
            if (!android.provider.Settings.canDrawOverlays(this)) {
                val intent = android.content.Intent(
                    android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    android.net.Uri.parse("package:$packageName")
                )
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
            }
        }
    }

    /**
     * 点亮屏幕并解锁
     */
    private fun wakeScreen() {
        android.util.Log.d(TAG, "wakeScreen 被调用")
        if (isDeviceLocked()) {
            android.util.Log.d(TAG, "设备处于锁屏状态，交给前台服务执行亮屏和锁屏展示")
            val intent = Intent(this, FloatingOverlayService::class.java).apply {
                action = "ACTION_WAKE_SCREEN"
            }
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                ContextCompat.startForegroundService(this, intent)
            } else {
                startService(intent)
            }
            return
        }

        runOnUiThread {
            window.addFlags(
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            )
            // Android O+ 需要这些
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O_MR1) {
                setShowWhenLocked(true)
                setTurnScreenOn(true)
            }
            android.util.Log.d(TAG, "屏幕已点亮")
        }
    }

    private fun isDeviceLocked(): Boolean {
        val keyguardManager = getSystemService(KeyguardManager::class.java)
        return keyguardManager?.isDeviceLocked == true
    }

    override fun onDestroy() {
        super.onDestroy()
        llmBridge.destroy()
        stopAudioPlayback()
        stopFloatingOverlayService()
        scope.cancel()
    }

    private fun prepareBuiltinModelAsset(assetPath: String, fileName: String): String {
        val modelDir = File(filesDir, "models")
        if (!modelDir.exists()) {
            modelDir.mkdirs()
        }

        val targetFile = File(modelDir, fileName)
        if (targetFile.exists() && targetFile.length() > 0L) {
            android.util.Log.d(TAG, "内置模型已存在，复用: ${targetFile.absolutePath}")
            return targetFile.absolutePath
        }

        val lookupKey = FlutterInjector.instance()
            .flutterLoader()
            .getLookupKeyForAsset(assetPath)

        android.util.Log.d(TAG, "准备复制内置模型: asset=$assetPath lookupKey=$lookupKey")
        assets.open(lookupKey).use { input ->
            targetFile.outputStream().use { output ->
                input.copyTo(output, bufferSize = 1024 * 1024)
            }
        }

        if (!targetFile.exists() || targetFile.length() <= 0L) {
            throw IllegalStateException("内置模型复制失败: ${targetFile.absolutePath}")
        }

        android.util.Log.d(TAG, "内置模型复制完成: ${targetFile.absolutePath}, size=${targetFile.length()}")
        return targetFile.absolutePath
    }

    private fun prepareSenseVoiceAssets(): String {
        val modelDir = File(filesDir, "sensevoice")
        if (!modelDir.exists()) {
            modelDir.mkdirs()
        }

        val files = listOf("model.onnx", "tokens.txt")
        val loader = FlutterInjector.instance().flutterLoader()

        for (name in files) {
            val target = File(modelDir, name)
            if (target.exists() && target.length() > 0L) {
                continue
            }

            val assetPath = "assets/models/sensevoice/$name"
            val lookupKey = loader.getLookupKeyForAsset(assetPath)
            android.util.Log.d(TAG, "复制 SenseVoice 资源: $assetPath")
            assets.open(lookupKey).use { input ->
                target.outputStream().use { output ->
                    input.copyTo(output, bufferSize = 256 * 1024)
                }
            }
        }

        return modelDir.absolutePath
    }
}
