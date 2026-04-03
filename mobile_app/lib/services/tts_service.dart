import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

import 'tts_stream_worker.dart';
import 'tts_stream_worker_protocol.dart';

class TTSService {
  TTSService._internal();

  static final TTSService _instance = TTSService._internal();
  factory TTSService() => _instance;

  static const MethodChannel _audioChannel =
      MethodChannel('com.example.voice_assistant/audio');
  static const int _defaultSpeakerId = 22;
  static const String _warmUpText = '你好';
  static const int _streamFlushSampleThreshold = 8192;

  sherpa_onnx.OfflineTts? _tts;
  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool _isWarmUpComplete = false;
  String? _lastError;
  Future<void>? _warmUpFuture;
  Future<void> _speakQueue = Future<void>.value();

  Future<void> Function()? _onBeforeSpeak;
  Future<void> Function()? _onAfterSpeak;
  final List<String> _generatedFiles = <String>[];
  String? _modelPath;
  String? _voicesPath;
  String? _tokensPath;
  String? _lexiconPath;
  String? _dataDir;

  bool get isInitialized => _isInitialized;
  bool get isSpeaking => _isSpeaking;
  bool get isWarmUpComplete => _isWarmUpComplete;
  String? get lastError => _lastError;

  @visibleForTesting
  static String debugFormatMoneyText(String text) =>
      _instance._replaceMoneyAmountsForSpeech(text);

  @visibleForTesting
  static String debugNormalizeMoneyNarrationForStreaming(String text) =>
      _instance._rewriteMoneyNarrationForStreaming(
        _instance._replaceMoneyAmountsForSpeech(text),
      );

  void setOnBeforeSpeak(Future<void> Function() callback) {
    _onBeforeSpeak = callback;
  }

  void setOnAfterSpeak(Future<void> Function() callback) {
    _onAfterSpeak = callback;
  }

  Future<void> initialize() async {
    if (_isInitialized && _tts != null) {
      debugPrint('[TTSService] already initialized, skipping');
      return;
    }

    try {
      debugPrint('[TTSService] =======================================');
      debugPrint('[TTSService] initialize stable+streaming hybrid');
      debugPrint('[TTSService] =======================================');

      sherpa_onnx.initBindings();
      _lastError = null;

      final modelPath =
          await _copyAssetToTemp('assets/models/kokoro/model.int8.onnx');
      final voicesPath =
          await _copyAssetToTemp('assets/models/kokoro/voices.bin');
      final tokensPath =
          await _copyAssetToTemp('assets/models/kokoro/tokens.txt');
      final lexiconPath =
          await _copyAssetToTemp('assets/models/kokoro/lexicon-zh.txt');
      final dataDir = await _copyEspeakNgData();

      _modelPath = modelPath;
      _voicesPath = voicesPath;
      _tokensPath = tokensPath;
      _lexiconPath = lexiconPath;
      _dataDir = dataDir;

      final config = sherpa_onnx.OfflineTtsConfig(
        model: sherpa_onnx.OfflineTtsModelConfig(
          kokoro: sherpa_onnx.OfflineTtsKokoroModelConfig(
            model: modelPath,
            voices: voicesPath,
            tokens: tokensPath,
            dataDir: dataDir,
            lexicon: lexiconPath,
          ),
          numThreads: 4,
          debug: true,
          provider: 'cpu',
        ),
        maxNumSenetences: 1,
        silenceScale: 0.2,
      );

      _tts?.free();
      _tts = sherpa_onnx.OfflineTts(config);
      _isInitialized = true;
      _isWarmUpComplete = false;
      await _cleanupOldAudioFiles();

      debugPrint('[TTSService] initialize success');
    } catch (e, stackTrace) {
      _lastError = '$e';
      _isInitialized = false;
      _isWarmUpComplete = false;
      _tts?.free();
      _tts = null;
      debugPrint('[TTSService] initialize failed: $e');
      debugPrint('[TTSService] stack: $stackTrace');
      rethrow;
    }
  }

