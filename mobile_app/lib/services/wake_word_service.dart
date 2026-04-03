import 'dart:async';
import 'dart:io';
import 'package:characters/characters.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'wake_word_settings_service.dart';

const List<String> _supportedWakeWordInitials = <String>[
  'zh',
  'ch',
  'sh',
  'b',
  'p',
  'm',
  'f',
  'd',
  't',
  'n',
  'l',
  'g',
  'k',
  'h',
  'j',
  'q',
  'x',
  'r',
  'z',
  'c',
  's',
  'y',
  'w',
];

const Set<String> _optionalNeutralToneChars = <String>{
  '子',
  '们',
  '吧',
  '啊',
  '呀',
  '吗',
  '呢',
  '了',
  '着',
  '过',
  '嘛',
  '啦',
  '喽',
  '么',
};

const Set<String> _optionalPlainFirstSyllableChars = <String>{
  '儿',
};

bool _isSupportedWakeWordPhrase(String phrase) {
  return RegExp(r'^[\u4e00-\u9fff]+$').hasMatch(phrase);
}

bool isSupportedCustomWakeWord(String phrase) {
  final normalizedPhrase = phrase.trim();
  return normalizedPhrase.length >= 2 &&
      normalizedPhrase.length <= 8 &&
      _isSupportedWakeWordPhrase(normalizedPhrase) &&
      buildWakeWordKeywordEntries(normalizedPhrase).isNotEmpty;
}

