import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'tts_service.dart';

class WakeAckService {
  WakeAckService({
    String? cacheFilePath,
    Future<void> Function(String filePath)? playAudioFile,
    Future<String> Function()? generateAudioFile,
    Future<void> Function()? fallbackSpeak,
  })  : _cacheFilePath = cacheFilePath,
        _playAudioFile = playAudioFile ?? TTSUtil.playAudioFile,
        _generateAudioFile =
            generateAudioFile ?? (() => TTSUtil.generateAudioFile('我在')),
        _fallbackSpeak =
            fallbackSpeak ??
                (() => TTSUtil.speak('我在', triggerCallbacks: false));

  static final WakeAckService instance = WakeAckService();

  final String? _cacheFilePath;
  final Future<void> Function(String filePath) _playAudioFile;
  final Future<String> Function() _generateAudioFile;
  final Future<void> Function() _fallbackSpeak;

  Future<void> ensurePrepared() async {
    final cacheFile = await _resolveCacheFile();
    if (await _isValidFile(cacheFile)) {
      return;
    }

    final generatedPath = await _generateAudioFile();
    final generatedFile = File(generatedPath);
    if (!await _isValidFile(generatedFile)) {
      throw StateError('欢迎音频生成失败，未得到有效文件');
    }

    await cacheFile.parent.create(recursive: true);
    if (generatedFile.path != cacheFile.path) {
      await generatedFile.copy(cacheFile.path);
    }
  }

  Future<void> playWakeAck() async {
    try {
      final cacheFile = await _resolveCacheFile();
      if (!await _isValidFile(cacheFile)) {
        await ensurePrepared();
      }
      await _playAudioFile(cacheFile.path);
      debugPrint('[WakeAckService] 已播放缓存欢迎音频');
    } catch (e, stackTrace) {
      debugPrint('[WakeAckService] 缓存欢迎音频播放失败，回退 TTS: $e');
      debugPrint('[WakeAckService] stack: $stackTrace');
      await _fallbackSpeak();
    }
  }

  Future<File> _resolveCacheFile() async {
    if (_cacheFilePath != null && _cacheFilePath!.trim().isNotEmpty) {
      return File(_cacheFilePath!);
    }

    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/wake_ack_wozai.wav');
  }

  Future<bool> _isValidFile(File file) async {
    return file.existsSync() && await file.length() > 0;
  }
}
