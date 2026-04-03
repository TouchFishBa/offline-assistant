# TTS 崩溃修复方案

## 问题描述

**错误信息**: 
```
E/libc++abi(30129): terminating due to uncaught exception of type std::runtime_error: Failed to set eSpeak-ng voice
F/libc    (30129): Fatal signal 6 (SIGABRT)
```

**触发时机**: LLM 解析完成后调用 TTS 语音合成时立即崩溃

**崩溃位置**: `tts_service.dart` 的 `_copyEspeakNgData()` 方法

---

## 根本原因

### 1. **错误处理不当**
在 `tts_service.dart` 第 182-184 行：

```dart
} catch (e) {
  debugPrint('[TTSService]   ❌ 复制 espeak-ng-data 失败：$e');
  // 返回空字符串，让 Kokoro 使用默认配置
  return '';  // ❌ 这是问题的根源！
}
```

当 eSpeak-ng 数据文件复制失败时，方法返回空字符串 `''`,但 Kokoro 模型期望一个有效的目录路径。传入空路径导致 native 层抛出 `std::runtime_error: Failed to set eSpeak-ng voice` 异常，直接崩溃。

### 2. **缺少文件完整性验证**
原代码仅检查 `phontab` 文件是否存在，但没有：
- 验证其他关键文件
- 检查文件大小是否为 0
- 在验证失败时抛出异常

### 3. **TTS 初始化失败后仍可被调用**
即使 `_isInitialized = false`,如果代码逻辑不严谨，仍可能调用 `speak()` 方法。

---

## 修复方案

### 修复 1: `_copyEspeakNgData()` 方法

**修改位置**: `mobile_app/lib/services/tts_service.dart` 第 156-186 行

**修复内容**:

```dart
/// 复制 espeak-ng-data 目录到临时目录
/// 返回 espeak-ng-data 目录路径，如果失败则抛出异常
Future<String> _copyEspeakNgData() async {
  try {
    final tempDir = await getTemporaryDirectory();
    final targetDir = Directory('${tempDir.path}/kokoro_espeak-ng-data');

    // 创建目录（如果不存在）
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
      debugPrint('[TTSService]   创建目录：${targetDir.path}');
    } else {
      debugPrint('[TTSService]   目录已存在：${targetDir.path}');
    }

    // 复制关键文件（这些文件是 Kokoro 必需的）
    final essentialFiles = [
      'phondata',
      'phondata-manifest',
      'phonindex',
      'phontab',
      'intonations',
      'en_dict',
      'cmn_dict',
    ];

    int copiedCount = 0;
    int failedCount = 0;
    for (final file in essentialFiles) {
      final success = await _copyAssetFileToDir('assets/models/kokoro/espeak-ng-data/$file', targetDir.path);
      if (success) {
        copiedCount++;
      } else {
        failedCount++;
        debugPrint('[TTSService]   ⚠️ 关键文件复制失败：$file');
      }
    }

    debugPrint('[TTSService]   复制完成：$copiedCount/${essentialFiles.length} 个文件成功，$failedCount 个失败');

    // 验证所有关键文件是否存在且不为空
    bool allFilesExist = true;
    for (final file in essentialFiles) {
      final filePath = '${targetDir.path}/$file';
      final exists = await File(filePath).exists();
      if (!exists) {
        debugPrint('[TTSService]   ❌ 关键文件不存在：$file');
        allFilesExist = false;
      } else {
        // 验证文件大小不为 0
        final size = await File(filePath).length();
        if (size == 0) {
          debugPrint('[TTSService]   ❌ 关键文件大小为 0:$file');
          allFilesExist = false;
        }
      }
    }

    if (!allFilesExist) {
      throw Exception('eSpeak-ng 数据文件不完整或为空');
    }

    debugPrint('[TTSService]   ✅ eSpeak-ng 数据验证通过');
    return targetDir.path;
  } catch (e, stackTrace) {
    debugPrint('[TTSService]   ❌❌❌ 复制 eSpeak-ng-data 失败 ❌❌❌');
    debugPrint('[TTSService]   错误：$e');
    debugPrint('[TTSService]   堆栈：$stackTrace');
    // 抛出异常而不是返回空字符串，让调用方知道初始化失败
    rethrow;
  }
}
```

