import 'dart:async';

import 'package:flutter/material.dart';

import '../services/llm_service.dart';

import '../services/database_service.dart';

import '../services/sensevoice_service.dart';
import '../services/app_startup_orchestrator.dart';

import '../services/wake_word_service.dart';
import '../services/wake_word_settings_service.dart';
import '../services/voice_activation_policy.dart';

import '../services/tts_service.dart';
import '../services/wake_ack_service.dart';

import '../utils/time_processor.dart';

import '../utils/todo_time_parser.dart';

import '../channels/floating_overlay_channel.dart';

enum ModelLoadingStage {
  idle,
  llm,
  stt,
  tts,
  syncing,
}

enum HomeCommandFeedbackKind {
  expense,
  income,
  note,
  todo,
  query,
  lookup,
  success,
  error,
}

class HomeCommandFeedback {
  const HomeCommandFeedback({
    required this.kind,
    required this.title,
    required this.primaryText,
    this.secondaryText,
    required this.createdAt,
  });

  final HomeCommandFeedbackKind kind;
  final String title;
  final String primaryText;
  final String? secondaryText;
  final DateTime createdAt;
}

class _QueuedMessage {
  const _QueuedMessage({
    required this.text,
    this.showHomeFeedback = false,
    this.allowVoiceResponse = true,
  });

  final String text;
  final bool showHomeFeedback;
  final bool allowVoiceResponse;
}

String resolveTypeIdWithUserKeywords({
  required String modelTypeId,
  required String content,
  required Map<String, String> keywordToTypeId,
  required Set<String> allowedTypeIds,
}) {
  if (content.isEmpty || keywordToTypeId.isEmpty || allowedTypeIds.isEmpty) {
    return modelTypeId;
  }

  final sortedKeywords = keywordToTypeId.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  for (final keyword in sortedKeywords) {
    final mappedTypeId = keywordToTypeId[keyword];

    if (mappedTypeId == null) continue;

    if (!allowedTypeIds.contains(mappedTypeId)) continue;

    if (content.contains(keyword)) {
      return mappedTypeId;
    }
  }

  return modelTypeId;
}

class ResolvedRecordType {
  final String typeId;

  final String rootTypeId;

  const ResolvedRecordType({
    required this.typeId,
    required this.rootTypeId,
  });
}

ResolvedRecordType resolveRecordTypeByUserKeywords({
  required String modelRootTypeId,
  required String content,
  required Map<String, String> keywordToTypeId,
  required Map<String, String> childTypeToRootTypeId,
}) {
  final matchedTypeId = resolveTypeIdWithUserKeywords(
    modelTypeId: modelRootTypeId,
    content: content,
    keywordToTypeId: keywordToTypeId,
    allowedTypeIds: childTypeToRootTypeId.keys.toSet(),
  );

  if (matchedTypeId == modelRootTypeId) {
    return ResolvedRecordType(
      typeId: modelRootTypeId,
      rootTypeId: modelRootTypeId,
    );
  }

  final resolvedRootTypeId = childTypeToRootTypeId[matchedTypeId];

  if (resolvedRootTypeId == null) {
    return ResolvedRecordType(
      typeId: modelRootTypeId,
      rootTypeId: modelRootTypeId,
    );
  }

  return ResolvedRecordType(
    typeId: matchedTypeId,
    rootTypeId: resolvedRootTypeId,
  );
}

class AppProvider extends ChangeNotifier with WidgetsBindingObserver {
  @visibleForTesting
  Duration get blockingTtsInitializationTimeout => const Duration(seconds: 12);

  @visibleForTesting
  Duration get deferredTtsWarmUpTimeout => const Duration(seconds: 6);

  AppProvider() {
    // Make provider construction safe in tests and other non-app entrypoints.
    WidgetsFlutterBinding.ensureInitialized().addObserver(this);
    _ensureWakeWordListenerRegistered();
    _configureTtsService();
    debugPrint('[AppProvider] 生命周期观察者已注册');
  }

  late final AppStartupOrchestrator _startupOrchestrator =
      AppStartupOrchestrator(
    loadLlm: loadBuiltinModel,
    shouldPrepareVoiceFeatures: _shouldPrepareVoiceFeaturesAtStartup,
    prepareVoiceFeatures: _prepareVoiceFeaturesForBlockingStartup,
  );

  final LlmService _llmService = LlmService();

  final DatabaseService _databaseService = DatabaseService();

  final SenseVoiceService _senseVoiceService = SenseVoiceService();

  final WakeWordService _wakeWordService = WakeWordService();
  final WakeWordSettingsService _wakeWordSettingsService =
      WakeWordSettingsService();

  final TTSService _ttsService = TTSService();
  StreamSubscription<void>? _wakeWordSubscription;
  Future<void>? _voicePreparationFuture;
  Future<void>? _senseVoiceInitializationFuture;
  Future<void>? _blockingModelLoadingFuture;
  Future<void>? _bootstrapAppFuture;
  bool _senseVoiceStreamsBound = false;
  bool _voiceWarmupScheduled = false;

  bool _isModelLoaded = false;

  bool _isProcessing = false;

  bool _showSubType = false;

  Map<String, dynamic> _subTypeGroupedData = {};

  String _modelStatus = '未加载';

  List<Map<String, dynamic>> _messages = [];


  // App 鏄惁鍦ㄥ墠鍙?
  bool _isAppInForeground = true;

  // 娑堟伅闃熷垪

  final List<_QueuedMessage> _messageQueue = [];

  String _currentProcessingText = ''; // 褰撳墠姝ｅ湪澶勭悊鐨勬枃鏈?
  final List<HomeCommandFeedback> _homeCommandFeedbacks = [];

  // 鏁版嵁鍒锋柊鏍囧織

  int _dataVersion = 0;

  // 璇煶璇嗗埆鐘舵€?

  bool _isSenseVoiceInitialized = false;
  bool _isVoiceFeaturesPreparing = false;
  bool _isVoiceFeaturesReady = false;
  ModelLoadingStage _modelLoadingStage = ModelLoadingStage.idle;
  String? _voicePreparationErrorMessage;

  bool _isListening = false;
  bool _isDisposed = false;
  Future<void> Function()? _debugInitializeSenseVoiceOverride;

  // 鍞ら啋璇嶆娴嬫爣蹇?
  bool _wakeWordTriggered = false;
  bool get wakeWordTriggered => _wakeWordTriggered;
  bool _isForegroundWakeFlowRunning = false;
  bool get isForegroundWakeFlowRunning => _isForegroundWakeFlowRunning;
  bool _isBackgroundWakeFlowRunning = false;
  bool get isBackgroundWakeFlowRunning => _isBackgroundWakeFlowRunning;
  bool _wakeWordBackgroundRefreshPending = false;
  bool _wakeWordEnabled = false;
  bool _wakeWordDesiredEnabled = false;
  bool _hasWakeWordMicrophonePermission = false;
  bool _hasWakeWordOverlayPermission = false;
  bool _isWakeWordToggling = false;
  double _wakeWordThreshold = WakeWordSettingsService.defaultWakeWordThreshold;
  WakeWordUsageStats _wakeWordUsageStats = WakeWordUsageStats.empty;
  bool get wakeWordEnabled => _wakeWordEnabled;
  bool get wakeWordDesiredEnabled => _wakeWordDesiredEnabled;
  bool get hasWakeWordMicrophonePermission => _hasWakeWordMicrophonePermission;
  bool get hasWakeWordOverlayPermission => _hasWakeWordOverlayPermission;
  bool get isWakeWordToggling => _isWakeWordToggling;
  double get wakeWordThreshold => _wakeWordThreshold;
  WakeWordUsageStats get wakeWordUsageStats => _wakeWordUsageStats;
  String get wakeWordSensitivityLabel =>
      _wakeWordSettingsService.resolveWakeWordSensitivityLabel(
        _wakeWordThreshold,
      );

  /// 鍋滄鍞ら啋鏈嶅姟
  Future<void> stopWakeWordService() async {
    await _wakeWordService.stopListening();
  }

  /// 寮€濮嬪敜閱掓湇鍔?
  Future<void> startWakeWordService() async {
    if (!shouldSyncWakeWordRuntime(
      wakeWordEnabled: _wakeWordEnabled || _wakeWordDesiredEnabled,
      isForegroundWakeFlowRunning: _isForegroundWakeFlowRunning,
      isBackgroundWakeFlowRunning: _isBackgroundWakeFlowRunning,
    )) {
      debugPrint('[AppProvider] 当前唤醒流程未结束，跳过重启唤醒监听');
      return;
    }
    await refreshWakeWordSettings(syncRuntime: true);
  }

  String _speechStatus = '语音识别未初始化';

  String _recognizedText = '';

  bool get isModelLoaded => _isModelLoaded;
  bool get isVoiceFeaturesPreparing => _isVoiceFeaturesPreparing;
  bool get isVoiceFeaturesReady => _isVoiceFeaturesReady;
  String? get voicePreparationErrorMessage => _voicePreparationErrorMessage;
  bool get isBlockingModelLoading =>
      _modelLoadingStage != ModelLoadingStage.idle;
  ModelLoadingStage get modelLoadingStage => _modelLoadingStage;
  String get modelLoadingStageTitle {
    switch (_modelLoadingStage) {
      case ModelLoadingStage.idle:
        return '';
      case ModelLoadingStage.llm:
        return '正在加载 LLM';
      case ModelLoadingStage.stt:
        return '正在加载 STT';
      case ModelLoadingStage.tts:
        return '正在加载 TTS';
      case ModelLoadingStage.syncing:
        return '正在同步状态';
    }
  }

