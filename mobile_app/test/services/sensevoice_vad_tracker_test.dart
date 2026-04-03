import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/sensevoice_service.dart';

void main() {
  group('SenseVoiceVadTracker', () {
    late SenseVoiceVadTracker tracker;

    setUp(() {
      tracker = SenseVoiceVadTracker(
        sampleRate: 16000,
        silenceThreshold: 0.0025,
        silenceDurationMs: 3000,
        maxWaitForFirstSpeechMs: 3000,
      );
    });

    test('stops when user does not speak within first 3000ms', () {
      final beforeTimeout = tracker.update(
        energy: 0.0,
        samplesLength: 1600,
        elapsedMs: 2900,
      );
      final atTimeout = tracker.update(
        energy: 0.0,
        samplesLength: 1600,
        elapsedMs: 3000,
      );

      expect(beforeTimeout, SenseVoiceVadDecision.none);
      expect(atTimeout, SenseVoiceVadDecision.stopNoSpeechTimeout);
      expect(tracker.speechDetected, isFalse);
    });

    test('does not stop after first speech until trailing silence reaches 3000ms',
        () {
      final firstSpeech = tracker.update(
        energy: 0.01,
        samplesLength: 1600,
        elapsedMs: 300,
      );
      final shortSilence = tracker.update(
        energy: 0.0,
        samplesLength: 32000,
        elapsedMs: 2000,
      );
      final longSilence = tracker.update(
        energy: 0.0,
        samplesLength: 16000,
        elapsedMs: 3500,
      );

      expect(firstSpeech, SenseVoiceVadDecision.firstSpeechDetected);
      expect(shortSilence, SenseVoiceVadDecision.none);
      expect(longSilence, SenseVoiceVadDecision.stopTrailingSilence);
      expect(tracker.speechDetected, isTrue);
    });

    test('speech resets trailing silence countdown', () {
      tracker.update(
        energy: 0.01,
        samplesLength: 1600,
        elapsedMs: 200,
      );

      tracker.update(
        energy: 0.0,
        samplesLength: 32000,
        elapsedMs: 1400,
      );

      final resetBySpeech = tracker.update(
        energy: 0.01,
        samplesLength: 1600,
        elapsedMs: 1600,
      );

      final afterReset = tracker.update(
        energy: 0.0,
        samplesLength: 16000,
        elapsedMs: 2000,
      );

      expect(resetBySpeech, SenseVoiceVadDecision.none);
      expect(afterReset, SenseVoiceVadDecision.none);
      expect(tracker.silenceSamples, 16000);
    });
  });
}
