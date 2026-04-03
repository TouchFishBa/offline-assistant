import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/providers/app_provider.dart';

void main() {
  group('background overlay idle gate', () {
    test('does not report idle while tts is still speaking', () {
      final provider = AppProvider();

      provider.debugSetOverlayIdleInputs(
        isProcessing: false,
        isListening: false,
        queuedMessages: 0,
        isTtsSpeaking: true,
      );

      expect(provider.debugIsOverlayUiIdle(), isFalse);
    });

    test('reports idle only when processing, listening, queue and tts are all idle', () {
      final provider = AppProvider();

      provider.debugSetOverlayIdleInputs(
        isProcessing: false,
        isListening: false,
        queuedMessages: 0,
        isTtsSpeaking: false,
      );

      expect(provider.debugIsOverlayUiIdle(), isTrue);
    });

    test('waits until tts stops speaking before becoming idle', () async {
      final provider = AppProvider();
      provider.debugSetOverlayIdleInputs(
        isProcessing: false,
        isListening: false,
        queuedMessages: 0,
        isTtsSpeaking: true,
      );

      Future<void>.delayed(const Duration(milliseconds: 250), () {
        provider.debugSetOverlayIdleInputs(
          isProcessing: false,
          isListening: false,
          queuedMessages: 0,
          isTtsSpeaking: false,
        );
      });

      final stopwatch = Stopwatch()..start();
      await provider.debugWaitForUiIdle(
        timeout: const Duration(seconds: 2),
        pollInterval: const Duration(milliseconds: 50),
      );
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(200));
    });
  });
}