**关键改进**:
1. ✅ 失败时抛出异常而非返回空字符串
2. ✅ 验证所有 7 个关键文件
3. ✅ 检查文件大小不为 0
4. ✅ 详细的错误日志便于调试

---

### 修复 2: `initialize()` 方法增强错误处理

**修改位置**: `mobile_app/lib/services/tts_service.dart` 第 47-93 行

**修复内容**:

```dart
Future<void> initialize() async {
  if (_isInitialized) {
    debugPrint('[TTSService] TTS 已经初始化，跳过');
    return;
  }

  String? dataDir;  // 记录 dataDir 用于失败时清理
  
  try {
    debugPrint('[TTSService] =======================================');
    debugPrint('[TTSService] 开始初始化 TTS (Kokoro)...');
    debugPrint('[TTSService] =======================================');

    // 步骤 1: 复制模型文件到临时目录
    debugPrint('[TTSService] 步骤 1/3: 复制模型文件...');
    final modelPath = await _copyAssetToTemp('assets/models/kokoro/model.int8.onnx');
    final voicesPath = await _copyAssetToTemp('assets/models/kokoro/voices.bin');
    final tokensPath = await _copyAssetToTemp('assets/models/kokoro/tokens.txt');
    final lexiconPath = await _copyAssetToTemp('assets/models/kokoro/lexicon-zh.txt');
    dataDir = await _copyEspeakNgData();  // 可能抛出异常
    
    debugPrint('[TTSService] ✅ 模型文件复制完成');
    debugPrint('[TTSService]   - model: $modelPath');
    debugPrint('[TTSService]   - voices: $voicesPath');
    debugPrint('[TTSService]   - tokens: $tokensPath');
    debugPrint('[TTSService]   - lexicon: $lexiconPath');
    debugPrint('[TTSService]   - dataDir: $dataDir');

    // 步骤 2: 创建 TTS 配置
    debugPrint('[TTSService] 步骤 2/3: 创建 TTS 配置...');
    final config = sherpa_onnx.OfflineTtsConfig(
      model: sherpa_onnx.OfflineTtsModelConfig(
        kokoro: sherpa_onnx.OfflineTtsKokoroModelConfig(
          model: modelPath,
          voices: voicesPath,
          tokens: tokensPath,
          dataDir: dataDir,  // 此时 dataDir 一定有效
          lexicon: lexiconPath,
        ),
        numThreads: 4,
        debug: true,
        provider: 'cpu',
      ),
    );
    debugPrint('[TTSService] ✅ TTS 配置创建成功');

    // 步骤 3: 创建 TTS 实例
    debugPrint('[TTSService] 步骤 3/3: 创建 OfflineTts 实例...');
    _tts = sherpa_onnx.OfflineTts(config);
    _isInitialized = true;
    debugPrint('[TTSService] =======================================');
    debugPrint('[TTSService] ✅ TTS (Kokoro) 初始化成功！');
    debugPrint('[TTSService] =======================================');

    // 清理旧的音频文件
    await _cleanupOldAudioFiles();
    
  } catch (e, stackTrace) {
    debugPrint('[TTSService] =======================================');
    debugPrint('[TTSService] ❌❌❌ TTS 初始化失败 ❌❌❌');
    debugPrint('[TTSService] 错误：$e');
    debugPrint('[TTSService] 堆栈：$stackTrace');
    debugPrint('[TTSService] =======================================');
    _isInitialized = false;
    
    // 清理失败的目录（避免残留无效文件）
    if (dataDir != null && dataDir.isNotEmpty) {
      try {
        await Directory(dataDir).delete(recursive: true);
        debugPrint('[TTSService] 已清理失败的 eSpeak-ng 目录');
      } catch (_) {}
    }
    
    // 可以选择性地标记 TTS 不可用，而不是让 APP 崩溃
    // 例如：设置一个标志位，后续 speak() 调用时给出友好提示
  }
}
```

**关键改进**:
1. ✅ 使用 `String? dataDir` 记录路径
2. ✅ 失败时清理临时目录
3. ✅ 捕获所有异常防止崩溃传播
4. ✅ `_isInitialized = false` 确保后续 `speak()`不会执行

