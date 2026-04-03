import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

enum SenseVoiceVadDecision {
  none,
  firstSpeechDetected,
  stopNoSpeechTimeout,
  stopTrailingSilence,
}

class SenseVoiceVadTracker {
  SenseVoiceVadTracker({
    required this.sampleRate,
    required this.silenceThreshold,
    required this.silenceDurationMs,
    required this.maxWaitForFirstSpeechMs,
  }) : _silenceSampleCount = (silenceDurationMs * sampleRate) ~/ 1000;

  final int sampleRate;
  final double silenceThreshold;
  final int silenceDurationMs;
  final int maxWaitForFirstSpeechMs;
  final int _silenceSampleCount;

  bool speechDetected = false;
  int silenceSamples = 0;

  void reset() {
    speechDetected = false;
    silenceSamples = 0;
  }

  SenseVoiceVadDecision update({
    required double energy,
    required int samplesLength,
    required int elapsedMs,
  }) {
    if (!speechDetected) {
      if (energy >= silenceThreshold) {
        speechDetected = true;
        silenceSamples = 0;
        return SenseVoiceVadDecision.firstSpeechDetected;
      }

      if (elapsedMs >= maxWaitForFirstSpeechMs) {
        return SenseVoiceVadDecision.stopNoSpeechTimeout;
      }

      return SenseVoiceVadDecision.none;
    }

    if (energy >= silenceThreshold) {
      silenceSamples = 0;
      return SenseVoiceVadDecision.none;
    }

    silenceSamples += samplesLength;
    if (silenceSamples >= _silenceSampleCount) {
      return SenseVoiceVadDecision.stopTrailingSilence;
    }

    return SenseVoiceVadDecision.none;
  }
}

/// SenseVoice 离线语音识别服务。
class SenseVoiceService {
  static final SenseVoiceService _instance = SenseVoiceService._internal();

  factory SenseVoiceService() => _instance;

  SenseVoiceService._internal();

  static const MethodChannel _assetChannel =
      MethodChannel('com.example.voice_assistant/assets');

  static const int _sampleRate = 16000;
  static const double _silenceThreshold = 0.0025;
  static const int _silenceDurationMs = 3000;
  static const int _maxWaitForFirstSpeechMs = 3000;
  static const Duration _audioDeviceCooldown = Duration(milliseconds: 500);

  bool _isInitialized = false;
  bool _isListening = false;
  bool _wasListeningBeforePause = false;

  final _statusController = StreamController<String>.broadcast();
  final _textController = StreamController<String>.broadcast();
  final _stoppedController = StreamController<String>.broadcast();

  Stream<String> get statusStream => _statusController.stream;
  Stream<String> get textStream => _textController.stream;
  Stream<String> get stoppedStream => _stoppedController.stream;

  bool get isInitialized => _isInitialized;
  bool get isListening => _isListening;

  String? _modelPath;
  String? _tokensPath;
  sherpa.OfflineRecognizer? _recognizer;
  AudioRecorder? _recorder;
  final List<Float32List> _audioBuffer = <Float32List>[];
  SenseVoiceVadTracker _vadTracker = SenseVoiceVadTracker(
    sampleRate: _sampleRate,
    silenceThreshold: _silenceThreshold,
    silenceDurationMs: _silenceDurationMs,
    maxWaitForFirstSpeechMs: _maxWaitForFirstSpeechMs,
  );

  Timer? _stopTimer;
  bool _vadTriggered = false;
  int _lastVadLogBucket = -1;
  DateTime? _listeningStartedAt;
  bool _autoStopEnabled = true;
  double _currentSilenceThreshold = _silenceThreshold;
  int _currentSilenceDurationMs = _silenceDurationMs;
  int _currentMaxWaitForFirstSpeechMs = _maxWaitForFirstSpeechMs;