  String get modelLoadingStageDescription {
    switch (_modelLoadingStage) {
      case ModelLoadingStage.idle:
        return '';
      case ModelLoadingStage.llm:
        return '正在准备语义理解模型，请稍候';
      case ModelLoadingStage.stt:
        return '正在准备语音识别模型，请稍候';
      case ModelLoadingStage.tts:
        return '正在准备语音播报模型，请稍候';
      case ModelLoadingStage.syncing:
        return '正在同步唤醒词与后台运行状态，请稍候';
    }
  }

  String get modelLoadingGuidanceText =>
      '不想重复加载模型，请将 App 挂在后台不要杀进程\nApp 后台已做低功耗优化，日常使用更省电';

  Future<void> bootstrapAppOnLaunch() async {
    if (_bootstrapAppFuture != null) {
      return _bootstrapAppFuture!;
    }

    final bootstrapFuture = Future<void>(() async {
      _wakeWordDesiredEnabled =
          await _wakeWordSettingsService.isWakeWordEnabled();
      notifyListeners();
      _updateModelLoadingStage(ModelLoadingStage.llm);
      try {
        await _startupOrchestrator.bootstrap();
        _voicePreparationFuture = _startupOrchestrator.voiceInitialization;
        if (_voicePreparationFuture != null) {
          await _voicePreparationFuture;
        }
      } finally {
        _clearModelLoadingStage();
        _bootstrapAppFuture = null;
      }
    });

    _bootstrapAppFuture = bootstrapFuture;
    notifyListeners();
    return bootstrapFuture;
  }

  Future<void> initializeTtsService() async {
    await _ttsService.initialize();
  }

  @visibleForTesting
  Future<String> debugExecuteCommand(Map<String, dynamic> cmd) {
    return _executeCommand(cmd);
  }

  @visibleForTesting
  Future<String> debugLookup(Map<String, dynamic> cmd) {
    return _databaseService.lookup(cmd);
  }

  @visibleForTesting
  Future<String> debugQuery(Map<String, dynamic> cmd) {
    return _databaseService.query(cmd);
  }

  @visibleForTesting
  Future<void> speakLookupResultForTesting(String text) {
    return TTSUtil.speakLookupResult(text);
  }

  @visibleForTesting
  Future<void> speakQueryResultForTesting(String text) {
    return TTSUtil.speakQueryResult(text);
  }

  @visibleForTesting
  Future<void> initializeTtsForTesting() {
    return _ttsService.initialize();
  }

  @visibleForTesting
  void debugSetInitializeSenseVoiceOverride(
    Future<void> Function()? override,
  ) {
    _debugInitializeSenseVoiceOverride = override;
  }

  Future<void> warmUpTtsService({
    Duration? timeout,
  }) async {
    await _ttsService.warmUp(
      timeout: timeout ?? deferredTtsWarmUpTimeout,
    );
    await WakeAckService.instance.ensurePrepared();
  }

  /// 闃熷垪涓殑娑堟伅鏁伴噺

  int get queueLength => _messageQueue.length;

  /// 鑾峰彇褰撳墠姝ｅ湪澶勭悊鐨勬枃鏈?

  String get currentProcessingText => _currentProcessingText;

  /// 鑾峰彇闃熷垪涓殑鎵€鏈夋枃鏈紙鐢ㄤ簬鏄剧ず鎺掗槦鍒楄〃锛?

  List<String> get queuedMessages =>
      _messageQueue.map((message) => message.text).toList(growable: false);

  /// 鏄惁姝ｅ湪澶勭悊

  bool get isProcessing => _isProcessing;
  List<HomeCommandFeedback> get homeCommandFeedbacks =>
      List.unmodifiable(_homeCommandFeedbacks);
  HomeCommandFeedback? get homeCommandFeedback =>
      _homeCommandFeedbacks.isEmpty ? null : _homeCommandFeedbacks.last;

  /// 瀛愮被鍨嬫樉绀哄紑鍏?

  bool get showSubType => _showSubType;

  /// 鑾峰彇瀛愮被鍨嬪垎缁勬暟鎹?

  Map<String, dynamic> get subTypeGroupedData => _subTypeGroupedData;

  /// 鍒囨崲瀛愮被鍨嬫樉绀哄紑鍏?

  void toggleShowSubType() {
    _showSubType = !_showSubType;

    if (_showSubType) {
      _loadSubTypeGroupedData();
    }

    notifyListeners();
  }

  /// 鏁版嵁鐗堟湰鍙凤紝姣忔鏁版嵁鏇存柊鏃堕€掑锛岄〉闈㈢洃鍚鏍囧織鍒锋柊

  int get dataVersion => _dataVersion;

  /// 瑙﹀彂鏁版嵁鍒锋柊

  void refreshData() {
    _dataVersion++;

    notifyListeners();
  }

  /// 閫氱煡鏁版嵁宸叉洿鏀癸紙璺ㄦā鍧楀悓姝ワ級

  void notifyDataChanged() {
    debugPrint('[AppProvider] notifyDataChanged called');

    _dataVersion++;

    notifyListeners();
  }

  /// 鍔犺浇瀛愮被鍨嬪垎缁勬暟鎹?

  Future<void> _loadSubTypeGroupedData() async {
    try {
      final allRecords = await _databaseService.getAllRecords();

      final allTypes = await _databaseService.getAllTypes();

      // 鎸塺ootTypeId鍒嗙粍

      final groupedData = <String, dynamic>{};

      for (final rootTypeId in ['0', '1', '2']) {
        final rootRecords =
            allRecords.where((r) => r['root_type_id'] == rootTypeId).toList();

        final childTypes =
            allTypes.where((t) => t['parent_id'] == rootTypeId).toList();

        final sections = <Map<String, dynamic>>[];

        // 娣诲姞鐖剁被鍨媠ection锛堝寘鍚病鏈夊瓙绫诲瀷鐨勮褰曪級

        final parentRecords =
            rootRecords.where((r) => r['type_id'] == rootTypeId).toList();

        if (parentRecords.isNotEmpty) {
          sections.add({
            'typeId': rootTypeId,
            'typeName': _getRootTypeName(rootTypeId),
            'isParent': true,
            'records': parentRecords,
          });
        }

        // 娣诲姞瀛愮被鍨媠ections

        for (final childType in childTypes) {
          final childTypeId = childType['id'] as String;

          final childRecords =
              rootRecords.where((r) => r['type_id'] == childTypeId).toList();

          if (childRecords.isNotEmpty) {
            sections.add({
              'typeId': childTypeId,
              'typeName': childType['name'] as String,
              'isParent': false,
              'records': childRecords,
            });
          }
        }

        if (sections.isNotEmpty) {
          groupedData[rootTypeId] = {
            'rootTypeId': rootTypeId,
            'sections': sections,
          };
        }
      }

      _subTypeGroupedData = groupedData;

      notifyListeners();
    } catch (e) {
      debugPrint('[AppProvider] 加载子类型分组数据失败: $e');
    }
  }

  /// 鑾峰彇鏍圭被鍨嬪悕绉?

  String _getRootTypeName(String rootTypeId) {
    switch (rootTypeId) {
      case '0':
        return '媒体记录';

      case '1':
        return '待办事项';

      case '2':
        return '笔记备忘';

      default:
        return '其他';
    }
  }

  /// 瑙ｆ瀽鏃堕棿鍏抽敭璇嶅苟杩斿洖鏃堕棿鎴?

  /// 鏀寔锛氭槰澶┿€佸墠澶┿€佷笂涓湀銆?鍙枫€?鍙枫€?0鍙风瓑

  /// 瑙ｆ瀽鏃堕棿鍏抽敭璇嶏紝杩斿洖姣鏃堕棿鎴?

  ///

  /// 鏀寔鏍煎紡锛?

  /// - 鍏蜂綋鏃ユ湡: YYYY-MM-DD銆乆鏈圶鍙?

  /// - 鐩稿鏃堕棿: 浠婂ぉ銆佹槰澶┿€佸墠澶┿€佸ぇ鍓嶅ぉ銆佸墠X澶?

  /// - 鏈堜唤: 涓婁釜鏈堛€佹湰鏈?

  /// - 瀛ｅ害: 杩欎釜瀛ｅ害銆佷笂涓搴?

  /// - 骞翠唤: 鍘诲勾銆佸墠骞淬€佷粖骞?

  ///

  /// 杩斿洖璇ユ椂闂磋寖鍥寸殑璧峰鏃堕棿鎴筹紙褰撳ぉ鐨?0:00:00锛?

  int? parseTimeKeyword(String? keyword) {
    if (keyword == null || keyword.isEmpty) return null;

    debugPrint('[TimeParsing] parseTimeKeyword 输入: $keyword');

    // 浣跨敤 TimeProcessor 瑙ｆ瀽鏃堕棿

    final range = TimeProcessor.processTimeRange(keyword);

    debugPrint('[TimeParsing] parseTimeKeyword 解析结果: $range');

    if (range == null) return null;

    // 杩斿洖鏃堕棿鑼冨洿鐨勮捣濮嬫椂闂存埑

    final result = range.start.millisecondsSinceEpoch;

    debugPrint('[TimeParsing] parseTimeKeyword 返回时间戳: $result');

    return result;
  }

