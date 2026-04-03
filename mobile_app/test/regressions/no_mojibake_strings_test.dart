import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('critical source files do not contain known mojibake fragments', () async {
    final root = Directory.current.path;
    final files = <String>[
      '$root/lib/screens/home/home_screen.dart',
      '$root/lib/providers/app_provider.dart',
      '$root/lib/services/wake_word_service.dart',
      '$root/lib/services/tts_service.dart',
    ];

    const forbiddenFragments = <String>[
      '妫ｆ牠銆',
      '鐠佸墽鐤',
      '閸旂姾娴囨稉',
      '濮濓絽婀崚婵嗩潗閸',
      '閸炪倝鍟',
      '閻愮懓鍤崶鐐垼',
      '鏉堟挸鍙嗛幐鍥︽姢',
      '鎴戝湪',
      '濂界殑',
      '鐧惧垎涔',
      "'0': '闆",
    ];

    for (final path in files) {
      final content = await File(path).readAsString();
      for (final fragment in forbiddenFragments) {
        expect(
          content.contains(fragment),
          isFalse,
          reason: '$path still contains mojibake fragment: $fragment',
        );
      }
    }
  });

  test('tts service uses dedicated worker isolate synthesis path', () async {
    final root = Directory.current.path;
    final path = '$root/lib/services/tts_service.dart';
    final content = await File(path).readAsString();

    expect(
      content.contains('Isolate.spawn('),
      isTrue,
      reason: 'TTS synthesis should run off the UI isolate to avoid ANR-level jank.',
    );
    expect(
      content.contains('Future<void> _ttsWorkerMain'),
      isTrue,
      reason: 'Worker isolate TTS entrypoint should exist for background synthesis.',
    );
    expect(
      content.contains("invokeMethod('playAudio'"),
      isTrue,
      reason:
          'Playback should use the proven file-based native playAudio path while synthesis stays off the UI isolate.',
    );
    expect(
      content.contains("invokeMethod('playPcm16'"),
      isFalse,
      reason:
          'Direct PCM playback is currently the regressed path and should not be used by TTSService.',
    );
  });

  test('tts service uses official kokoro zh assets with a single generation path', () async {
    final root = Directory.current.path;
    final path = '$root/lib/services/tts_service.dart';
    final content = await File(path).readAsString();

    expect(
      content.contains("number-zh.fst"),
      isTrue,
      reason:
          'Kokoro zh config should keep number-zh.fst available for Chinese number normalization.',
    );
    expect(
      content.contains("phone-zh.fst"),
      isFalse,
      reason:
          'The current official Kokoro setup should not hard-wire phone-zh.fst in the runtime config path.',
    );
    expect(
      content.contains("date-zh.fst"),
      isFalse,
      reason:
          'The current official Kokoro setup should not hard-wire date-zh.fst in the runtime config path.',
    );
    expect(
      content.contains(".generate("),
      isTrue,
      reason:
          'TTS service should use the simpler direct Kokoro generate() path for sid/speed generation.',
    );
    expect(
      content.contains('.generateWithConfig('),
      isFalse,
      reason:
          'generateWithConfig() is the regressed path in the current Android Kokoro setup and should not be used.',
    );
    expect(
      content.contains('Future<void> warmUp('),
      isTrue,
      reason:
          'TTS service should expose a bounded warmUp API instead of tying all preparation to initialize().',
    );
    expect(
      content.contains('Future<void> prewarmSynthesis('),
      isFalse,
      reason:
          'The old prewarmSynthesis API should be retired in favor of a simpler warmUp lifecycle.',
    );
    expect(
      content.contains('_synthesizeSegmentWithFreshIsolate'),
      isFalse,
      reason:
          'Fresh-isolate retry cascades caused the loading dialog to stall and should be removed.',
    );
    expect(
      content.contains('worker returned silent, retrying with fresh isolate'),
      isFalse,
      reason:
          'Silent-result recovery loops are part of the regressed architecture and should be removed.',
    );
    expect(
      content.contains('fresh isolate still silent'),
      isFalse,
      reason:
          'TTS should fail fast with a controlled error instead of cascading across synthesis stacks.',
    );
    expect(
      content.contains('speaker probe'),
      isFalse,
      reason:
          'Speaker probing during normal initialization is no longer allowed because it blocks wake-word enable.',
    );
    expect(
      content.contains('dictDir:'),
      isTrue,
      reason:
          'Kokoro config should pass dictDir so the bundled jieba dictionary assets participate in Chinese front-end processing.',
    );
    expect(
      content.contains("lexicon-us-en.txt"),
      isTrue,
      reason:
          'Official Kokoro multi-lang setup should bundle the English lexicon alongside Chinese.',
    );
    expect(
      content.contains("lexicon-zh.txt"),
      isTrue,
      reason:
          'Official Kokoro multi-lang setup should bundle the Chinese lexicon.',
    );
    expect(
      content.contains("lang: 'zh'"),
      isTrue,
      reason:
          'Chinese wake-word assistant responses should force zh mode for Kokoro text front-end.',
    );
  });

  test('pubspec bundles all required kokoro zh rule assets', () async {
    final root = Directory.current.path;
    final path = '$root/pubspec.yaml';
    final content = await File(path).readAsString();

    expect(
      content.contains('assets/models/kokoro/phone-zh.fst'),
      isTrue,
      reason: 'phone-zh.fst must be bundled for Kokoro zh normalization.',
    );
    expect(
      content.contains('assets/models/kokoro/date-zh.fst'),
      isTrue,
      reason: 'date-zh.fst must be bundled or TTS initialization will fail.',
    );
    expect(
      content.contains('assets/models/kokoro/number-zh.fst'),
      isTrue,
      reason: 'number-zh.fst must be bundled or TTS initialization will fail.',
    );
  });
}
