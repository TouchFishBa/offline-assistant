import 'dart:async';
import 'package:flutter/services.dart' show MethodChannel;

/// LLM 服务 - 使用 MethodChannel 调用原生代码
class LlmService {
  static final LlmService _instance = LlmService._internal();
  factory LlmService() => _instance;
  LlmService._internal();

  static const MethodChannel _channel = MethodChannel('com.example.voice_assistant/llm');
  
  bool _isInitialized = false;
  String? _modelPath;

  // 获取当前日期并生成系统提示词
  String get _systemPrompt {
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    
    return '''你是离线智能助理。根据用户输入输出结构化指令。

格式定义：
- 记账：[FIN] 金额 | 类别 | 物品 | 时间
- 待办：[TODO] 内容 | 时间
- 笔记：[NOTE]/[MEDIA]/[TRAVEL]... 内容 (均视为笔记变体)
- 查询：[QRY] 维度 | 时间 | 筛选
- 追溯：[LOOKUP] 类型 | 关键词 | 目标 (用于查询历史记录)
- 修改：[MOD] 目标 | 变更

原则：
- 严格遵守以上 Tag 定义
- 只要包含金额，必须优先使用 [FIN]
- 多条记录请换行''';
  }

  /// 初始化服务
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;
  }

  /// 加载内置模型
  Future<void> loadBuiltinModel() async {
    await initialize();
    final modelPath = await _channel.invokeMethod<String>('prepareBuiltinModel', {
      'assetPath': 'assets/models/v3_q8.gguf',
      'fileName': 'v3_q8.gguf',
    });

    if (modelPath == null || modelPath.isEmpty) {
      throw Exception('内置模型准备失败');
    }
    
    // 使用 MethodChannel 加载模型并设置系统提示词
    final success = await _channel.invokeMethod<bool>('loadModel', {
      'modelPath': modelPath,
      'systemPrompt': _systemPrompt,
    });
    
    if (success != true) {
      throw Exception('模型加载失败');
    }
    
    _modelPath = modelPath;
    print('模型路径已设置: $modelPath');
  }

  /// 从存储加载模型
  Future<void> loadModelFromStorage(String filePath) async {
    await initialize();
    
    // 使用 MethodChannel 加载模型并设置系统提示词
    final success = await _channel.invokeMethod<bool>('loadModel', {
      'modelPath': filePath,
      'systemPrompt': _systemPrompt,
    });
    
    if (success != true) {
      throw Exception('模型加载失败');
    }
    
    _modelPath = filePath;
    print('模型路径已设置: $filePath');
  }

  /// 生成回复 - 使用 MethodChannel 调用原生代码
  Future<String> generate(String userInput) async {
    if (_modelPath == null) throw Exception('模型未加载');

    // 使用 MethodChannel 生成回复（不再传递系统提示词）
    final result = await _channel.invokeMethod<String>('generate', {
      'userInput': userInput,
    });

    return result ?? '';
  }

  /// 释放资源
  Future<void> dispose() async {
    await _channel.invokeMethod('destroy');
    _isInitialized = false;
    _modelPath = null;
  }

  bool get isInitialized => _isInitialized;
  String? get modelPath => _modelPath;
}