  String get modelStatus => _modelStatus;

  String? get modelPath => _llmService.modelPath;

  List<Map<String, dynamic>> get messages => _messages;


  // 璇煶璇嗗埆 getter

  bool get isSenseVoiceInitialized => _isSenseVoiceInitialized;

  bool get isListening => _isListening;

  String get speechStatus => _speechStatus;

  String get recognizedText => _recognizedText;

  Stream<String> get speechStatusStream => _senseVoiceService.statusStream;
  Stream<String> get speechTextStream => _senseVoiceService.textStream;
  Stream<String> get speechStoppedStream => _senseVoiceService.stoppedStream;

  /// 浠庢墜鏈哄瓨鍌ㄥ姞杞芥ā鍨嬶紙鎺ㄨ崘鏂瑰紡锛?

  ///

  /// 妯″瀷鏂囦欢璺緞绀轰緥锛?

  /// - /storage/emulated/0/Download/v3_q8.gguf

  /// - /sdcard/Download/v3_q8.gguf

  Future<void> loadModelFromStorage(String filePath) async {
    _modelStatus = 'loading';

    notifyListeners();

    try {
      await _llmService.loadModelFromStorage(filePath);

      _isModelLoaded = true;
      _maybePrepareVoiceFeaturesAfterModelReady();
      _modelStatus = 'loaded';
    } catch (e) {
      _modelStatus = 'load_failed: $e';
      _isModelLoaded = false;
    }

    notifyListeners();
  }

  /// 浠?assets 鍔犺浇妯″瀷锛堜細鎵撳寘杩?APK锛屼笉鎺ㄨ崘锛?

  Future<void> loadModel(String modelPath) async {
    _modelStatus = 'loading';

    notifyListeners();

    try {
      await _llmService.loadModelFromStorage(modelPath);

      _isModelLoaded = true;
      _maybePrepareVoiceFeaturesAfterModelReady();
      _modelStatus = 'loaded';
    } catch (e) {
      _modelStatus = 'load_failed: $e';
      _isModelLoaded = false;
    }

    notifyListeners();
  }

  /// 鍔犺浇鍐呯疆妯″瀷锛堜粠 assets锛?

  Future<void> loadBuiltinModel() async {
    _modelStatus = 'loading_builtin_model';

    notifyListeners();

    try {
      await _llmService.loadBuiltinModel();

      _isModelLoaded = true;
      _maybePrepareVoiceFeaturesAfterModelReady();
      _modelStatus = 'builtin_model_loaded';
    } catch (e) {
      _modelStatus = 'load_failed: $e';
      _isModelLoaded = false;
    }

    notifyListeners();
  }

  /// 鍒濆鍖?SenseVoice 璇煶璇嗗埆

  Future<void> initializeSenseVoice() async {
    if (_isSenseVoiceInitialized) return;
    if (_senseVoiceInitializationFuture != null) {
      return _senseVoiceInitializationFuture!;
    }

    _speechStatus = 'sensevoice_initializing';
    notifyListeners();

    final initialization = Future<void>(() async {
      try {
        if (_debugInitializeSenseVoiceOverride != null) {
          await _debugInitializeSenseVoiceOverride!();
          _isSenseVoiceInitialized = true;
          _speechStatus = 'sensevoice_ready';
          return;
        }

        if (!_senseVoiceStreamsBound) {
          _senseVoiceService.statusStream.listen((status) {
            _speechStatus = status;
            notifyListeners();
          });

          _senseVoiceService.textStream.listen((text) {
            _recognizedText = text;
            notifyListeners();
          });

          _senseVoiceStreamsBound = true;
        }

        await _senseVoiceService.initialize();

        _isSenseVoiceInitialized = true;
        _speechStatus = 'sensevoice_ready';
      } catch (e) {
        _speechStatus = 'sensevoice_failed: $e';
        _isSenseVoiceInitialized = false;
      } finally {
        _senseVoiceInitializationFuture = null;
        notifyListeners();
      }
    });

    _senseVoiceInitializationFuture = initialization;
    return initialization;
  }

  Future<bool> ensureSenseVoiceReadyForManualInput() async {
    if (_isSenseVoiceInitialized) {
      return true;
    }

    _voicePreparationErrorMessage = null;
    _updateModelLoadingStage(ModelLoadingStage.stt);
    try {
      await initializeSenseVoice();
      return _isSenseVoiceInitialized;
    } catch (e) {
      _voicePreparationErrorMessage = '语音识别模型加载失败：$e';
      return false;
    } finally {
      _clearModelLoadingStage();
      notifyListeners();
    }
  }

  /// 妫€鏌ュ苟璇锋眰褰曢煶鏉冮檺

  Future<bool> checkAndRequestPermission() async {
    // 鍏堟鏌ユ潈闄?

    bool hasPermission = await _senseVoiceService.checkPermission();

    if (!hasPermission) {
      // 璇锋眰鏉冮檺

      hasPermission = await _senseVoiceService.requestPermission();
    }

    return hasPermission;
  }

  /// 寮€濮嬭闊宠瘑鍒?
  /// 杩斿洖 true 濡傛灉鎴愬姛寮€濮嬪綍闊筹紝false 濡傛灉澶辫触锛堝 SenseVoice 鏈垵濮嬪寲锛?
  Future<void> refreshWakeWordSettings({bool syncRuntime = false}) async {
    final enabled = await _wakeWordSettingsService.isWakeWordEnabled();
    final threshold = await _wakeWordSettingsService.getWakeWordThreshold();
    final usageStats = await _wakeWordSettingsService.getUsageStats();
    final microphonePermission = await _senseVoiceService.checkPermission();
    final overlayPermission =
        await FloatingOverlayChannel.checkOverlayPermission();
    final runtimeState = resolveWakeWordRuntimeState(
      persistedEnabled: enabled,
      microphonePermission: microphonePermission,
      overlayPermission: overlayPermission,
    );

    _hasWakeWordMicrophonePermission = microphonePermission;
    _hasWakeWordOverlayPermission = overlayPermission;
    _wakeWordDesiredEnabled = runtimeState.desiredEnabled;
    _wakeWordEnabled = runtimeState.runtimeEnabled;
    _wakeWordThreshold = threshold;
    _wakeWordUsageStats = usageStats;
    if (!runtimeState.runtimeEnabled) {
      _isVoiceFeaturesReady = false;
    }

    if (syncRuntime) {
      await _syncWakeWordRuntime();
    }

    notifyListeners();
  }

  Future<void> _prepareVoiceFeaturesForBlockingStartup() async {
    await _runBlockingVoiceModelLoading(includeLlm: false);
  }

  Future<void> _runBlockingVoiceModelLoading({required bool includeLlm}) async {
    if (_blockingModelLoadingFuture != null) {
      return _blockingModelLoadingFuture!;
    }

    final loading = Future<void>(() async {
      _isVoiceFeaturesPreparing = true;
      _isVoiceFeaturesReady = false;
      _voicePreparationErrorMessage = null;

      try {
        if (includeLlm && !_isModelLoaded) {
          _updateModelLoadingStage(ModelLoadingStage.llm);
          await loadBuiltinModel();
        }

        _updateModelLoadingStage(ModelLoadingStage.stt);
        await initializeSenseVoice();

        _updateModelLoadingStage(ModelLoadingStage.tts);
        await initializeTtsService().timeout(blockingTtsInitializationTimeout);

        _updateModelLoadingStage(ModelLoadingStage.syncing);
        await refreshWakeWordSettings(syncRuntime: true);
        _isVoiceFeaturesReady = true;
        _triggerNonBlockingTtsWarmUp();
      } on TimeoutException {
        _isVoiceFeaturesReady = false;
        _voicePreparationErrorMessage = '语音合成模型加载超时，请重试';
        rethrow;
      } catch (e) {
        _isVoiceFeaturesReady = false;
        _voicePreparationErrorMessage = '语音合成模型加载失败：$e';
        rethrow;
      } finally {
        _isVoiceFeaturesPreparing = false;
        _clearModelLoadingStage();
        notifyListeners();
      }
    });

    _blockingModelLoadingFuture = loading;
    try {
      await loading;
    } finally {
      _blockingModelLoadingFuture = null;
    }
  }

  void _updateModelLoadingStage(ModelLoadingStage stage) {
    _modelLoadingStage = stage;
    notifyListeners();
  }

  void _clearModelLoadingStage() {
    _modelLoadingStage = ModelLoadingStage.idle;
  }

  Future<bool> enableWakeWordFeature() async {
    _isWakeWordToggling = true;
    notifyListeners();

    try {
      final microphonePermission = await checkAndRequestPermission();
      _hasWakeWordMicrophonePermission = microphonePermission;

      var overlayPermission =
          await FloatingOverlayChannel.checkOverlayPermission();
      if (!overlayPermission) {
        await FloatingOverlayChannel.openOverlaySettings();
        overlayPermission =
            await FloatingOverlayChannel.checkOverlayPermission();
      }
      _hasWakeWordOverlayPermission = overlayPermission;

      if (!microphonePermission || !overlayPermission) {
        _wakeWordDesiredEnabled = false;
        _wakeWordEnabled = false;
        await _wakeWordSettingsService.setWakeWordEnabled(false);
        notifyListeners();
        return false;
      }

      await _wakeWordSettingsService.setWakeWordEnabled(true);
      _wakeWordDesiredEnabled = true;
      _wakeWordEnabled = true;
      await _runBlockingVoiceModelLoading(includeLlm: false);
      return true;
    } catch (e) {
      _wakeWordDesiredEnabled = false;
      _wakeWordEnabled = false;
      await _wakeWordSettingsService.setWakeWordEnabled(false);
      _voicePreparationErrorMessage ??= '启用失败：$e';
      debugPrint('[AppProvider] 启用唤醒服务失败: $e');
      notifyListeners();
      return false;
    } finally {
      _isWakeWordToggling = false;
      notifyListeners();
    }
  }

