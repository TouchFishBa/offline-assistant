import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/wake_ack_service.dart';

void main() {
  group('WakeAckService', () {
    test('已有缓存文件时直接播放缓存', () async {
      final tempDir = await Directory.systemTemp.createTemp('wake-ack-test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });
      final cacheFile = File('${tempDir.path}/wake_ack_wozai.wav')
        ..writeAsBytesSync(<int>[1, 2, 3]);
      final calls = <String>[];
      final service = WakeAckService(
        cacheFilePath: cacheFile.path,
        playAudioFile: (filePath) async {
          calls.add('play:$filePath');
        },
        generateAudioFile: () async {
          calls.add('generate');
          return cacheFile.path;
        },
      );

      await service.playWakeAck();

      expect(
        calls,
        <String>['play:${cacheFile.path}'],
      );
    });

    test('无缓存时先生成再播放缓存', () async {
      final tempDir = await Directory.systemTemp.createTemp('wake-ack-test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });
      final generatedFile = File('${tempDir.path}/generated.wav')
        ..writeAsBytesSync(<int>[4, 5, 6]);
      final cachePath = '${tempDir.path}/cache/wake_ack_wozai.wav';
      final calls = <String>[];
      final service = WakeAckService(
        cacheFilePath: cachePath,
        playAudioFile: (filePath) async {
          calls.add('play:$filePath');
        },
        generateAudioFile: () async {
          calls.add('generate');
          return generatedFile.path;
        },
      );

      await service.playWakeAck();

      expect(calls, <String>['generate', 'play:$cachePath']);
      expect(File(cachePath).existsSync(), isTrue);
      expect(File(cachePath).readAsBytesSync(), <int>[4, 5, 6]);
    });

    test('缓存链路失败时回退到 TTS', () async {
      final calls = <String>[];
      final service = WakeAckService(
        cacheFilePath: 'Z:/not-exists/wake_ack_wozai.wav',
        playAudioFile: (_) async {
          calls.add('play');
        },
        generateAudioFile: () async {
          calls.add('generate');
          throw Exception('play failed');
        },
        fallbackSpeak: () async {
          calls.add('fallback');
        },
      );

      await service.playWakeAck();

      expect(calls, <String>['generate', 'fallback']);
    });
  });
}
