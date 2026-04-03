import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tts service no longer keeps speaker probing helpers', () async {
    final root = Directory.current.path;
    final path = '$root/lib/services/tts_service.dart';
    final content = await File(path).readAsString();

    expect(
      content.contains('buildTtsSpeakerProbeCandidates'),
      isFalse,
      reason:
          'The simplified TTS design should not keep exported speaker probe helpers.',
    );
    expect(
      content.contains('_ensureReadySpeaker'),
      isFalse,
      reason:
          'Speaker readiness probing should not be part of the new minimal TTS pipeline.',
    );
    expect(
      content.contains('_preferredZhSpeakerHints'),
      isFalse,
      reason:
          'Hard-coded probe hint lists are a sign of the old unstable architecture.',
    );
    expect(
      content.contains('_officialZhSpeakerAnchors'),
      isFalse,
      reason:
          'Official-style minimal Kokoro flow should use one chosen default voice, not a probe anchor matrix.',
    );
  });
}