  Future<void> disableWakeWordFeature() async {
    _isWakeWordToggling = true;
    notifyListeners();
    try {
      await _wakeWordSettingsService.setWakeWordEnabled(false);
      _wakeWordDesiredEnabled = false;
      _wakeWordEnabled = false;
      _isVoiceFeaturesReady = false;
      _voicePreparationErrorMessage = null;
      await _wakeWordService.stopListening();
      await FloatingOverlayChannel.stopFloatingService();
    } finally {
      _isWakeWordToggling = false;
      notifyListeners();
    }
  }

  Future<bool> requestWakeWordMicrophonePermission() async {
    final granted = await checkAndRequestPermission();
    _hasWakeWordMicrophonePermission = granted;
    notifyListeners();
    return granted;
  }

  Future<void> openWakeWordOverlaySettings() async {
    await FloatingOverlayChannel.openOverlaySettings();
    _hasWakeWordOverlayPermission =
        await FloatingOverlayChannel.checkOverlayPermission();
    notifyListeners();
  }

  Future<void> updateWakeWordThreshold(double value) async {
    final normalizedValue = value.clamp(0.10, 0.80).toDouble();
    _wakeWordThreshold = normalizedValue;
    await _wakeWordService.updateThreshold(normalizedValue);
    notifyListeners();
  }

  Future<void> refreshWakeWordUsageStats() async {
    _wakeWordUsageStats = await _wakeWordSettingsService.getUsageStats();
    notifyListeners();
  }

  Future<void> _ensureWakeWordServiceStarted({bool forceRestart = false}) async {
    _ensureWakeWordListenerRegistered();
    if (!_wakeWordService.isInitialized) {
      await _wakeWordService.initialize();
    }
    if (!forceRestart && !shouldRestartWakeWordListener(
      isInitialized: _wakeWordService.isInitialized,
      isListening: _wakeWordService.isListening,
    )) {
      debugPrint('[AppProvider] 唤醒监听已在运行，跳过重复重启');
      return;
    }
    if (forceRestart) {
      debugPrint('[AppProvider] 强制重启唤醒监听（切换到后台）');
      await _wakeWordService.stopListening();
    }
    await _wakeWordService.startListening();
  }

  Future<void> _syncWakeWordForegroundService() async {
    if (shouldKeepWakeWordForegroundService(
      wakeWordEnabled: _wakeWordEnabled,
      isAppInForeground: _isAppInForeground,
      isForegroundWakeFlowRunning: _isForegroundWakeFlowRunning,
      isBackgroundWakeFlowRunning: _isBackgroundWakeFlowRunning,
    )) {
      await FloatingOverlayChannel.startFloatingService();
      return;
    }

    await FloatingOverlayChannel.stopFloatingService();
  }

  Future<void> _syncWakeWordRuntime() async {
    await _syncWakeWordForegroundService();

    if (!shouldActivateWakeWordRuntime(
          wakeWordEnabled: _wakeWordEnabled,
          isAppInForeground: _isAppInForeground,
        ) ||
        !shouldSyncWakeWordRuntime(
          wakeWordEnabled: _wakeWordEnabled,
          isForegroundWakeFlowRunning: _isForegroundWakeFlowRunning,
          isBackgroundWakeFlowRunning: _isBackgroundWakeFlowRunning,
        )) {
      await _wakeWordService.stopListening();
      _isVoiceFeaturesReady =
          _isForegroundWakeFlowRunning || _isBackgroundWakeFlowRunning;
      return;
    }

    await _ensureWakeWordServiceStarted(forceRestart: !_isAppInForeground);
    _isVoiceFeaturesReady = true;
    _scheduleDeferredVoiceWarmup();
  }

  void _configureTtsService() {
    TTSUtil.setTTSService(_ttsService);
    _ttsService.setOnBeforeSpeak(() async {
      await _senseVoiceService.pauseListening();
    });
    _ttsService.setOnAfterSpeak(() async {
      await _senseVoiceService.resumeListening();
    });
  }

  Future<bool> _shouldPrepareVoiceFeaturesAtStartup() async {
    return _wakeWordSettingsService.isWakeWordEnabled();
  }

  void _maybePrepareVoiceFeaturesAfterModelReady() {
    if (_voicePreparationFuture != null) {
      return;
    }

    _voicePreparationFuture = Future<void>(() async {
      if (await _shouldPrepareVoiceFeaturesAtStartup()) {
        await _prepareVoiceFeaturesInBackground();
      }
    });
  }

  Future<void> _prepareVoiceFeaturesInBackground() async {
    if (_isVoiceFeaturesPreparing) {
      return _voicePreparationFuture ?? Future.value();
    }

    if (!shouldSyncWakeWordRuntime(
      wakeWordEnabled: _wakeWordEnabled || _wakeWordDesiredEnabled,
      isForegroundWakeFlowRunning: _isForegroundWakeFlowRunning,
      isBackgroundWakeFlowRunning: _isBackgroundWakeFlowRunning,
    )) {
      debugPrint('[AppProvider] 当前有唤醒流程运行，跳过后台唤醒同步');
      return;
    }

    _isVoiceFeaturesPreparing = true;
    _isVoiceFeaturesReady = false;
    notifyListeners();

    try {
      await refreshWakeWordSettings();

      await _syncWakeWordRuntime();
    } finally {
      _isVoiceFeaturesPreparing = false;
      notifyListeners();
    }
  }

  void _scheduleDeferredVoiceWarmup({
    Duration delay = const Duration(seconds: 2),
  }) {
    if (_voiceWarmupScheduled ||
        !shouldActivateWakeWordRuntime(
          wakeWordEnabled: _wakeWordEnabled,
          isAppInForeground: _isAppInForeground,
        )) {
      return;
    }
    _voiceWarmupScheduled = true;

    Future<void>(() async {
      await Future<void>.delayed(delay);
      if (!_wakeWordEnabled || _isAppInForeground) {
        return;
      }

      try {
        if (!_ttsService.isInitialized) {
          await _ttsService.initialize();
        }

        await warmUpTtsService();

        await Future<void>.delayed(const Duration(milliseconds: 500));

        if (!_isSenseVoiceInitialized && !_isListening) {
          await initializeSenseVoice();
        }
      } catch (e) {
        debugPrint('[AppProvider] 延迟语音预热失败: $e');
      } finally {
        _voiceWarmupScheduled = false;
      }
    });
  }

  void _triggerNonBlockingTtsWarmUp() {
    unawaited(
      warmUpTtsService().catchError((Object error, StackTrace stackTrace) {
        debugPrint('[AppProvider] TTS 后台预热失败: $error');
      }),
    );
  }

  Future<void> _waitForUiIdle({
    Duration timeout = const Duration(seconds: 6),
    Duration pollInterval = const Duration(milliseconds: 200),
  }) async {
    final maxPolls =
        timeout.inMilliseconds ~/ pollInterval.inMilliseconds;
    for (var i = 0; i < maxPolls; i++) {
      if (_isOverlayUiIdle()) {
        return;
      }
      await Future<void>.delayed(pollInterval);
    }
    debugPrint(
      '[AppProvider] _waitForUiIdle timed out: '
      'isProcessing=$_isProcessing '
      'queue=${_messageQueue.length} '
      'isListening=$_isListening '
      'isTtsSpeaking=${_isTtsSpeakingForOverlayIdle()}',
    );
  }

  bool? _debugOverlayIdleTtsSpeakingOverride;

  bool _isOverlayUiIdle() {
    return !_isProcessing &&
        _messageQueue.isEmpty &&
        !_isListening &&
        !_isTtsSpeakingForOverlayIdle();
  }

  bool _isTtsSpeakingForOverlayIdle() {
    return _debugOverlayIdleTtsSpeakingOverride ?? _ttsService.isSpeaking;
  }

  void _ensureWakeWordListenerRegistered() {
    if (_wakeWordSubscription != null) return;

    _wakeWordSubscription = _wakeWordService.onWakeWord.listen((keyword) {
      debugPrint('[AppProvider] 收到唤醒词事件');
      unawaited(refreshWakeWordUsageStats());
      _onWakeWordDetected();
      FloatingOverlayChannel.triggerWakeWordCallback(keyword);
    });
  }

  Future<bool> startListening({
    bool autoStopEnabled = true,
    int? silenceDurationMs,
    int? maxWaitForFirstSpeechMs,
  }) async {
    debugPrint(
        '[AppProvider] startListening called, _isSenseVoiceInitialized: $_isSenseVoiceInitialized');

    if (!_isSenseVoiceInitialized) {
      debugPrint('[AppProvider] SenseVoice 未初始化，准备初始化');
      await initializeSenseVoice();
      if (!_isSenseVoiceInitialized) {
        _speechStatus = 'SenseVoice 未初始化';
        debugPrint('[AppProvider] SenseVoice 初始化失败');
        notifyListeners();
        return false;
      }
    }

    try {
      debugPrint('[AppProvider] 调用 _senseVoiceService.startListening()');
      await _senseVoiceService.startListening(
        autoStopEnabled: autoStopEnabled,
        silenceDurationMs: silenceDurationMs,
        maxWaitForFirstSpeechMs: maxWaitForFirstSpeechMs,
      );
      _isListening = true;
      _recognizedText = '';
      _speechStatus = '正在监听...';
      debugPrint('[AppProvider] 开始录音成功');
      notifyListeners();
      return true;
    } catch (e) {
      _speechStatus = '开始录音失败: $e';
      debugPrint('[AppProvider] 开始录音失败: $e');
      notifyListeners();
      return false;
    }
  }

