// 测试 SenseVoice 模型加载
// 运行: dart run test_sensevoice.dart

import 'dart:io';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

void main() async {
  print('='*60);
  print('SenseVoice 模型加载测试');
  print('='*60);

  // 模型路径
  final modelPath = r'd:\temp\pojie\mobile_app\.worktrees\feature-voice-wakeup\assets\models\sensevoice\model.onnx';
  final tokensPath = r'd:\temp\pojie\mobile_app\.worktrees\feature-voice-wakeup\assets\models\sensevoice\tokens.txt';

  // 检查文件是否存在
  print('\n1. 检查模型文件...');
  final modelFile = File(modelPath);
  final tokensFile = File(tokensPath);

  if (!await modelFile.exists()) {
    print('❌ 模型文件不存在: $modelPath');
    return;
  }
  print('✅ 模型文件存在: ${await modelFile.length()} bytes');

  if (!await tokensFile.exists()) {
    print('❌ tokens 文件不存在: $tokensPath');
    return;
  }
  print('✅ tokens 文件存在: ${await tokensFile.length()} bytes');

  // 初始化 sherpa-onnx
  print('\n2. 初始化 sherpa-onnx...');
  try {
    sherpa.initBindings();
    print('✅ sherpa-onnx 绑定初始化成功');
  } catch (e) {
    print('❌ 初始化失败: $e');
    return;
  }

  // 创建配置
  print('\n3. 创建 OfflineRecognizerConfig...');
  try {
    final config = sherpa.OfflineRecognizerConfig(
      model: sherpa.OfflineModelConfig(
        senseVoice: sherpa.OfflineSenseVoiceModelConfig(
          model: modelPath,
          language: '',
          useInverseTextNormalization: true,
        ),
        tokens: tokensPath,
        numThreads: 4,
        debug: true,  // 开启调试
        provider: 'cpu',
      ),
    );
    print('✅ 配置创建成功');
  } catch (e) {
    print('❌ 配置创建失败: $e');
    return;
  }

  // 创建识别器
  print('\n4. 创建 OfflineRecognizer...');
  try {
    final config = sherpa.OfflineRecognizerConfig(
      model: sherpa.OfflineModelConfig(
        senseVoice: sherpa.OfflineSenseVoiceModelConfig(
          model: modelPath,
          language: '',
          useInverseTextNormalization: true,
        ),
        tokens: tokensPath,
        numThreads: 4,
        debug: true,
        provider: 'cpu',
      ),
    );
    
    final recognizer = sherpa.OfflineRecognizer(config);
    print('✅ 识别器创建成功!');
    
    // 释放资源
    recognizer.free();
    print('✅ 资源释放成功');
  } catch (e, stackTrace) {
    print('❌ 识别器创建失败: $e');
    print('堆栈: $stackTrace');
    return;
  }

  print('\n' + '='*60);
  print('✅ 所有测试通过！模型可以正常加载。');
  print('='*60);
}