  Future<void> warmUp({Duration timeout = const Duration(seconds: 8)}) async {
    if (!_isInitialized || _tts == null) {
      throw StateError('TTS not initialized');
    }
    if (_isWarmUpComplete) {
      return;
    }
    if (_warmUpFuture != null) {
      return _warmUpFuture!;
    }

    final warmUp = Future<void>(() async {
      try {
        final audio = _tts!.generate(
          text: _warmUpText,
          sid: _defaultSpeakerId,
          speed: 1.0,
        );

        if (audio.samples.isEmpty) {
          throw StateError('TTS warm-up produced empty audio');
        }

        _isWarmUpComplete = true;
        debugPrint('[TTSService] warmUp ready samples=${audio.samples.length}');
      } catch (e) {
        _lastError = '$e';
        debugPrint('[TTSService] warmUp failed: $e');
        rethrow;
      } finally {
        _warmUpFuture = null;
      }
    }).timeout(timeout);

    _warmUpFuture = warmUp;
    return warmUp;
  }

  Future<void> speak(
    String text, {
    double speed = 1.0,
    int speakerId = _defaultSpeakerId,
    bool triggerCallbacks = true,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    final normalizedText = _normalizeText(text);
    if (normalizedText.isEmpty) {
      return;
    }
    debugPrint('[TTSService] normalized text: "$normalizedText"');

    final completer = Completer<void>();
    _speakQueue = _speakQueue
        .catchError((_) {})
        .then(
          (_) => _speakInternal(
            normalizedText,
            speed: speed,
            speakerId: speakerId,
            triggerCallbacks: triggerCallbacks,
          ),
        )
        .then((_) {
          if (!completer.isCompleted) {
            completer.complete();
          }
        })
        .catchError((Object e, StackTrace stackTrace) {
          _lastError = '$e';
          debugPrint('[TTSService] queued speak failed: $e');
          debugPrint('[TTSService] queued speak stack: $stackTrace');
          if (!completer.isCompleted) {
            completer.completeError(e, stackTrace);
          }
        });

    return completer.future;
  }

  Future<void> _speakInternal(
    String text, {
    required double speed,
    required int speakerId,
    required bool triggerCallbacks,
  }) async {
    if (!_isInitialized || _tts == null) {
      throw StateError('TTS not initialized');
    }

    try {
      _isSpeaking = true;
      debugPrint('[TTSService] =======================================');
      debugPrint('[TTSService] speak() called');
      debugPrint('[TTSService]   text: "$text"');
      debugPrint('[TTSService]   speed: $speed');
      debugPrint('[TTSService]   speakerId: $speakerId');

      if (triggerCallbacks && _onBeforeSpeak != null) {
        await _onBeforeSpeak!();
      }

      final safeSpeakerId = speakerId <= 0 ? _defaultSpeakerId : speakerId;
      await _speakWithStreamingPcm(
        text,
        speed: speed,
        speakerId: safeSpeakerId,
      );

      _isWarmUpComplete = true;
    } catch (e, stackTrace) {
      _lastError = '$e';
      debugPrint('[TTSService] speak failed: $e');
      debugPrint('[TTSService] stack: $stackTrace');
      rethrow;
    } finally {
      _isSpeaking = false;
      if (triggerCallbacks && _onAfterSpeak != null) {
        await _onAfterSpeak!();
      }
    }
  }

  Future<void> _speakWithStreamingPcm(
    String text, {
    required double speed,
    required int speakerId,
  }) async {
    try {
      await _streamSpeak(text, speed: speed, speakerId: speakerId);
    } catch (e, stackTrace) {
      debugPrint('[TTSService] streaming path failed, fallback to wav: $e');
      debugPrint('[TTSService] streaming stack: $stackTrace');
      await _playGeneratedAudioFallback(
        text,
        speed: speed,
        speakerId: speakerId,
      );
    }
  }

  Future<void> _streamSpeak(
    String text, {
    required double speed,
    required int speakerId,
  }) async {
    if (_tts == null ||
        _modelPath == null ||
        _voicesPath == null ||
        _tokensPath == null ||
        _lexiconPath == null ||
        _dataDir == null) {
      throw StateError('TTS worker config is incomplete');
    }

    final sampleRate = _tts!.sampleRate;
    if (sampleRate <= 0) {
      throw StateError('Invalid TTS sample rate: $sampleRate');
    }

    final controller = StreamController<Uint8List>(sync: true);
    var streamStarted = false;
    var hadAnyChunk = false;
    var totalSamples = 0;

    Future<void> playbackWorker() async {
      await _audioChannel.invokeMethod('startPcmStream', <String, dynamic>{
        'sampleRate': sampleRate,
        'channels': 1,
      });
      streamStarted = true;

      await for (final chunk in controller.stream) {
        hadAnyChunk = true;
        await _audioChannel.invokeMethod('appendPcmStream', <String, dynamic>{
          'pcmBytes': chunk,
        });
      }

      await _audioChannel.invokeMethod('finishPcmStream');
    }

    final playbackFuture = playbackWorker();
    final receivePort = ReceivePort();
    Isolate? isolate;
    final workerDone = Completer<void>();

    try {
      receivePort.listen((Object? message) async {
        if (workerDone.isCompleted) {
          return;
        }

        try {
          final event = TtsStreamWorkerEvent.fromMessage(message);
          switch (event) {
            case TtsStreamWorkerChunk():
              hadAnyChunk = true;
              controller.add(event.pcmBytes);
              break;
            case TtsStreamWorkerComplete():
              totalSamples = event.totalSamples;
              if (!controller.isClosed) {
                await controller.close();
              }
              if (!workerDone.isCompleted) {
                workerDone.complete();
              }
              break;
            case TtsStreamWorkerError():
              if (!controller.isClosed) {
                await controller.close();
              }
              if (!workerDone.isCompleted) {
                workerDone.completeError(StateError(event.message));
              }
              break;
          }
        } catch (e, stackTrace) {
          if (!controller.isClosed) {
            await controller.close();
          }
          if (!workerDone.isCompleted) {
            workerDone.completeError(e, stackTrace);
          }
        }
      });

      isolate = await Isolate.spawn<Map<String, Object?>>(
        ttsStreamWorkerMain,
        TtsStreamWorkerRequest(
          replyPort: receivePort.sendPort,
          modelPath: _modelPath!,
          voicesPath: _voicesPath!,
          tokensPath: _tokensPath!,
          dataDir: _dataDir!,
          lexiconPath: _lexiconPath!,
          text: text,
          speed: speed,
          speakerId: speakerId,
          flushSampleThreshold: _streamFlushSampleThreshold,
        ).toMessage(),
      );

      await workerDone.future;
      await playbackFuture;

      if (!hadAnyChunk) {
        throw StateError('Streaming path produced no PCM chunk');
      }

      debugPrint(
        '[TTSService] streaming playback complete samples=$totalSamples sampleRate=$sampleRate',
      );
    } catch (e) {
      if (!controller.isClosed) {
        await controller.close();
      }
      if (streamStarted) {
        await _stopAudioQuietly();
      }
      rethrow;
    } finally {
      isolate?.kill(priority: Isolate.immediate);
      receivePort.close();
    }
  }

  Future<void> _playGeneratedAudioFallback(
    String text, {
    required double speed,
    required int speakerId,
  }) async {
    if (_tts == null) {
      throw StateError('TTS not initialized');
    }

    final audio = _tts!.generate(
      text: text,
      sid: speakerId,
      speed: speed,
    );

    if (audio.samples.isEmpty) {
      throw StateError('TTS generated empty audio');
    }

    final wavPath = await _writeAudioToWav(audio.samples, audio.sampleRate);
    await _audioChannel.invokeMethod('playAudio', <String, dynamic>{
      'filePath': wavPath,
    });

    debugPrint(
      '[TTSService] fallback wav playback complete samples=${audio.samples.length} sampleRate=${audio.sampleRate}',
    );
  }

  String _normalizeText(String text) {
    var value = text.trim();
    if (value.isEmpty) {
      return '';
    }

    value = value.replaceAll(
      RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'),
      ' ',
    );
    value = _replaceMoneyAmountsForSpeech(value);
    value = _rewriteMoneyNarrationForStreaming(value);
    value = _replaceAsciiForChineseSpeech(value);
    value = value.replaceAll(RegExp(r'[A-Za-z]'), ' ');
    value = value.replaceAll('楼', '六');
    value = value.replaceAll(
      RegExp(r'[^一-龥0-9零一二三四五六七八九十百千万亿点分秒时日年月周天元块角毛笔条个次，。！？、\s\-]'),
      ' ',
    );
    value = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return value.replaceAll(' ', '');
  }

  String _replaceMoneyAmountsForSpeech(String text) {
    return text.replaceAllMapped(
      RegExp(r'(\d+(?:\.\d{1,2})?)(\u5143|\u5757)'),
      (match) => _formatMoneyAmountForSpeech(
        match.group(1)!,
        match.group(2)!,
      ),
    );
  }

  String _rewriteMoneyNarrationForStreaming(String text) {
    return text
        .replaceAll('\uff0c\u4e00\u5171', '\u4e00\u5171')
        .replaceAll(',\u4e00\u5171', '\u4e00\u5171')
        .replaceAll('\uff0c\u5171\u8ba1', '\u5171\u8ba1')
        .replaceAll(',\u5171\u8ba1', '\u5171\u8ba1');
  }

  String _formatMoneyAmountForSpeech(String amountText, String unit) {
    final parts = amountText.split('.');
    final integerPart = int.tryParse(parts[0]) ?? 0;
    final fractionRaw = parts.length > 1 ? parts[1] : '';
    final fraction = (fractionRaw + '00').substring(0, 2);
    final jiao = int.tryParse(fraction[0]) ?? 0;
    final fen = int.tryParse(fraction[1]) ?? 0;

    final buffer = StringBuffer();

    if (integerPart > 0) {
      buffer.write(_toChineseMoneyInteger(integerPart));
      buffer.write(unit);
    }

    if (jiao == 0 && fen == 0) {
      return buffer.isNotEmpty ? buffer.toString() : '\u96f6$unit';
    }

    if (integerPart == 0) {
      if (jiao > 0) {
        buffer.write(_digitToChinese(jiao));
        buffer.write('\u89d2');
      }
      if (fen > 0) {
        buffer.write(_digitToChinese(fen));
        buffer.write('\u5206');
      }
      return buffer.toString();
    }

    if (jiao > 0) {
      buffer.write(_digitToChinese(jiao));
      buffer.write('\u89d2');
    }
    if (fen > 0) {
      if (jiao == 0) {
        buffer.write('\u96f6');
      }
      buffer.write(_digitToChinese(fen));
      buffer.write('\u5206');
    }
    return buffer.toString();
  }

  String _digitToChinese(int digit) {
    const digits = <String>[
      '\u96f6',
      '\u4e00',
      '\u4e8c',
      '\u4e09',
      '\u56db',
      '\u4e94',
      '\u516d',
      '\u4e03',
      '\u516b',
      '\u4e5d',
    ];
    return digits[digit.clamp(0, 9)];
  }

  String _toChineseMoneyInteger(int value) {
    if (value == 0) {
      return '\u96f6';
    }
    final normalized = _toChineseInteger(value);
    if (normalized == '\u4e8c') {
      return '\u4e24';
    }
    return normalized
        .replaceAllMapped(
          RegExp('(^|\\u4e07|\\u4ebf)\\u4e8c(?=\\u767e|\\u5343)'),
          (match) => '${match.group(1)}\u4e24',
        )
        .replaceFirstMapped(
          RegExp('^\\u4e8c(?=\\u4e07|\\u4ebf)'),
          (_) => '\u4e24',
        );
  }

  String _toChineseInteger(int value) {
    if (value < 10) {
      return _digitToChinese(value);
    }
    if (value < 100) {
      final tens = value ~/ 10;
      final ones = value % 10;
      if (tens == 1) {
        return ones == 0
            ? '\u5341'
            : '\u5341${_digitToChinese(ones)}';
      }
      return ones == 0
          ? '${_digitToChinese(tens)}\u5341'
          : '${_digitToChinese(tens)}\u5341${_digitToChinese(ones)}';
    }
    if (value < 1000) {
      final hundreds = value ~/ 100;
      final remainder = value % 100;
      if (remainder == 0) {
        return '${_digitToChinese(hundreds)}\u767e';
      }
      if (remainder >= 10 && remainder < 20) {
        return '${_digitToChinese(hundreds)}\u767e\u4e00${_toChineseInteger(remainder)}';
      }
      if (remainder < 10) {
        return '${_digitToChinese(hundreds)}\u767e\u96f6${_toChineseInteger(remainder)}';
      }
      return '${_digitToChinese(hundreds)}\u767e${_toChineseInteger(remainder)}';
    }
    if (value < 10000) {
      final thousands = value ~/ 1000;
      final remainder = value % 1000;
      if (remainder == 0) {
        return '${_digitToChinese(thousands)}\u5343';
      }
      if (remainder >= 10 && remainder < 20) {
        return '${_digitToChinese(thousands)}\u5343\u96f6\u4e00${_toChineseInteger(remainder)}';
      }
      if (remainder < 100) {
        return '${_digitToChinese(thousands)}\u5343\u96f6${_toChineseInteger(remainder)}';
      }
      return '${_digitToChinese(thousands)}\u5343${_toChineseInteger(remainder)}';
    }
    if (value < 100000000) {
      final high = value ~/ 10000;
      final low = value % 10000;
      if (low == 0) {
        return '${_toChineseInteger(high)}\u4e07';
      }
      if (low >= 10 && low < 20) {
        return '${_toChineseInteger(high)}\u4e07\u96f6\u4e00${_toChineseInteger(low)}';
      }
      if (low < 1000) {
        return '${_toChineseInteger(high)}\u4e07\u96f6${_toChineseInteger(low)}';
      }
      return '${_toChineseInteger(high)}\u4e07${_toChineseInteger(low)}';
    }

    final high = value ~/ 100000000;
    final low = value % 100000000;
    if (low == 0) {
      return '${_toChineseInteger(high)}\u4ebf';
    }
    if (low >= 10 && low < 20) {
      return '${_toChineseInteger(high)}\u4ebf\u96f6\u4e00${_toChineseInteger(low)}';
    }
    if (low < 10000000) {
      return '${_toChineseInteger(high)}\u4ebf\u96f6${_toChineseInteger(low)}';
    }
    return '${_toChineseInteger(high)}\u4ebf${_toChineseInteger(low)}';
  }

  String _replaceAsciiForChineseSpeech(String text) {
    const digitMap = <String, String>{
      '0': '零',
      '1': '一',
      '2': '二',
      '3': '三',
      '4': '四',
      '5': '五',
      '6': '六',
      '7': '七',
      '8': '八',
      '9': '九',
    };

    final buffer = StringBuffer();
    for (final char in text.split('')) {
      final mapped = digitMap[char];
      if (mapped != null) {
        buffer.write(mapped);
        continue;
      }

      switch (char) {
        case ':':
        case '.':
          buffer.write('点');
          break;
        case '/':
          buffer.write('杠');
          break;
        case '-':
          buffer.write('减');
          break;
        case '%':
          buffer.write('百分之');
          break;
        default:
          buffer.write(char);
      }
    }
    return buffer.toString();
  }

  Future<String> _copyAssetToTemp(String assetPath) async {
    final tempDir = await getTemporaryDirectory();
    final fileName = assetPath.split('/').last;
    final targetPath = '${tempDir.path}/kokoro_$fileName';
    final targetFile = File(targetPath);

    final data = await rootBundle.load(assetPath);
    final sourceBytes = data.buffer.asUint8List();
    final sourceSize = sourceBytes.length;

    if (await targetFile.exists()) {
      final existingSize = await targetFile.length();
      if (existingSize == sourceSize && existingSize > 0) {
        return targetPath;
      }
    }

    await targetFile.writeAsBytes(sourceBytes, flush: true);
    return targetPath;
  }

  Future<String> _copyAudioAssetToTemp(String assetPath) async {
    final tempDir = await getTemporaryDirectory();
    final fileName = assetPath.split('/').last;
    final targetPath = '${tempDir.path}/app_audio_$fileName';
    final targetFile = File(targetPath);

    final data = await rootBundle.load(assetPath);
    final sourceBytes = data.buffer.asUint8List();
    final sourceSize = sourceBytes.length;

    if (await targetFile.exists()) {
      final existingSize = await targetFile.length();
      if (existingSize == sourceSize && existingSize > 0) {
        return targetPath;
      }
    }

    await targetFile.writeAsBytes(sourceBytes, flush: true);
    return targetPath;
  }

  Future<void> playAssetAudio(String assetPath) async {
    try {
      final filePath = await _copyAudioAssetToTemp(assetPath);
      await _audioChannel.invokeMethod('playAudio', <String, dynamic>{
        'filePath': filePath,
      });
      debugPrint('[TTSService] asset audio playback complete: $assetPath');
    } catch (e, stackTrace) {
      _lastError = '$e';
      debugPrint('[TTSService] playAssetAudio failed: $e');
      debugPrint('[TTSService] stack: $stackTrace');
      rethrow;
    }
  }

  Future<void> playAudioFile(String filePath) async {
    try {
      await _audioChannel.invokeMethod('playAudio', <String, dynamic>{
        'filePath': filePath,
      });
      debugPrint('[TTSService] audio file playback complete: $filePath');
    } catch (e, stackTrace) {
      _lastError = '$e';
      debugPrint('[TTSService] playAudioFile failed: $e');
      debugPrint('[TTSService] stack: $stackTrace');
      rethrow;
    }
  }

  Future<String> generateAudioFile(
    String text, {
    double speed = 1.0,
    int speakerId = _defaultSpeakerId,
  }) async {
    if (!_isInitialized || _tts == null) {
      throw StateError('TTS not initialized');
    }

    final normalizedText = _normalizeText(text);
    if (normalizedText.isEmpty) {
      throw ArgumentError('TTS text is empty');
    }

    final safeSpeakerId = speakerId <= 0 ? _defaultSpeakerId : speakerId;
    final audio = _tts!.generate(
      text: normalizedText,
      sid: safeSpeakerId,
      speed: speed,
    );

    if (audio.samples.isEmpty) {
      throw StateError('TTS generated empty audio');
    }

    final wavPath = await _writeAudioToWav(audio.samples, audio.sampleRate);
    debugPrint(
      '[TTSService] generated audio file: $wavPath samples=${audio.samples.length}',
    );
    return wavPath;
  }

  Future<String> _copyEspeakNgData() async {
    final tempDir = await getTemporaryDirectory();
    final targetDir = Directory('${tempDir.path}/kokoro_espeak-ng-data');
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    const files = <String>[
      'phondata',
      'phondata-manifest',
      'phonindex',
      'phontab',
      'intonations',
      'en_dict',
      'cmn_dict',
    ];

    for (final file in files) {
      await _copyAssetFileToDir(
        'assets/models/kokoro/espeak-ng-data/$file',
        targetDir.path,
      );
    }

    return targetDir.path;
  }

  Future<void> _copyAssetFileToDir(String assetPath, String targetDir) async {
    final fileName = assetPath.split('/').last;
    final target = File('$targetDir/$fileName');
    final data = await rootBundle.load(assetPath);
    final sourceBytes = data.buffer.asUint8List();
    final sourceSize = sourceBytes.length;

    if (await target.exists()) {
      final existingSize = await target.length();
      if (existingSize == sourceSize && existingSize > 0) {
        return;
      }
    }

    await target.writeAsBytes(sourceBytes, flush: true);
  }

  Future<String> _writeAudioToWav(List<double> samples, int sampleRate) async {
    final tempDir = await getTemporaryDirectory();
    final wavPath =
        '${tempDir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.wav';
    final file = File(wavPath);
    final bytes = _createWavFile(samples, sampleRate);
    await file.writeAsBytes(bytes, flush: true);
    _generatedFiles.add(wavPath);
    return wavPath;
  }

  List<int> _createWavFile(List<double> samples, int sampleRate) {
    final byteData = BytesBuilder(copy: false);
    byteData.add(_createWavHeader(samples.length, sampleRate));

    for (final sample in samples) {
      final int16 = (sample * 32767).clamp(-32768, 32767).toInt();
      byteData.addByte(int16 & 0xFF);
      byteData.addByte((int16 >> 8) & 0xFF);
    }

    return byteData.toBytes();
  }

  Uint8List _createWavHeader(int numSamples, int sampleRate) {
    final bytes = BytesBuilder(copy: false);
    final dataSize = numSamples * 2;
    bytes.add('RIFF'.codeUnits);
    bytes.add(_intToBytes(36 + dataSize, 4));
    bytes.add('WAVE'.codeUnits);
    bytes.add('fmt '.codeUnits);
    bytes.add(_intToBytes(16, 4));
    bytes.add(_intToBytes(1, 2));
    bytes.add(_intToBytes(1, 2));
    bytes.add(_intToBytes(sampleRate, 4));
    bytes.add(_intToBytes(sampleRate * 2, 4));
    bytes.add(_intToBytes(2, 2));
    bytes.add(_intToBytes(16, 2));
    bytes.add('data'.codeUnits);
    bytes.add(_intToBytes(dataSize, 4));
    return bytes.toBytes();
  }

  Uint8List _intToBytes(int value, int numBytes) {
    final bytes = Uint8List(numBytes);
    for (var i = 0; i < numBytes; i++) {
      bytes[i] = (value >> (i * 8)) & 0xFF;
    }
    return bytes;
  }

  Future<void> _cleanupOldAudioFiles() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final files = await tempDir.list().toList();

      for (final file in files) {
        if (file is File &&
            file.path.contains('tts_') &&
            file.path.endsWith('.wav')) {
          try {
            await file.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> _cleanupGeneratedFiles() async {
    for (final path in _generatedFiles) {
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
    _generatedFiles.clear();
  }

  Future<void> _stopAudioQuietly() async {
    try {
      await _audioChannel.invokeMethod('stopAudio');
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _stopAudioQuietly();
    _tts?.free();
    _tts = null;
    _isInitialized = false;
    _isWarmUpComplete = false;
    _isSpeaking = false;
    _lastError = null;
    _warmUpFuture = null;
    _modelPath = null;
    _voicesPath = null;
    _tokensPath = null;
    _lexiconPath = null;
    _dataDir = null;
    await _cleanupGeneratedFiles();
  }
}

class TTSUtil {
  static TTSService? _ttsService;

  static void setTTSService(TTSService service) {
    _ttsService = service;
  }

  static Future<bool> _ensureInitialized() async {
    final service = _ttsService ?? TTSService();
    _ttsService = service;

    if (!service.isInitialized) {
      await service.initialize();
    }
    if (service.isInitialized && !service.isWarmUpComplete) {
      unawaited(
        service.warmUp().catchError((Object error, StackTrace stackTrace) {
          debugPrint('[TTSUtil] non-blocking warmUp failed: $error');
        }),
      );
    }
    return service.isInitialized;
  }

  static Future<void> speakQueryResult(
    String text, {
    double speed = 1.0,
    bool triggerCallbacks = true,
  }) async {
    if (!await _ensureInitialized()) {
      return;
    }
    await _ttsService!.speak(
      text,
      speed: speed,
      triggerCallbacks: triggerCallbacks,
    );
  }

  static Future<void> speakLookupResult(
    String text, {
    double speed = 1.0,
    bool triggerCallbacks = true,
  }) async {
    return speakQueryResult(
      text,
      speed: speed,
      triggerCallbacks: triggerCallbacks,
    );
  }

  static Future<void> speak(
    String text, {
    double speed = 1.0,
    int speakerId = TTSService._defaultSpeakerId,
    bool triggerCallbacks = true,
  }) async {
    if (!await _ensureInitialized()) {
      return;
    }
    await _ttsService!.speak(
      text,
      speed: speed,
      speakerId: speakerId,
      triggerCallbacks: triggerCallbacks,
    );
  }

  static Future<void> playAssetAudio(String assetPath) async {
    if (!await _ensureInitialized()) {
      return;
    }
    await _ttsService!.playAssetAudio(assetPath);
  }

  static Future<void> playAudioFile(String filePath) async {
    final service = _ttsService ?? TTSService();
    _ttsService = service;
    await service.playAudioFile(filePath);
  }

  static Future<String> generateAudioFile(
    String text, {
    double speed = 1.0,
    int speakerId = TTSService._defaultSpeakerId,
  }) async {
    if (!await _ensureInitialized()) {
      throw StateError('TTS not initialized');
    }
    return _ttsService!.generateAudioFile(
      text,
      speed: speed,
      speakerId: speakerId,
    );
  }

  static bool get isInitialized => _ttsService?.isInitialized ?? false;
}