  /// 鍋滄璇煶璇嗗埆骞跺彂閫佹秷鎭?

  Future<void> stopListeningAndSend() async {
    if (!_isListening) return;

    try {
      final text = await _senseVoiceService.stopListening();

      _isListening = false;

      if (text.isNotEmpty) {
        await sendMessage(text);
      }

      // 閲嶆柊寮€濮嬪敜閱掔洃鍚?

      await _wakeWordService.startListening();
    } catch (e) {
      _speechStatus = '停止录音失败: $e';
    }

    notifyListeners();
  }

  Future<String> stopListeningAndRecognize() async {
    if (!_isListening) return '';

    try {
      final text = await _senseVoiceService.stopListening();
      _isListening = false;
      _recognizedText = text;
      _speechStatus = text.isNotEmpty ? '识别完成' : '未识别到有效内容';
      return text;
    } catch (e) {
      _speechStatus = '停止录音失败: $e';
      return '';
    } finally {
      notifyListeners();
    }
  }

  /// 澶勭悊鐢卞閮ㄦ祦绋嬶紙渚嬪 VAD 鑷姩鍋滃綍锛夎繑鍥炵殑璇嗗埆鏂囨湰銆?
  /// 杩欎釜鍏ュ彛浼氬悓姝ュ唴閮?listening 鐘舵€侊紝閬垮厤鍞ら啋璺緞涓庨椤佃矾寰勭姸鎬佷笉涓€鑷淬€?
  Future<void> handleExternalSpeechResult(String text) async {
    _isListening = false;
    if (_isMeaningfulSpeechResult(text)) {
      await sendMessage(text);
    } else {
      _wakeWordUsageStats =
          await _wakeWordSettingsService.incrementSuspectedFalseWakeCount();
    }
    notifyListeners();
  }

  bool _isMeaningfulSpeechResult(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return false;
    }

    final compact = trimmed.replaceAll(RegExp(r'[\s\u3000]+'), '');
    if (compact.isEmpty) {
      return false;
    }