---

### 修复 3: `speak()` 方法增加防御性检查

**修改位置**: `mobile_app/lib/services/tts_service.dart` 第 245 行开始的 `speak()` 方法

**修复内容** (在现有检查基础上保持不变，已有良好的防御):

```dart
Future<void> speak(String text, {double speed = 1.0, int speakerId = 22, bool triggerCallbacks = true}) async {
  debugPrint('[TTSService] =======================================');
  debugPrint('[TTSService] speak() 被调用');
  debugPrint('[TTSService]   文本："$text"');
  
  // ✅ 已有良好的检查逻辑
  if (!_isInitialized) {
    debugPrint('[TTSService] ❌ TTS 未初始化 (_isInitialized = false)，无法合成');
    return;  // 直接返回，不抛异常
  }

  if (_tts == null) {
    debugPrint('[TTSService] ❌ TTS 实例为 null，无法合成');
    return;  // 直接返回，不抛异常
  }
  
  // ... 后续代码
}
```

**说明**: `speak()` 方法已经有良好的防御性检查，无需修改。

---

## 验证步骤

### 1. 应用修复

将上述修复内容应用到 `mobile_app/lib/services/tts_service.dart`:
- 修改 `_copyEspeakNgData()` 方法（第 156-186 行）
- 修改 `initialize()` 方法（第 47-93 行）

### 2. 重新构建 APP

```bash
cd mobile_app
flutter clean
flutter pub get
flutter build apk --debug
```

### 3. 测试场景

#### 场景 A: 正常初始化
1. 启动 APP
2. 观察日志确认 TTS 初始化成功
3. 执行查询操作触发 TTS 播报
4. **预期**: 正常播报，无崩溃

#### 场景 B: 模拟文件缺失
1. 临时重命名 `assets/models/kokoro/espeak-ng-data/phontab`
2. 启动 APP
3. 观察日志应显示详细的错误信息
4. **预期**: TTS 初始化失败但不崩溃，APP 可继续使用（仅无语音播报）

#### 场景 C: LLM 解析后触发 TTS
1. 输入文本："今天花了多少钱"
2. 等待 LLM 解析并执行查询
3. 观察是否触发 TTS 播报
4. **预期**: 正常播报统计数据，无崩溃

---

## 额外建议

### 建议 1: 添加 TTS 降级策略

在 `AppProvider` 中添加 fallback 机制：

```dart
Future<void> _executeCommand(Command cmd) async {
  if (cmd.type == 'QRY' || cmd.type == 'LOOKUP') {
    final result = await _databaseService.query(cmd);
    
    // 尝试 TTS 播报
    try {
      await TTSUtil.speakQueryResult(result);
    } catch (e) {
      // TTS 失败时仅显示文字，不影响功能
      debugPrint('[AppProvider] TTS 播报失败：$e');
    }
    
    _messages.add({
      'role': 'assistant',
      'content': result,
    });
  }
}
```

### 建议 2: 用户友好的错误提示

在设置页面添加 TTS 状态显示：

```dart
if (!TTSService().isInitialized) {
  ListTile(
    title: Text('⚠️ TTS 语音引擎未初始化'),
    subtitle: Text('语音播报功能不可用，但不影响其他功能'),
    trailing: Icon(Icons.warning, color: Colors.orange),
  );
}
```

### 建议 3: 添加 TTS 重新初始化按钮

允许用户在 TTS 失败时手动重试：

```dart
ElevatedButton(
  onPressed: () async {
    await TTSService().initialize();
    setState(() {}); // 刷新 UI
  },
  child: Text('重新初始化 TTS'),
)
```

---

## 总结

**问题根源**: `_copyEspeakNgData()` 返回空字符串导致 Kokoro 模型初始化崩溃

**修复核心**: 
1. 失败时抛出异常而非返回空字符串
2. 在 `initialize()` 中捕获异常并清理
3. 验证所有关键文件的完整性和大小

**影响范围**: 仅 TTS 语音播报功能，修复后可选降级为纯文本显示

**优先级**: **P0 - 紧急** (导致 APP 崩溃)

---

**修复完成时间**: 2026-03-25  
**修复者**: AI Assistant  
**测试状态**: 待测试
