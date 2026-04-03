import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/services/wake_word_settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Wake word defaults and migration', () {
    late WakeWordSettingsService service;

    setUp(() {
      service = WakeWordSettingsService();
    });

    test('default editable wake word is 小记', () {
      expect(
        WakeWordSettingsService.defaultEditableWakeWords,
        const <String>['小记'],
      );
    });

    test('sensitivity labels are readable chinese', () {
      expect(service.resolveWakeWordSensitivityLabel(0.25), '灵敏');
      expect(service.resolveWakeWordSensitivityLabel(0.42), '均衡');
      expect(service.resolveWakeWordSensitivityLabel(0.58), '严格');
    });

    test('migrates corrupted saved wake words to default', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'custom_wake_words': <String>['灏忚', '璁颁竴涓?'],
      });

      final words = await service.getCustomWakeWords();
      expect(words, const <String>['小记']);
    });
  });
}