    return RegExp('[A-Za-z0-9\\u4E00-\\u9FFF]').hasMatch(compact);
  }

  String _latestAssistantResponseText() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      final message = _messages[i];
      if (message['role'] != 'assistant') {
        continue;
      }
      final content = message['content'];
      return content is String ? content : content?.toString() ?? '';
    }
    return '';
  }

  String? _latestAssistantCommandType() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      final message = _messages[i];
      if (message['role'] != 'assistant') {
        continue;
      }

      final command = message['command'];
      if (command is Map<String, dynamic>) {
        return command['type'] as String?;
      }
      if (command is Map) {
        return command['type']?.toString();
      }
      return null;
    }
    return null;
  }

  Future<void> _runBackgroundWakeFlow() async {
    if (_isBackgroundWakeFlowRunning) {
      debugPrint('[AppProvider] 后台唤醒流程已在执行，忽略重复触发');
      return;
    }
    if (_isDisposed) return;

    _isBackgroundWakeFlowRunning = true;
    if (!_isDisposed) {
      notifyListeners();
    }

    try {
      if (_isDisposed) return;
      await FloatingOverlayChannel.updateOverlayState('responding');

      if (_isDisposed) return;
      await prepareForWakeSpeechCapture();

      if (_isDisposed) return;
      try {
        await WakeAckService.instance.playWakeAck();
      } catch (e) {
        debugPrint('[AppProvider] 后台播放"我在"失败: $e');
      }

      await Future<void>.delayed(wakeAckPlaybackHandoffDelay);

      if (_isDisposed) return;
      await FloatingOverlayChannel.updateOverlayState('listening');

      final text = await captureWakeSpeech(
        timeout: const Duration(seconds: 30),
        autoStopEnabled: true,
        silenceDurationMs: 4500,
        maxWaitForFirstSpeechMs: 5000,
      );
      if (_isDisposed) return;
      FloatingOverlayChannel.triggerASRResultCallback(text);

      await FloatingOverlayChannel.updateOverlayState('processing');
      await handleExternalSpeechResult(text);
      await _waitForUiIdle(timeout: const Duration(seconds: 45));
      await Future<void>.delayed(overlayTtsCompletionSettleDelay);
      if (_isDisposed) return;

      final responseText = _latestAssistantResponseText();
      final commandType = _latestAssistantCommandType();
      final shouldSkipFloatingTts =
          commandType == 'QRY' || commandType == 'LOOKUP';

      if (responseText.trim().isNotEmpty && !shouldSkipFloatingTts) {
        await FloatingOverlayChannel.updateOverlayState('replying');
        await TTSUtil.speak(responseText, triggerCallbacks: false);
      }

      await FloatingOverlayChannel.updateOverlayState('idle');
      await FloatingOverlayChannel.hideFloatingUI();
    } catch (e) {
      debugPrint('[AppProvider] 后台唤醒流程失败: $e');
      if (!_isDisposed) {
        await FloatingOverlayChannel.updateOverlayState('error');
        await Future<void>.delayed(const Duration(milliseconds: 800));
        await FloatingOverlayChannel.hideFloatingUI();
      }
    } finally {
      _isBackgroundWakeFlowRunning = false;
      if (!_isDisposed) {
        notifyListeners();
      }
      try {
        if (!_isDisposed) {
          await _senseVoiceService.releaseRecorderForHandoff();
          await Future<void>.delayed(backgroundWakeMicrophoneHandoffDelay);
          await startWakeWordService();
        }
      } catch (e) {
        debugPrint('[AppProvider] 后台流程恢复唤醒监听失败: $e');
      }
    }
  }

  /// 鍋滄璇煶璇嗗埆锛堜笉鍙戦€侊級

  Future<void> stopListening() async {
    if (!_isListening) return;

    try {
      await _senseVoiceService.stopListening();

      _isListening = false;
    } catch (e) {
      _speechStatus = '停止录音失败: $e';
    }

    notifyListeners();
  }

  /// 閲嶇疆鍞ら啋璇嶆爣蹇?
  void resetWakeWordTriggered() {
    _wakeWordTriggered = false;
    notifyListeners(); // 閫氱煡 Consumer 鍒锋柊鐣岄潰锛岄伩鍏嶉噸澶嶆樉绀烘偓娴獥
  }

  bool consumeWakeWordTriggered() {
    if (!_wakeWordTriggered) return false;
    _wakeWordTriggered = false;
    return true;
  }

  void setForegroundWakeFlowRunning(bool value) {
    if (_isForegroundWakeFlowRunning == value) {
      return;
    }
    _isForegroundWakeFlowRunning = value;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetWakeWordTriggered(bool value) {
    _wakeWordTriggered = value;
    notifyListeners();
  }

  @visibleForTesting
  void debugSetAppInForeground(bool value) {
    _isAppInForeground = value;
  }

  @visibleForTesting
  void debugSetOverlayIdleInputs({
    required bool isProcessing,
    required bool isListening,
    required int queuedMessages,
    required bool isTtsSpeaking,
  }) {
    _isProcessing = isProcessing;
    _isListening = isListening;
    _messageQueue
      ..clear()
      ..addAll(
        List<_QueuedMessage>.filled(
          queuedMessages,
          const _QueuedMessage(text: 'debug'),
        ),
      );
    _debugOverlayIdleTtsSpeakingOverride = isTtsSpeaking;
  }

  @visibleForTesting
  void debugSetHomeUiState({
    bool? isModelLoaded,
    String? modelStatus,
    bool? isProcessing,
    int? queueLength,
    String? currentProcessingText,
  }) {
    if (isModelLoaded != null) {
      _isModelLoaded = isModelLoaded;
    }
    if (modelStatus != null) {
      _modelStatus = modelStatus;
    }
    if (isProcessing != null) {
      _isProcessing = isProcessing;
    }
    if (currentProcessingText != null) {
      _currentProcessingText = currentProcessingText;
    }
    if (queueLength != null) {
      _messageQueue
        ..clear()
        ..addAll(
          List<_QueuedMessage>.filled(
            queueLength,
            const _QueuedMessage(text: 'debug'),
          ),
        );
    }
    notifyListeners();
  }

  @visibleForTesting
  void debugSetHomeCommandFeedback(HomeCommandFeedback? feedback) {
    _homeCommandFeedbacks
      ..clear()
      ..addAll(feedback == null ? const [] : [feedback]);
    notifyListeners();
  }

  @visibleForTesting
  void debugSetHomeCommandFeedbacks(List<HomeCommandFeedback> feedbacks) {
    _homeCommandFeedbacks
      ..clear()
      ..addAll(
        feedbacks.length <= 2
            ? feedbacks
            : feedbacks.sublist(feedbacks.length - 2),
      );
    notifyListeners();
  }

  @visibleForTesting
  bool debugIsOverlayUiIdle() => _isOverlayUiIdle();

  @visibleForTesting
  Future<void> debugWaitForUiIdle({
    Duration timeout = const Duration(seconds: 6),
    Duration pollInterval = const Duration(milliseconds: 200),
  }) {
    return _waitForUiIdle(timeout: timeout, pollInterval: pollInterval);
  }

  @visibleForTesting
  Future<void> debugHandleWakeWordDetected() => _onWakeWordDetected();

  @visibleForTesting
  Duration get wakeFlowRecorderHandoffDelay =>
      const Duration(milliseconds: 350);

  @visibleForTesting
  Duration get wakeAckPlaybackHandoffDelay =>
      const Duration(milliseconds: 700);

  @visibleForTesting
  Duration get backgroundWakeMicrophoneHandoffDelay =>
      const Duration(milliseconds: 450);

  @visibleForTesting
  Duration get overlayTtsCompletionSettleDelay =>
      const Duration(milliseconds: 180);

  Future<void> prepareForWakeSpeechCapture() async {
    await _senseVoiceService.releaseRecorderForHandoff();
    await stopWakeWordService();
    await Future<void>.delayed(wakeFlowRecorderHandoffDelay);
  }

  Future<String> captureWakeSpeech({
    Duration timeout = const Duration(seconds: 30),
    bool autoStopEnabled = true,
    int? silenceDurationMs,
    int? maxWaitForFirstSpeechMs,
  }) async {
    final stoppedFuture = speechStoppedStream.first;
    final started = await startListening(
      autoStopEnabled: autoStopEnabled,
      silenceDurationMs: silenceDurationMs,
      maxWaitForFirstSpeechMs: maxWaitForFirstSpeechMs,
    );
    if (!started) {
      throw Exception('后台录音启动失败');
    }

    return stoppedFuture.timeout(
      timeout,
      onTimeout: () => '',
    );
  }

  Future<void> _restartWakeWordListenerForBackgroundIfNeeded() async {
    if (!_wakeWordBackgroundRefreshPending || _isAppInForeground) {
      return;
    }

    debugPrint('[AppProvider] refreshing wake-word listener for background');
    await _wakeWordService.stopListening();
    await Future<void>.delayed(backgroundWakeMicrophoneHandoffDelay);
    await _ensureWakeWordServiceStarted();
    _wakeWordBackgroundRefreshPending = false;
  }

  /// 鍞ら啋璇嶆娴嬪悗鐨勫鐞?
  Future<void> _onWakeWordDetected() async {
    debugPrint('[AppProvider] _onWakeWordDetected 被调用');

    if (_isBackgroundWakeFlowRunning) {
      debugPrint('[AppProvider] 后台流程执行中，忽略新的唤醒触发');
      return;
    }

    // 濡傛灉 App 涓嶅湪鍓嶅彴锛岀珛鍗虫樉绀哄師鐢熸偓娴獥 + 鐐逛寒灞忓箷
    // 杩欎笉渚濊禆 FloatingXiaojiWidget 鐨勬椂搴?
    if (!_isAppInForeground) {
      debugPrint('[AppProvider] App 不在前台，立即显示原生悬浮窗并点亮屏幕');
      await FloatingOverlayChannel.startFloatingService();
      await FloatingOverlayChannel.wakeScreen();
      await FloatingOverlayChannel.showFloatingUI();
      unawaited(_runBackgroundWakeFlow());
      return;
    }

    // 璁剧疆鍞ら啋鏍囧織锛岃鐣岄潰鏄剧ず瀵硅瘽妗?
    _wakeWordTriggered = true;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        _isAppInForeground = true;
        _wakeWordBackgroundRefreshPending = false;
        debugPrint('[AppProvider] App 进入前台');
        if (!_isForegroundWakeFlowRunning && !_isBackgroundWakeFlowRunning) {
          unawaited(_prepareVoiceFeaturesInBackground());
        }
        break;
      case AppLifecycleState.paused:
        _isAppInForeground = false;
        _wakeWordBackgroundRefreshPending = true;
        debugPrint('[AppProvider] App 进入后台');
        if (!_isForegroundWakeFlowRunning && !_isBackgroundWakeFlowRunning) {
          unawaited(_prepareVoiceFeaturesInBackground());
        }
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _isAppInForeground = false;
        _wakeWordBackgroundRefreshPending = true;
        break;
    }
  }

  /// 鍙戦€佹秷鎭?

  /// 鍙戦€佹秷鎭紙鍔犲叆闃熷垪澶勭悊锛?

  Future<void> sendMessage(String text) async {
    await _enqueueMessage(
      _QueuedMessage(text: text),
    );
  }

  Future<void> sendHomeTextMessage(String text) async {
    await _enqueueMessage(
      _QueuedMessage(
        text: text,
        showHomeFeedback: true,
        allowVoiceResponse: false,
      ),
    );
  }

  Future<void> _enqueueMessage(_QueuedMessage message) async {
    if (message.text.isEmpty) return;

    // 娣诲姞鍒伴槦鍒?

    _messageQueue.add(message);

    debugPrint('[AppProvider] 消息加入队列，当前队列: ${_messageQueue.length}');

    // 濡傛灉娌℃湁鍦ㄥ鐞嗭紝寮€濮嬪鐞?

    if (!_isProcessing) {
      _processQueue();
    }

    notifyListeners();
  }

  /// 澶勭悊娑堟伅闃熷垪

  Future<void> _processQueue() async {
    if (_messageQueue.isEmpty) {
      _isProcessing = false;

      _currentProcessingText = '';

      notifyListeners();

      return;
    }

    _isProcessing = true;

    final queuedMessage = _messageQueue.removeAt(0);
    final text = queuedMessage.text;

    _currentProcessingText = text;

    debugPrint('[AppProvider] 开始处理队列消息: $text，剩余: ${_messageQueue.length}');

    notifyListeners();

    // 娣诲姞鐢ㄦ埛娑堟伅鍒扮晫闈?

    _messages.add({
      'role': 'user',
      'content': text,
      'timestamp': DateTime.now(),
    });

    notifyListeners();

    try {
      debugPrint('[AppProvider] 调用 LLM 模型...');

      // 璋冪敤妯″瀷

      final response = await _llmService.generate(text);

      debugPrint('[AppProvider] LLM 响应: $response');

      debugPrint('[AppProvider] 解析命令...');

      // 瑙ｆ瀽鍛戒护

      final command = _parseCommand(response);

      debugPrint('[AppProvider] 解析结果: $command');

      debugPrint('[AppProvider] 执行命令...');

      // 鎵ц鍛戒护

      final result = await _executeCommand(
        command,
        allowVoiceResponse: queuedMessage.allowVoiceResponse,
      );

      debugPrint('[AppProvider] 执行结果: $result');

      // 娣诲姞鍔╂墜娑堟伅

      _messages.add({
        'role': 'assistant',
        'content': result,
        'raw': response,
        'command': command,
        'timestamp': DateTime.now(),
      });

      if (queuedMessage.showHomeFeedback) {
        _pushHomeCommandFeedback(
          _buildHomeCommandFeedback(
          command: command,
          result: result,
          ),
        );
      }

      // _executeCommand 宸茬粡瀛樺埌鏁版嵁搴撲簡锛岃Е鍙戝埛鏂?

      refreshData();
      notifyListeners();
    } catch (e, stackTrace) {
      debugPrint('[AppProvider] 处理失败: $e');

      debugPrint('[AppProvider] 堆栈: $stackTrace');

      _messages.add({
        'role': 'assistant',
        'content': '处理失败: $e',
        'isError': true,
        'timestamp': DateTime.now(),
      });
      if (queuedMessage.showHomeFeedback) {
        _pushHomeCommandFeedback(
          HomeCommandFeedback(
            kind: HomeCommandFeedbackKind.error,
            title: '处理失败',
            primaryText: '这条指令暂时没有处理成功',
            secondaryText: '$e',
            createdAt: DateTime.now(),
          ),
        );
        notifyListeners();
      }
    }

    // 缁х画澶勭悊闃熷垪涓殑涓嬩竴鏉℃秷鎭?

    _processQueue();
  }

  /// 瑙ｆ瀽鍛戒护 - 鏀寔澶氱瑪浜ゆ槗

  Map<String, dynamic> _parseCommand(String output) {
    // 鏌ユ壘鎵€鏈?[FIN] 寮€澶寸殑璁板綍锛堟敮鎸佸绗斾氦鏄擄級

    // 鏀寔绗?涓瓧娈典负鏃堕棿鍏抽敭璇嶏細鏄ㄥぉ銆佸墠澶┿€佷笂涓湀銆?鍙枫€?鍙风瓑

    final finMatches = RegExp(
            r'\[FIN\]\s*(\d+(?:\.\d+)?)\s*\|\s*([^|]+)\s*\|\s*([^|]+)(?:\s*\|\s*([^\n]+))?',
            multiLine: true)
        .allMatches(output)
        .toList();

    if (finMatches.isNotEmpty) {
      // 澶氱瑪浜ゆ槗

      final transactions = finMatches.map((match) {
        return {
          'amount': double.tryParse(match.group(1)!) ?? 0,
          'category': match.group(2)!.trim(),
          'item': match.group(3)!.trim(),
          'timeKeyword': match.group(4)?.trim(),
        };
      }).toList();

      return {
        'type': 'FIN_MULTI',
        'transactions': transactions,
      };
    }

    // [TODO] 鍐呭 | 鏃堕棿

    final todoMatch =
        RegExp(r'\[TODO\]\s*([^|]+)(?:\s*\|\s*([^\n]+))?').firstMatch(output);

    if (todoMatch != null) {
      return {
        'type': 'TODO',
        'content': todoMatch.group(1)!.trim(),
        'time': todoMatch.group(2)?.trim(),
      };
    }

    // [NOTE]/[MEDIA]/[TRAVEL]

    final noteMatch =
        RegExp(r'\[(NOTE|MEDIA|TRAVEL)\]\s*([^\n]+)').firstMatch(output);

    if (noteMatch != null) {
      return {
        'type': noteMatch.group(1),
        'content': noteMatch.group(2)!.trim(),
      };
    }

    // [QRY] 缁村害 | 鏃堕棿 | 绛涢€?

    final qryMatch = RegExp(r'\[QRY\]\s*([^|]+)\s*\|\s*([^|]+)\s*\|\s*([^\n]+)')
        .firstMatch(output);

    if (qryMatch != null) {
      return {
        'type': 'QRY',
        'dimension': qryMatch.group(1)!.trim(),
        'time': qryMatch.group(2)!.trim(),
        'filter': qryMatch.group(3)!.trim(),
      };
    }

    // [LOOKUP] 绫诲瀷 | 鍏抽敭璇?| 鐩爣

    final lookupMatch =
        RegExp(r'\[LOOKUP\]\s*([^|]+)\s*\|\s*([^|]+)\s*\|\s*([^\n]+)')
            .firstMatch(output);

    if (lookupMatch != null) {
      return {
        'type': 'LOOKUP',
        'lookupType': lookupMatch.group(1)!.trim(),
        'keyword': lookupMatch.group(2)!.trim(),
        'target': lookupMatch.group(3)!.trim(),
      };
    }

    // [MOD] 鐩爣 | 鍙樻洿

    final modMatch =
        RegExp(r'\[MOD\]\s*([^|]+)\s*\|\s*([^\n]+)').firstMatch(output);

    if (modMatch != null) {
      return {
        'type': 'MOD',
        'target': modMatch.group(1)!.trim(),
        'change': modMatch.group(2)!.trim(),
      };
    }

    return {'type': 'UNKNOWN', 'raw': output};
  }

  Future<ResolvedRecordType> _resolveRecordTypeByUserKeyword({
    required String modelRootTypeId,
    required String content,
  }) async {
    if (content.isEmpty) {
      return ResolvedRecordType(
        typeId: modelRootTypeId,
        rootTypeId: modelRootTypeId,
      );
    }

    final allTypes = await _databaseService.getAllTypes();

    final childTypeToRootTypeId = <String, String>{};

    for (final row in allTypes) {
      final typeId = row['id'] as String?;

      final parentId = row['parent_id'] as String?;

      if (typeId == null || parentId == null) continue;

      if (parentId == '0' || parentId == '1' || parentId == '2') {
        childTypeToRootTypeId[typeId] = parentId;
      }
    }

    if (childTypeToRootTypeId.isEmpty) {
      return ResolvedRecordType(
        typeId: modelRootTypeId,
        rootTypeId: modelRootTypeId,
      );
    }

    final allKeywords = await _databaseService.getAllKeywords();

    final keywordToTypeId = <String, String>{};

    for (final row in allKeywords) {
      final typeId = row['type_id'] as String?;

      final keyword = row['keyword'] as String?;

      if (typeId == null || keyword == null) continue;

      if (!childTypeToRootTypeId.containsKey(typeId)) continue;

      keywordToTypeId[keyword] = typeId;
    }

    return resolveRecordTypeByUserKeywords(
      modelRootTypeId: modelRootTypeId,
      content: content,
      keywordToTypeId: keywordToTypeId,
      childTypeToRootTypeId: childTypeToRootTypeId,
    );
  }

  /// 鎵ц鍛戒护

  HomeCommandFeedback _buildHomeCommandFeedback({
    required Map<String, dynamic> command,
    required String result,
  }) {
    switch (command['type']) {
      case 'FIN':
      case 'FIN_MULTI':
        return HomeCommandFeedback(
          kind: result.contains('收入')
              ? HomeCommandFeedbackKind.income
              : HomeCommandFeedbackKind.expense,
          title: '记账完成',
          primaryText: result.replaceFirst('：', '，'),
          secondaryText: command['type'] == 'FIN_MULTI' ? '本次账本已同步更新' : null,
          createdAt: DateTime.now(),
        );
      case 'TODO':
        return HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.todo,
          title: '待办已添加',
          primaryText: result.replaceFirst('已添加待办：', ''),
          secondaryText: '已写入待办列表',
          createdAt: DateTime.now(),
        );
      case 'NOTE':
        return HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.note,
          title: '笔记已保存',
          primaryText: result.replaceFirst('已记录笔记：', ''),
          secondaryText: '已写入笔记内容',
          createdAt: DateTime.now(),
        );
      case 'MEDIA':
        return HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.note,
          title: '媒体记录已保存',
          primaryText: result.replaceFirst('已记录媒体：', ''),
          secondaryText: '已写入媒体分类',
          createdAt: DateTime.now(),
        );
      case 'QRY':
        return HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.query,
          title: '查询结果',
          primaryText: result.replaceFirst('查询结果：', ''),
          secondaryText: '这是本次文字指令的查询反馈',
          createdAt: DateTime.now(),
        );
      case 'LOOKUP':
        return HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.lookup,
          title: '追溯结果',
          primaryText: result.replaceFirst('追溯结果：', ''),
          secondaryText: '这是本次文字指令的追溯反馈',
          createdAt: DateTime.now(),
        );
      case 'MOD':
        return HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.success,
          title: '修改完成',
          primaryText: result,
          secondaryText: '已更新对应记录',
          createdAt: DateTime.now(),
        );
      default:
        return HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.success,
          title: '处理完成',
          primaryText: result,
          createdAt: DateTime.now(),
        );
    }
  }

  void _pushHomeCommandFeedback(HomeCommandFeedback feedback) {
    if (_homeCommandFeedbacks.length >= 2) {
      _homeCommandFeedbacks.removeAt(0);
    }
    _homeCommandFeedbacks.add(feedback);
  }

  void dismissHomeCommandFeedback([DateTime? createdAt]) {
    if (_homeCommandFeedbacks.isEmpty) {
      return;
    }

    if (createdAt == null) {
      _homeCommandFeedbacks.removeLast();
    } else {
      _homeCommandFeedbacks.removeWhere((item) => item.createdAt == createdAt);
    }
    notifyListeners();
  }

  Future<String> _executeCommand(
    Map<String, dynamic> cmd, {
    bool allowVoiceResponse = true,
  }) async {
    debugPrint('[AppProvider] _executeCommand: ${cmd['type']}');

    switch (cmd['type']) {
      case 'FIN':

        // 浼樺厛妫€鏌ョ墿鍝佸叧閿瘝鏄犲皠

        String itemKeyword = cmd['item'] as String;

        String? categoryId =
            await _databaseService.findCategoryByKeyword(itemKeyword);

        String categoryName;

        if (categoryId != null) {
          // 鍏抽敭璇嶅懡涓紝浣跨敤鐢ㄦ埛璁剧疆鐨勫垎绫?

          debugPrint('[AppProvider] 关键词 "$itemKeyword" 命中，使用用户设置的分类');

          // 鑾峰彇鍒嗙被鍚嶇О

          final categories = await _databaseService.getAllCategories();

          categoryName = categories.firstWhere(
            (c) => c['id'] == categoryId,
            orElse: () => {'name': '未知'},
          )['name'] as String;
        } else {
          // 鍏抽敭璇嶆湭鍛戒腑锛屼娇鐢ㄦā鍨嬭緭鍑虹殑鍒嗙被

          categoryName = cmd['category'] as String;

          categoryId = await _databaseService.findCategoryByName(categoryName);

          // 濡傛灉鍒嗙被涓嶅瓨鍦紝鑷姩鍒涘缓鏂板垎绫?

          if (categoryId == null) {
            debugPrint('[AppProvider] 分类 "$categoryName" 不存在，准备自动创建');

            categoryId =
                await _databaseService.createCategory(categoryName, 'expense');
          }

          // 瀛︿範鏂板叧閿瘝锛氱墿鍝?鈫?鍒嗙被

          await _databaseService.addKeyword(
            typeId: categoryId,
            keyword: itemKeyword,
          );

          debugPrint('[AppProvider] 学习新关键词：$itemKeyword -> $categoryName');
        }

        // 瑙ｆ瀽鏃堕棿鍏抽敭璇?

        final timeKeyword = cmd['timeKeyword'] as String?;

        final createdAt = parseTimeKeyword(timeKeyword);

        // 鏋勫缓澶囨敞锛堝彧鍖呭惈 item锛屼笉鍖呭惈鏃堕棿锛?

        String note = cmd['item'] as String;

        // 鏀嚭瀛樹负璐熸暟锛屾敹鍏ュ瓨涓烘鏁帮紙杩欓噷榛樿鏄敮鍑猴級

        double amount = cmd['amount'] as double;

        await _databaseService.addTransaction(
          amount: -amount.abs(), // 鏀嚭瀛樹负璐熸暟

          categoryId: categoryId,

          note: note,

          createdAt: createdAt,
        );

        return '已记录支出：$categoryName - ${cmd['item']} ${amount.abs()}元';

      case 'FIN_MULTI':

        // 澶氱瑪浜ゆ槗

        final transactions = cmd['transactions'] as List;

        int count = 0;

        int errorCount = 0;

        for (var t in transactions) {
          final amount = t['amount'] as double;

          final item = t['item'] as String;

          final timeKeyword = t['timeKeyword'] as String?;

          // 瑙ｆ瀽鏃堕棿鍏抽敭璇?

          final createdAt = parseTimeKeyword(timeKeyword);

          // 浼樺厛妫€鏌ョ墿鍝佸叧閿瘝鏄犲皠

          String? categoryId =
              await _databaseService.findCategoryByKeyword(item);

          if (categoryId == null) {
            // 鍏抽敭璇嶆湭鍛戒腑锛屼娇鐢ㄦā鍨嬭緭鍑虹殑鍒嗙被

            final categoryName = t['category'] as String;

            categoryId =
                await _databaseService.findCategoryByName(categoryName);

            // 濡傛灉鍒嗙被涓嶅瓨鍦紝鑷姩鍒涘缓鏂板垎绫?

            if (categoryId == null) {
              categoryId = await _databaseService.createCategory(
                  categoryName, 'expense');
            }

            // 瀛︿範鏂板叧閿瘝锛氱墿鍝?鈫?鍒嗙被

            await _databaseService.addKeyword(
              typeId: categoryId,
              keyword: item,
            );
          }

          String note = item;

          await _databaseService.addTransaction(
            amount: -amount.abs(), // 鏀嚭瀛樹负璐熸暟

            categoryId: categoryId,

            note: note,

            createdAt: createdAt,
          );

          count++;
        }

        return '已记录$count笔支出';

      case 'TODO':

        // 浣跨敤 TodoTimeParser 瑙ｆ瀽鏃堕棿淇℃伅

        final rawContent = cmd['content'] as String? ?? '';

        final time = cmd['time'] as String?;

        // 鍚堝苟鍘熷鏂囨湰鐢ㄤ簬瑙ｆ瀽

        final textToParse =
            time != null && time.isNotEmpty ? '$rawContent $time' : rawContent;

        // 瑙ｆ瀽鏃堕棿鍜屽唴瀹?

        final parseResult = TodoTimeParser.parse(textToParse);

        final parsedContent = parseResult['content'] as String;

        final scheduledTime = parseResult['scheduledTime'] as int?;

        final todoResolvedType = await _resolveRecordTypeByUserKeyword(
          modelRootTypeId: '1',
          content: parsedContent,
        );

        await _databaseService.addRecord(
          typeId: todoResolvedType.typeId,
          rootTypeId: todoResolvedType.rootTypeId,
          content: parsedContent,
          scheduledTime: scheduledTime,
        );

        // 鏍煎紡鍖栬繑鍥炴秷鎭?

        final timeStr = scheduledTime != null
            ? DateTime.fromMillisecondsSinceEpoch(scheduledTime)
                .toString()
                .substring(0, 16)
            : '';

        final displayMsg =
            timeStr.isNotEmpty ? '$parsedContent ($timeStr)' : parsedContent;

        return '已添加待办：$displayMsg';

      case 'NOTE':
        final noteContent = cmd['content'] as String;

        final noteResolvedType = await _resolveRecordTypeByUserKeyword(
          modelRootTypeId: '2',
          content: noteContent,
        );

        await _databaseService.addRecord(
          typeId: noteResolvedType.typeId,
          rootTypeId: noteResolvedType.rootTypeId,
          content: noteContent,
        );

        return '已记录笔记：${cmd['content']}';

      case 'MEDIA':
        final mediaContent = cmd['content'] as String;

        final mediaResolvedType = await _resolveRecordTypeByUserKeyword(
          modelRootTypeId: '0',
          content: mediaContent,
        );

        await _databaseService.addRecord(
          typeId: mediaResolvedType.typeId,
          rootTypeId: mediaResolvedType.rootTypeId,
          content: mediaContent,
        );

        return '已记录媒体：${cmd['content']}';

      case 'QRY':
        final result = await debugQuery(cmd);

        if (allowVoiceResponse) {
          await initializeTtsForTesting();
          await speakQueryResultForTesting(result);
          debugPrint('[AppProvider] QRY TTS 播报完成');
        }

        return '查询结果：$result';

      case 'LOOKUP':
        final result = await debugLookup(cmd);

        if (allowVoiceResponse) {
          await initializeTtsForTesting();
          await speakLookupResultForTesting(result);
          debugPrint('[AppProvider] LOOKUP TTS 播报完成');
        }

        return '追溯结果：$result';

      case 'MOD':
        return await _executeModifyCommand(cmd);

      default:
        return '无法识别的指令：${cmd['raw']}';
    }
  }

  /// 鎵ц MOD 淇敼鍛戒护

  /// 鏀寔鏍煎紡锛?

  /// - [MOD] LAST | amt=707        -> 淇敼鏈€鍚庝竴鏉′氦鏄撹褰曠殑閲戦

  /// - [MOD] LAST | item=瑁ゅ瓙      -> 淇敼鏈€鍚庝竴鏉′氦鏄撹褰曠殑鐗╁搧

  /// - [MOD] LAST | item=鏃?>鏂?   -> 鏌ユ壘鍖呭惈"鏃?鐨勬渶鏂拌褰曪紝灏嗙墿鍝佹敼涓?鏂?

  Future<String> _executeModifyCommand(Map<String, dynamic> cmd) async {
    debugPrint('[AppProvider] 执行 MOD 命令: ${cmd['change']}');

    final target = cmd['target'] as String;

    final change = cmd['change'] as String;

    // 鐩墠鍙敮鎸?LAST锛堟渶鏂颁竴鏉★級

    if (target != 'LAST') {
      return '鏆備笉鏀寔鐨勭洰鏍囩被鍨嬶細$target';
    }

    // 瑙ｆ瀽鍙樻洿鍐呭

    // 鏍煎紡 1: amt=707

    // 鏍煎紡 2: item=瑁ゅ瓙

    // 鏍煎紡 3: item=鏃?>鏂?

    final changeMatch = RegExp(r'(amt|item)=(.+)$').firstMatch(change);

    if (changeMatch == null) {
      return '无法解析的变更格式：$change';
    }

    final field = changeMatch.group(1)!; // 'amt' 鎴?'item'

    final value = changeMatch.group(2)!; // 鍊奸儴鍒?

    Map<String, dynamic>? transaction;

    String? oldValue;

    String? newItemValue;

    // 澶勭悊 item=鏃?>鏂?鏍煎紡锛堝吋瀹规ā鍨嬬殑閿欒杈撳嚭锛歩tem=鏃?>鏀逛负锛氭柊锛?

    if (field == 'item' && value.contains('->')) {
      final parts = value.split('->');

      final oldKeyword = parts[0].trim();

      // 娓呯悊鍙兘鐨勯敊璇墠缂€锛堝"鏀逛负锛?锛?

      newItemValue = parts[1].trim();

      newItemValue = newItemValue.replaceFirst(RegExp(r'^鏀逛负[锛?]?\s*'), '');

      // 鏌ユ壘鍖呭惈鏃у叧閿瘝鐨勬渶鏂拌褰?

      transaction =
          await _databaseService.findLastTransactionByKeyword(oldKeyword);

      if (transaction == null) {
        return '没有找到包含 "$oldKeyword" 的交易记录';
      }

      oldValue = transaction['note'] as String?;
    } else {
      // 鑾峰彇鏈€鏂颁竴鏉′氦鏄撹褰?

      transaction = await _databaseService.getLastTransaction();

      if (transaction == null) {
        return '没有找到交易记录';
      }

      if (field == 'amt') {
        oldValue = transaction['amount'].toString();
      } else {
        oldValue = transaction['note'] as String? ?? '';

        newItemValue = value;
      }
    }

    // 鎵ц淇敼

    final transactionId = transaction['id'] as String;

    final categoryId = transaction['category_id'] as String;

    if (field == 'amt') {
      // 淇敼閲戦

      final newAmount = double.tryParse(value);

      if (newAmount == null) {
        return '无效金额：$value';
      }

      // 淇濇寔鍘熸湁鐨勬璐熷彿锛堟敮鍑轰负璐燂級

      final currentAmount = transaction['amount'] as double;

      final finalAmount =
          currentAmount < 0 ? -newAmount.abs() : newAmount.abs();

      await _databaseService.updateTransaction(
        id: transactionId,
        amount: finalAmount,
        categoryId: categoryId,
        note: transaction['note'] as String? ?? '',
      );

      // 閫氱煡鏁版嵁宸叉洿鏂?

      notifyDataChanged();

      return '已将金额从 $oldValue 修改为 $newAmount';
    } else {
      // 淇敼鐗╁搧锛坣ote 瀛楁锛?

      final finalItemValue = newItemValue ?? value;

      await _databaseService.updateTransaction(
        id: transactionId,
        amount: transaction['amount'] as double,
        categoryId: categoryId,
        note: finalItemValue,
      );

      // 閫氱煡鏁版嵁宸叉洿鏂?

      notifyDataChanged();

      if (value.contains('->')) {
        return '已将物品从 "$oldValue" 修改为 "$finalItemValue"';
      } else {
        return '已将物品修改为 "$finalItemValue"';
      }
    }
  }


  /// 娓呯┖娑堟伅

  void clearMessages() {
    _messages.clear();

    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _wakeWordSubscription?.cancel();
    _wakeWordSubscription = null;
    super.dispose();
  }
}