  void _configureVad({
    double? silenceThreshold,
    int? silenceDurationMs,
    int? maxWaitForFirstSpeechMs,
  }) {
    _currentSilenceThreshold = silenceThreshold ?? _silenceThreshold;
    _currentSilenceDurationMs = silenceDurationMs ?? _silenceDurationMs;
    _currentMaxWaitForFirstSpeechMs =
        maxWaitForFirstSpeechMs ?? _maxWaitForFirstSpeechMs;
    _vadTracker = SenseVoiceVadTracker(
      sampleRate: _sampleRate,
      silenceThreshold: _currentSilenceThreshold,
      silenceDurationMs: _currentSilenceDurationMs,
      maxWaitForFirstSpeechMs: _currentMaxWaitForFirstSpeechMs,
    );
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _statusController.add('正在初始化 SenseVoice...');

      sherpa.initBindings();
      debugPrint('[SenseVoiceService] sherpa-onnx bindings initialized');

      final modelDir = await _copyModelFromAssets();
      _modelPath = '${modelDir.path}/model.onnx';
      _tokensPath = '${modelDir.path}/tokens.txt';
      _statusController.add('模型路径: $_modelPath');

      final config = sherpa.OfflineRecognizerConfig(
        model: sherpa.OfflineModelConfig(
          senseVoice: sherpa.OfflineSenseVoiceModelConfig(
            model: _modelPath!,
            language: 'zh',
            useInverseTextNormalization: true,
          ),
          tokens: _tokensPath!,
          numThreads: 2,
          debug: false,
          provider: 'cpu',
        ),
      );

      _recognizer = sherpa.OfflineRecognizer(config);
      _recorder = AudioRecorder();

      _isInitialized = true;
      _statusController.add('SenseVoice 初始化完成');
    } catch (e, stackTrace) {
      _statusController.add('初始化失败: $e');
      debugPrint('[SenseVoiceService] initialize failed: $e');
      debugPrint(stackTrace.toString());
      rethrow;
    }
  }

  Future<bool> checkPermission() async {
    try {
      final status = await Permission.microphone.status;
      debugPrint('[SenseVoiceService] microphone permission: $status');
      return status.isGranted;
    } catch (e) {
      debugPrint('[SenseVoiceService] checkPermission failed: $e');
      return false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      final status = await Permission.microphone.request();
      debugPrint('[SenseVoiceService] requestPermission result: $status');
      return status.isGranted;
    } catch (e) {
      debugPrint('[SenseVoiceService] requestPermission failed: $e');
      return false;
    }
  }

  Future<Directory> _copyModelFromAssets() async {
    try {
      final nativeDir =
          await _assetChannel.invokeMethod<String>('prepareSenseVoiceModel');
      if (nativeDir != null && nativeDir.isNotEmpty) {
        final modelDir = Directory(nativeDir);
        debugPrint(
          '[SenseVoiceService] using native prepared model dir: ${modelDir.path}',
        );
        return modelDir;
      }
    } catch (e) {
      debugPrint(
        '[SenseVoiceService] native model prepare failed, fallback to Dart copy: $e',
      );
    }

    final appDir = await getApplicationSupportDirectory();
    final modelDir = Directory('${appDir.path}/sensevoice');
    if (!await modelDir.exists()) {
      await modelDir.create(recursive: true);
    }

    const modelFiles = <String>['model.onnx', 'tokens.txt'];
    for (final file in modelFiles) {
      final targetFile = File('${modelDir.path}/$file');
      if (await targetFile.exists() && await targetFile.length() > 0) {
        continue;
      }

      final assetPath = 'assets/models/sensevoice/$file';
      final byteData = await rootBundle.load(assetPath);
      await targetFile.writeAsBytes(byteData.buffer.asUint8List());
    }

    debugPrint(
      '[SenseVoiceService] model assets copied to fallback dir: ${modelDir.path}',
    );
    return modelDir;
  }

  double _calculateEnergy(Float32List samples) {
    if (samples.isEmpty) return 0;

    double sum = 0;
    for (final sample in samples) {
      sum += sample * sample;
    }
    return sum / samples.length;
  }

  Future<void> startListening({
    bool autoStopEnabled = true,
    int? silenceDurationMs,
    int? maxWaitForFirstSpeechMs,
  }) async {
    debugPrint(
      '[SenseVoiceService] startListening called '
      'initialized=$_isInitialized listening=$_isListening',
    );

    if (!_isInitialized) {
      throw Exception('SenseVoice 未初始化');
    }

    if (_isListening) {
      debugPrint('[SenseVoiceService] already listening');
      return;
    }

    try {
      _statusController.add('开始录音...');

      // 强制重建录音器，确保音频硬件状态干净（上一次 AudioTrack 播放可能污染了内部状态）
      try {
        await _recorder?.stop();
      } catch (_) {}
      try {
        await _recorder?.dispose();
      } catch (_) {}
      _recorder = AudioRecorder();
      debugPrint('[SenseVoiceService] 录音器已重建');

      final hasPermission = await _recorder!.hasPermission();
      if (!hasPermission) {
        _statusController.add('麦克风权限被拒绝');
        throw Exception('麦克风权限被拒绝');
      }

      _audioBuffer.clear();
      _resetVadState();
      _autoStopEnabled = autoStopEnabled;
      _configureVad(
        silenceDurationMs: silenceDurationMs,
        maxWaitForFirstSpeechMs: maxWaitForFirstSpeechMs,
      );

      final stream = await _startRecorderStreamWithRetry();

      _isListening = true;
      _listeningStartedAt = DateTime.now();
      _statusController.add('正在监听...');
      debugPrint(
        '[SenseVoiceService] VAD params: '
        'threshold=$_currentSilenceThreshold '
        'silenceDurationMs=$_currentSilenceDurationMs '
        'maxWaitForFirstSpeechMs=$_currentMaxWaitForFirstSpeechMs',
      );
      debugPrint('[SenseVoiceService] 开始录音成功');

      stream.listen(
        _processAudioData,
        onError: (e) {
          debugPrint('[SenseVoiceService] audio stream error: $e');
          _statusController.add('录音错误: $e');
          _isListening = false;
          _resetVadState();
        },
        onDone: () {
          debugPrint('[SenseVoiceService] audio stream done');
          _isListening = false;
          _resetVadState();
        },
      );
    } catch (e, stackTrace) {
      _statusController.add('开始录音失败: $e');
      debugPrint('[SenseVoiceService] startListening failed: $e');
      debugPrint(stackTrace.toString());
      rethrow;
    }
  }

  void _resetVadState() {
    _stopTimer?.cancel();
    _vadTracker.reset();
    _vadTriggered = false;
    _lastVadLogBucket = -1;
    _listeningStartedAt = null;
  }

  Future<Stream<Uint8List>> _startRecorderStreamWithRetry() async {
    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _recorder!.startStream(
          const RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: _sampleRate,
            numChannels: 1,
          ),
        );
      } catch (e) {
        lastError = e;
        debugPrint(
          '[SenseVoiceService] startStream attempt ${attempt + 1} failed: $e',
        );
        if (attempt == 0) {
          await Future<void>.delayed(_audioDeviceCooldown);
        }
      }
    }

    throw Exception('startStream failed: $lastError');
  }

  Future<void> releaseRecorderForHandoff() async {
    try {
      await _recorder?.stop();
    } catch (_) {}
    try {
      await _recorder?.dispose();
    } catch (_) {}
    _recorder = AudioRecorder();
    debugPrint('[SenseVoiceService] recorder released for handoff');
  }

  void _processAudioData(Uint8List audioData) {
    if (!_isListening || _vadTriggered) return;

    try {
      final samples = _int16ToFloat32(audioData);
      if (samples.isEmpty) return;

      _audioBuffer.add(samples);

      final startedAt = _listeningStartedAt;
      final elapsedMs = startedAt == null
          ? 0
          : DateTime.now().difference(startedAt).inMilliseconds;
      final energy = _calculateEnergy(samples);

      final logBucket = elapsedMs ~/ 1000;
      if (logBucket != _lastVadLogBucket) {
        _lastVadLogBucket = logBucket;
        debugPrint(
          '[SenseVoiceService] VAD elapsed=${elapsedMs}ms '
          'energy=${energy.toStringAsFixed(5)} '
          'speechDetected=${_vadTracker.speechDetected} '
          'silenceSamples=${_vadTracker.silenceSamples}',
        );
      }

      if (!_autoStopEnabled) {
        return;
      }

      final decision = _vadTracker.update(
        energy: energy,
        samplesLength: samples.length,
        elapsedMs: elapsedMs,
      );

      switch (decision) {
        case SenseVoiceVadDecision.none:
          return;
        case SenseVoiceVadDecision.firstSpeechDetected:
          debugPrint(
            '[SenseVoiceService] 检测到首段语音，elapsed=${elapsedMs}ms '
            'energy=${energy.toStringAsFixed(5)}',
          );
          return;
        case SenseVoiceVadDecision.stopNoSpeechTimeout:
          debugPrint(
            '[SenseVoiceService] 首段 3 秒内未开口，自动结束，elapsed=${elapsedMs}ms',
          );
          _scheduleStop();
          return;
        case SenseVoiceVadDecision.stopTrailingSilence:
          final silenceMs =
              (_vadTracker.silenceSamples * 1000) ~/ _sampleRate;
          debugPrint(
            '[SenseVoiceService] 连续静音超时，elapsed=${elapsedMs}ms '
            'silenceMs=${silenceMs}ms',
          );
          _scheduleStop();
          return;
      }
    } catch (e) {
      debugPrint('[SenseVoiceService] audio processing failed: $e');
    }
  }

  void _scheduleStop() {
    if (_vadTriggered) return;
    _vadTriggered = true;
    _stopTimer?.cancel();
    _stopTimer = Timer(const Duration(milliseconds: 100), () {
      if (_isListening && _vadTriggered) {
        stopListening();
      }
    });
  }

  Float32List _int16ToFloat32(Uint8List data) {
    final result = Float32List(data.length ~/ 2);
    for (var i = 0; i < result.length; i++) {
      final int16 = data[i * 2] | (data[i * 2 + 1] << 8);
      final sample = int16 > 32767 ? int16 - 65536 : int16;
      result[i] = sample / 32768.0;
    }
    return result;
  }

  Future<String> stopListening() async {
    if (!_isListening) return '';

    try {
      _statusController.add('停止录音...');
      debugPrint('[SenseVoiceService] stopListening called');

      _stopTimer?.cancel();
      await _recorder?.stop();
      _isListening = false;

      if (_audioBuffer.isEmpty) {
        debugPrint('[SenseVoiceService] no audio data captured');
        _statusController.add('识别完成');
        _stoppedController.add('');
        _resetVadState();
        return '';
      }

      _statusController.add('正在识别...');
      debugPrint('[SenseVoiceService] 开始识别...');

      final totalLength =
          _audioBuffer.fold<int>(0, (sum, list) => sum + list.length);
      final allSamples = Float32List(totalLength);
      var offset = 0;
      for (final buffer in _audioBuffer) {
        allSamples.setRange(offset, offset + buffer.length, buffer);
        offset += buffer.length;
      }

      final stream = _recognizer!.createStream();
      stream.acceptWaveform(samples: allSamples, sampleRate: _sampleRate);
      _recognizer!.decode(stream);

      final resultObj = _recognizer!.getResult(stream);
      final result = resultObj.text;
      debugPrint('[SenseVoiceService] 识别结果: $result');

      _audioBuffer.clear();
      _resetVadState();
      stream.free();

      if (result.isNotEmpty) {
        _textController.add(result);
      }

      _statusController.add('识别完成');
      _stoppedController.add(result);
      return result;
    } catch (e, stackTrace) {
      _statusController.add('停止录音失败: $e');
      debugPrint('[SenseVoiceService] stopListening failed: $e');
      debugPrint(stackTrace.toString());
      _isListening = false;
      _resetVadState();
      return '';
    }
  }

  Future<void> dispose() async {
    _statusController.add('正在释放资源...');
    _stopTimer?.cancel();

    if (_isListening) {
      await stopListening();
    }

    _recognizer?.free();
    _recognizer = null;

    await _recorder?.dispose();
    _recorder = null;

    _isInitialized = false;
    _resetVadState();
    _statusController.add('资源已释放');
  }

  Future<void> pauseListening() async {
    if (!_isListening) {
      debugPrint('[SenseVoiceService] recorder is not running, skip pause');
      return;
    }

    try {
      debugPrint('[SenseVoiceService] pausing recorder...');
      _wasListeningBeforePause = true;
      _stopTimer?.cancel();
      await _recorder?.stop();
      _isListening = false;
      _statusController.add('录音已暂停');
      _resetVadState();
      debugPrint('[SenseVoiceService] pauseListening complete');
    } catch (e) {
      debugPrint('[SenseVoiceService] pauseListening failed: $e');
    }
  }

  Future<void> resumeListening() async {
    if (!_wasListeningBeforePause) {
      debugPrint('[SenseVoiceService] recorder was not active before pause');
      return;
    }

    try {
      debugPrint('[SenseVoiceService] resuming recorder...');
      _wasListeningBeforePause = false;
      await startListening();
      _statusController.add('录音已恢复');
      debugPrint('[SenseVoiceService] resumeListening complete');
    } catch (e) {
      debugPrint('[SenseVoiceService] resumeListening failed: $e');
    }
  }
}
