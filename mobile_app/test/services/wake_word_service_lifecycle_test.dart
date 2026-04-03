import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/wake_word_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('wake word service can emit events again after dispose', () async {
    final service = WakeWordService();

    await service.dispose();

    final eventFuture = service.onWakeWord.first.timeout(
      const Duration(seconds: 1),
    );

    service.simulateWakeWord();

    await expectLater(eventFuture, completion('小记'));
  });
}