List<String> buildWakeWordKeywordEntries(String phrase) {
  final normalizedPhrase = phrase.trim();
  if (normalizedPhrase.isEmpty ||
      !_isSupportedWakeWordPhrase(normalizedPhrase)) {
    return const <String>[];
  }

  final toneMarkedPinyin = PinyinHelper.getPinyinE(
    normalizedPhrase,
    separator: ' ',
    format: PinyinFormat.WITH_TONE_MARK,
    defPinyin: '',
  ).trim();
  if (toneMarkedPinyin.isEmpty) {
    return const <String>[];
  }

  final toneMarkedSyllables = toneMarkedPinyin
      .split(RegExp(r'\s+'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();
  if (toneMarkedSyllables.isEmpty) {
    return const <String>[];
  }

  final plainPinyin = PinyinHelper.getPinyinE(
    normalizedPhrase,
    separator: ' ',
    format: PinyinFormat.WITHOUT_TONE,
    defPinyin: '',
  ).trim();
  final plainSyllables = plainPinyin
      .split(RegExp(r'\s+'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  if (plainSyllables.length != toneMarkedSyllables.length) {
    final fallbackEntry =
        _buildSingleWakeWordKeywordEntry(normalizedPhrase, toneMarkedSyllables);
    return fallbackEntry == null ? const <String>[] : <String>[fallbackEntry];
  }

  final characters = normalizedPhrase.characters.toList();
  final syllableVariants = <List<String>>[];
  for (var index = 0; index < toneMarkedSyllables.length; index++) {
    final toneMarkedSyllable = toneMarkedSyllables[index];
    final plainSyllable = plainSyllables[index];
    final variants = <String>[toneMarkedSyllable];
    if (_shouldAddPlainSyllableVariant(
      character: characters[index],
      index: index,
      toneMarkedSyllable: toneMarkedSyllable,
      plainSyllable: plainSyllable,
    )) {
      variants.add(plainSyllable);
    }
    syllableVariants.add(variants);
  }

  final entries = <String>[];
  final seenEntries = <String>{};
  for (final variantSyllables in _expandSyllableVariants(syllableVariants)) {
    final entry =
        _buildSingleWakeWordKeywordEntry(normalizedPhrase, variantSyllables);
    if (entry != null && seenEntries.add(entry)) {
      entries.add(entry);
    }
    if (entries.length >= 8) {
      break;
    }
  }

  return entries;
}

String? _encodeWakeWordSyllable(String syllable) {
  for (final initial in _supportedWakeWordInitials) {
    if (!syllable.startsWith(initial)) {
      continue;
    }

    final finalPart = syllable.substring(initial.length);
    if (finalPart.isEmpty) {
      return null;
    }

    return '$initial $finalPart';
  }

  return syllable;
}

String? _buildSingleWakeWordKeywordEntry(
  String phrase,
  List<String> syllables,
) {
  final encoded = <String>[];
  for (final syllable in syllables) {
    final encodedSyllable = _encodeWakeWordSyllable(syllable);
    if (encodedSyllable == null) {
      return null;
    }
    encoded.add(encodedSyllable);
  }

  return '${encoded.join(' ')} @$phrase';
}

bool _shouldAddPlainSyllableVariant({
  required String character,
  required int index,
  required String toneMarkedSyllable,
  required String plainSyllable,
}) {
  if (toneMarkedSyllable == plainSyllable) {
    return false;
  }

  if (_optionalNeutralToneChars.contains(character)) {
    return true;
  }

  if (index == 0 && _optionalPlainFirstSyllableChars.contains(character)) {
    return true;
  }

  return false;
}

Iterable<List<String>> _expandSyllableVariants(
  List<List<String>> syllableVariants,
) sync* {
  if (syllableVariants.isEmpty) {
    yield const <String>[];
    return;
  }

  final buffer = <String>[];

  Iterable<List<String>> walk(int index) sync* {
    if (index == syllableVariants.length) {
      yield List<String>.from(buffer);
      return;
    }

    for (final syllable in syllableVariants[index]) {
      buffer.add(syllable);
      yield* walk(index + 1);
      buffer.removeLast();
    }
  }

  yield* walk(0);
}

String mergeWakeWordKeywordsFileContent({
  required String bundledContent,
  required List<String> customKeywords,
}) {
  final normalizedBundled = bundledContent.replaceAll('\r\n', '\n');
  final removableDefaults = WakeWordSettingsService.defaultEditableWakeWords
      .map((keyword) => keyword.trim())
      .where((keyword) => keyword.isNotEmpty)
      .toSet();
  final lines = normalizedBundled
      .split('\n')
      .map((line) => line.trim())
      .where((line) {
        if (line.isEmpty) return false;
        final keyword = line.split('@').last.trim();
        return !removableDefaults.contains(keyword);
      })
      .toList();
  final existingEntries = lines.toSet();

  for (final keyword in customKeywords) {
    final normalizedKeyword = keyword.trim();
    final entries = buildWakeWordKeywordEntries(normalizedKeyword);
    for (final entry in entries) {
      if (existingEntries.add(entry)) {
        lines.add(entry);
      }
    }
  }

  if (lines.isEmpty) {
    return '';
  }

  return '${lines.join('\n')}\n';
}

/// 鎷奸煶鏄犲皠琛?
const _pinyinMap = {
  'a': 'a',
  'o': 'o',
  'e': 'e',
  'i': 'i',
  'u': 'u',
  '眉': '眉',
  'b': 'b',
  'p': 'p',
  'm': 'm',
  'f': 'f',
  'd': 'd',
  't': 't',
  'n': 'n',
  'l': 'l',
  'g': 'g',
  'k': 'k',
  'h': 'h',
  'j': 'j',
  'q': 'q',
  'x': 'x',
  'zh': 'zh',
  'ch': 'ch',
  'sh': 'sh',
  'r': 'r',
  'z': 'z',
  'c': 'c',
  's': 's',
  'y': 'y',
  'w': 'w',
  'ai': 'ai',
  'ei': 'ei',
  'ui': 'ui',
  'ao': 'ao',
  'ou': 'ou',
  'iu': 'iu',
  'ie': 'ie',
  '眉e': '眉e',
  'er': 'er',
  'an': 'an',
  'en': 'en',
  'in': 'in',
  'un': 'un',
  '眉n': '眉n',
  'ang': 'ang',
  'eng': 'eng',
  'ing': 'ing',
  'ong': 'ong',
};

/// 澹拌皟鏄犲皠
const _toneMap = {
  'a': '膩谩菐脿',
  'o': '艒贸菕貌',
  'e': '膿茅臎猫',
  'i': '墨铆菒矛',
  'u': '奴煤菙霉',
  '眉': '菛菢菤菧',
  'b': 'b',
  'p': 'p',
  'm': 'm',
  'f': 'f',
  'd': 'd',
  't': 't',
  'n': 'n',
  'l': 'l',
  'g': 'g',
  'k': 'k',
  'h': 'h',
  'j': 'j',
  'q': 'q',
  'x': 'x',
  'zh': 'zh',
  'ch': 'ch',
  'sh': 'sh',
  'r': 'r',
  'z': 'z',
  'c': 'c',
  's': 's',
  'y': 'y',
  'w': 'w',
};

/// 璇煶鍞ら啋鏈嶅姟 - 浣跨敤 Sherpa-ONNX 鍏抽敭璇嶆娴?
class WakeWordService {
  static final WakeWordService _instance = WakeWordService._internal();
  factory WakeWordService() => _instance;
  WakeWordService._internal();
  String? _bundledKeywordsContentCache;

  bool _isInitialized = false;
  bool _isListening = false;
  bool _bindingsInitialized = false;
  bool _isDecoding = false;
  int _decodeChunkCounter = 0;
  static const int _decodeEveryNChunks = 4;
  double _keywordsThreshold = WakeWordSettingsService.defaultWakeWordThreshold;

  // 鐢ㄤ簬妫€娴?stream 鏄惁宸插け鏁堬紙app 琚潃姝诲悗鍘熸潵鐨?stream 灏辨棤鏁堜簡锛?
  int _streamGeneration = 0;

  KeywordSpotter? _spotter;
  OnlineStream? _stream;
  AudioRecorder? _recorder;
  final WakeWordSettingsService _settingsService = WakeWordSettingsService();

  final _statusController = StreamController<String>.broadcast();
  final _wakeWordController = StreamController<String>.broadcast();

  Stream<String> get statusStream => _statusController.stream;
  Stream<String> get onWakeWord => _wakeWordController.stream;

  bool get isInitialized => _isInitialized;
  bool get isListening => _isListening;
  double get keywordsThreshold => _keywordsThreshold;

  /// 鍒濆鍖栧敜閱掕瘝妫€娴?
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _statusController.add('正在加载唤醒词模型...');

      // 鍒濆鍖?Sherpa-ONNX 缁戝畾锛堜粎涓€娆★級
      if (!_bindingsInitialized) {
        try {
          initBindings();
          _bindingsInitialized = true;
          debugPrint('[WakeWordService] bindings 初始化成功');
        } catch (e) {
          debugPrint('[WakeWordService] bindings 可能已初始化完成: $e');
          // 缁х画鎵ц锛屽洜涓哄彲鑳藉凡缁忓垵濮嬪寲杩囦簡
          _bindingsInitialized = true;
        }
      }

      // 鑾峰彇妯″瀷鐩綍
      final modelDir = await _getModelDirectory();

      // 澶嶅埗 assets 涓殑妯″瀷鍒板簲鐢ㄧ洰褰?
      await _copyAssetsToDir(modelDir.path);
      await _syncSavedKeywordsToFile();

      final encoder =
          '${modelDir.path}/encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx';
      final decoder =
          '${modelDir.path}/decoder-epoch-12-avg-2-chunk-16-left-64.onnx';
      final joiner =
          '${modelDir.path}/joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx';
      final tokens = '${modelDir.path}/tokens.txt';
      final keywordsFile = '${modelDir.path}/keywords.txt';

      // 妫€鏌ユā鍨嬫枃浠舵槸鍚﹀瓨鍦?
      final files = [encoder, decoder, joiner, tokens, keywordsFile];
      for (final file in files) {
        if (!await File(file).exists()) {
          throw Exception('模型文件不存在: $file');
        }
      }

      // 鍒涘缓妯″瀷閰嶇疆
      final modelConfig = OnlineModelConfig(
        transducer: OnlineTransducerModelConfig(
          encoder: encoder,
          decoder: decoder,
          joiner: joiner,
        ),
        tokens: tokens,
        numThreads: 1,
        provider: 'cpu',
      );

      _keywordsThreshold = await _settingsService.getWakeWordThreshold();

      // 鍒涘缓鍏抽敭璇嶆娴嬮厤缃?
      final config = KeywordSpotterConfig(
        model: modelConfig,
        keywordsFile: keywordsFile,
        keywordsScore: 1.0,
        keywordsThreshold: _keywordsThreshold,
        numTrailingBlanks: 1,
      );

      // 鍒涘缓鍏抽敭璇嶆娴嬪櫒
      _spotter = KeywordSpotter(config);

      // 鍒涘缓闊抽娴?
      _stream = _spotter!.createStream();

      // 鍒涘缓褰曢煶鍣紙濡傛灉宸插け鏁堝垯閲嶆柊鍒涘缓锛?
      if (_recorder == null) {
        _recorder = AudioRecorder();
      }

      _isInitialized = true;
      _statusController.add('唤醒词已就绪（请说“小记”唤醒）');
      debugPrint('[WakeWordService] 初始化完成');
    } catch (e, stackTrace) {
      _statusController.add('初始化失败: $e');
      debugPrint('[WakeWordService] 初始化错误: $e');
      debugPrint(stackTrace.toString());
      // 涓?rethrow锛岃搴旂敤缁х画杩愯
    }
  }

  /// 鑾峰彇妯″瀷鐩綍
  Future<Directory> _getModelDirectory() async {
    final appDir = await getApplicationSupportDirectory();
    final modelDir = Directory('${appDir.path}/sherpa-kws');

    if (!await modelDir.exists()) {
      await modelDir.create(recursive: true);
    }

    return modelDir;
  }

  /// 浠?assets 澶嶅埗妯″瀷鏂囦欢
  Future<void> _copyAssetsToDir(String targetDir) async {
    final files = [
      'encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx',
      'joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx',
      'decoder-epoch-12-avg-2-chunk-16-left-64.onnx',
      'tokens.txt',
      'keywords.txt',
    ];

    for (final file in files) {
      final targetPath = '$targetDir/$file';
      final targetFile = File(targetPath);

      if (!await targetFile.exists()) {
        _statusController.add('正在复制 $file...');
        try {
          final data = await rootBundle.load('assets/models/sherpa-kws/$file');
          await targetFile.writeAsBytes(data.buffer.asUint8List());
          debugPrint('[WakeWordService] 复制 $file 成功');
        } catch (e) {
          debugPrint('[WakeWordService] 复制 $file 失败: $e');
        }
      }
    }
  }

  /// 寮€濮嬬洃鍚敜閱掕瘝
  Future<void> _syncSavedKeywordsToFile() async {
    final savedKeywords = await _settingsService.getCustomWakeWords();
    if (savedKeywords.isEmpty) {
      return;
    }
    await _updateKeywordsFile(savedKeywords);
  }

  Future<void> startListening() async {
    if (!_isInitialized) {
      debugPrint('[WakeWordService] 未初始化，无法开始监听');
      return;
    }

    // 濡傛灉宸插湪鐩戝惉锛屽厛寮哄埗鍋滄鏃tream锛堥槻姝?app 琚潃姝诲悗 stream 澶辨晥浣?_isListening 浠嶄负 true 鐨勬儏鍐碉級
    if (_isListening) {
      debugPrint('[WakeWordService] 已在监听中，先停止旧 stream');
      await stopListening();
    }

    // 强制重建录音器，确保音频硬件状态干净
    try {
      await _recorder?.stop();
    } catch (_) {}
    try {
      await _recorder?.dispose();
    } catch (_) {}
    _recorder = AudioRecorder();
    debugPrint('[WakeWordService] 录音器已重建');

    try {
      _statusController.add('正在监听唤醒词...');
      _streamGeneration++; // 閫掑 generation锛屽簾寮冩棫 stream

      // 妫€鏌ュ苟璇锋眰楹﹀厠椋庢潈闄?
      bool hasPermission = false;
      try {
        hasPermission = await _recorder!.hasPermission();
      } catch (e) {
        debugPrint('[WakeWordService] 检查权限失败: $e');
        hasPermission = false;
      }

      if (hasPermission) {
        // 寮€濮嬪綍闊筹紙娴佸紡褰曢煶锛?
        final stream = await _recorder!.startStream(
          const RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: 16000,
            numChannels: 1,
          ),
        );

        // 妫€鏌ユ槸鍚﹀凡琚柊鐨?startListening 搴熷純
        final myGeneration = _streamGeneration;

        _isListening = true;
        _statusController.add('唤醒词监听中（请说“小记”唤醒）');

        // 鐩戝惉闊抽娴?
        stream.listen(
          (data) {
            // 鍙湁褰撳墠 generation 鐨?stream 鎵嶅鐞嗘暟鎹?
            if (myGeneration == _streamGeneration) {
              _processAudioData(data);
            }
          },
          onError: (e) {
            debugPrint('[WakeWordService] 音频流错误: $e');
            if (myGeneration == _streamGeneration) {
              _isListening = false;
            }
          },
          onDone: () {
            debugPrint('[WakeWordService] 音频流结束');
            if (myGeneration == _streamGeneration) {
              _isListening = false;
            }
          },
        );

        debugPrint(
            '[WakeWordService] 开始监听唤醒词 (generation=$_streamGeneration)');
      } else {
        _statusController.add('麦克风权限被拒绝');
        debugPrint('[WakeWordService] 麦克风权限被拒绝');
      }
    } catch (e) {
      _isListening = false;
      _statusController.add('监听失败: $e');
      debugPrint('[WakeWordService] 监听失败: $e');
      // 涓?rethrow锛岃搴旂敤缁х画杩愯
    }
  }

  /// 澶勭悊闊抽鏁版嵁
  void _processAudioData(Uint8List audioData) {
    if (!_isListening || _stream == null || _spotter == null) return;

    try {
      // 灏嗛煶棰戞暟鎹浆鎹负 float32 鏍煎紡
      final samples = _int16ToFloat32(audioData);

      if (samples.isEmpty) return;

      // 閫佸叆鍏抽敭璇嶆娴嬪櫒
      _stream!.acceptWaveform(samples: samples, sampleRate: 16000);

      // 降频解码：不是每个音频块都 decode，减少 UI isolate 持续高负载
      _decodeChunkCounter++;
      if (_decodeChunkCounter < _decodeEveryNChunks) {
        return;
      }
      _decodeChunkCounter = 0;

      if (_isDecoding) {
        return;
      }

      _isDecoding = true;
      try {
        if (_spotter!.isReady(_stream!)) {
          _spotter!.decode(_stream!);

          // 鑾峰彇缁撴灉
          final result = _spotter!.getResult(_stream!);

          if (result.keyword.isNotEmpty) {
            debugPrint('[WakeWordService] 检测到唤醒词: ${result.keyword}');
            unawaited(_settingsService.incrementWakeCount());
            _wakeWordController.add(result.keyword);
            _statusController.add('已唤醒: ${result.keyword}');

            // 閲嶇疆娴?
            _spotter!.reset(_stream!);
          }
        }
      } finally {
        _isDecoding = false;
      }
    } catch (e) {
      debugPrint('[WakeWordService] 音频处理错误: $e');
      _isDecoding = false;
    }
  }

  /// 灏?int16 杞崲涓?float32
  Float32List _int16ToFloat32(Uint8List data) {
    final result = Float32List(data.length ~/ 2);
    for (var i = 0; i < result.length; i++) {
      final int16 = data[i * 2] | (data[i * 2 + 1] << 8);
      final sample = int16 > 32767 ? int16 - 65536 : int16;
      result[i] = sample / 32768.0;
    }
    return result;
  }

  /// 鍋滄鐩戝惉
  Future<void> stopListening() async {
    if (!_isListening) return;

    _isListening = false;
    try {
      await _recorder?.stop();
      _statusController.add('唤醒词监听已停止');
      debugPrint('[WakeWordService] 停止监听');
    } catch (e) {
      debugPrint('[WakeWordService] 停止监听失败（recorder 可能已失效）: $e');
      // recorder 鍙兘宸插け鏁堬紝浣嗕笉瑕佺疆 null鈥斺€攕tartListening() 浼氬鐞嗛噸寤?
    }
  }

  /// 妯℃嫙鍞ら啋锛堢敤浜庢祴璇曪級
  void simulateWakeWord() {
    debugPrint('[WakeWordService] 模拟唤醒');
    _wakeWordController.add('小记');
    _statusController.add('已唤醒（模拟）');
  }

  /// 鑾峰彇淇濆瓨鐨勫敜閱掕瘝鍒楄〃
  Future<List<String>> getSavedKeywords() async {
    return _settingsService.getCustomWakeWords();
  }

  /// 淇濆瓨鍞ら啋璇嶅垪琛?
  Future<void> saveKeywords(List<String> keywords) async {
    await _settingsService.setCustomWakeWords(keywords);
  }

  /// 鏇存柊鍞ら啋璇?
  Future<void> updateKeywords(List<String> newKeywords) async {
    // 淇濆瓨鍏抽敭璇?
    final normalizedKeywords = <String>[];
    final seenKeywords = <String>{};
    for (final keyword in newKeywords) {
      final normalizedKeyword = keyword.trim();
      if (!isSupportedCustomWakeWord(normalizedKeyword)) {
        continue;
      }
      if (seenKeywords.add(normalizedKeyword)) {
        normalizedKeywords.add(normalizedKeyword);
      }
    }

    await saveKeywords(normalizedKeywords);

    // 閲嶆柊鍔犺浇鍏抽敭璇嶆枃浠?
    await _updateKeywordsFile(normalizedKeywords);

    if (!_isInitialized) {
      _statusController.add('唤醒词已更新');
      debugPrint('[WakeWordService] 唤醒词已保存，等待下次初始化加载: $newKeywords');
      return;
    }

    // 閲嶆柊鍒涘缓妫€娴嬪櫒
    await _recreateSpotter(restartListening: _isListening);

    _statusController.add('唤醒词已更新');
    debugPrint('[WakeWordService] 唤醒词已更新: $newKeywords');
  }

  /// 鏇存柊鍏抽敭璇嶆枃浠?
  Future<void> _updateKeywordsFile(List<String> keywords) async {
    final modelDir = await _getModelDirectory();
    final keywordsFile = File('${modelDir.path}/keywords.txt');
    final bundledContent = await _loadBundledKeywordsContent();
    final mergedContent = mergeWakeWordKeywordsFileContent(
      bundledContent: bundledContent,
      customKeywords: keywords,
    );

    await keywordsFile.writeAsString(mergedContent);
    debugPrint('[WakeWordService] 关键词文件已更新');
  }

  Future<String> _loadBundledKeywordsContent() async {
    if (_bundledKeywordsContentCache != null) {
      return _bundledKeywordsContentCache!;
    }
    _bundledKeywordsContentCache =
        await rootBundle.loadString('assets/models/sherpa-kws/keywords.txt');
    return _bundledKeywordsContentCache!;
  }

  Future<void> updateThreshold(double threshold) async {
    final normalizedThreshold = threshold.clamp(0.10, 0.80).toDouble();
    _keywordsThreshold = normalizedThreshold;
    await _settingsService.setWakeWordThreshold(normalizedThreshold);

    if (_isInitialized) {
      await _recreateSpotter(restartListening: _isListening);
    }
  }

  /// 閲嶆柊鍒涘缓妫€娴嬪櫒
  Future<void> _recreateSpotter({required bool restartListening}) async {
    final modelDir = await _getModelDirectory();

    final encoder =
        '${modelDir.path}/encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx';
    final decoder =
        '${modelDir.path}/decoder-epoch-12-avg-2-chunk-16-left-64.onnx';
    final joiner =
        '${modelDir.path}/joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx';
    final tokens = '${modelDir.path}/tokens.txt';
    final keywordsFile = '${modelDir.path}/keywords.txt';

    // 鍋滄褰撳墠鐩戝惉
    await stopListening();

    // 閲婃斁鏃х殑妫€娴嬪櫒
    _stream?.free();
    _spotter?.free();

    // 鍒涘缓鏂扮殑妫€娴嬪櫒
    final modelConfig = OnlineModelConfig(
      transducer: OnlineTransducerModelConfig(
        encoder: encoder,
        decoder: decoder,
        joiner: joiner,
      ),
      tokens: tokens,
      numThreads: 1,
      provider: 'cpu',
    );

    final config = KeywordSpotterConfig(
      model: modelConfig,
      keywordsFile: keywordsFile,
      keywordsScore: 1.0,
      keywordsThreshold: _keywordsThreshold,
      numTrailingBlanks: 1,
    );

    _spotter = KeywordSpotter(config);
    _stream = _spotter!.createStream();

    // 閲嶆柊寮€濮嬬洃鍚?
    if (restartListening) {
      await startListening();
    }
  }

  /// 閲婃斁璧勬簮
  Future<void> dispose() async {
    await stopListening();
    _stream?.free();
    _spotter?.free();
    await _recorder?.dispose();
    _stream = null;
    _spotter = null;
    _recorder = null;
    _isInitialized = false;
    await _statusController.close();
    await _wakeWordController.close();
    debugPrint('[WakeWordService] 资源已释放');
  }
}
