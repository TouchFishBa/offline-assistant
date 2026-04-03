import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/services/wake_word_settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WakeWordSettingsService', () {
    late WakeWordSettingsService service;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      service = WakeWordSettingsService();
    });

    test('returns disabled and default wake words by default', () async {
      expect(await service.isWakeWordEnabled(), isFalse);
      expect(
        await service.getCustomWakeWords(),
        WakeWordSettingsService.defaultEditableWakeWords,
      );
    });

    test('persists wake word enabled flag', () async {
      await service.setWakeWordEnabled(true);

      expect(await service.isWakeWordEnabled(), isTrue);
    });

    test('persists custom wake words', () async {
      const keywords = <String>['小记', '记一下'];

      await service.setCustomWakeWords(keywords);

      expect(await service.getCustomWakeWords(), keywords);
    });

    test('returns default threshold and persists updated threshold', () async {
      expect(
        await service.getWakeWordThreshold(),
        WakeWordSettingsService.defaultWakeWordThreshold,
      );

      await service.setWakeWordThreshold(0.42);

      expect(await service.getWakeWordThreshold(), 0.42);
      expect(service.resolveWakeWordSensitivityLabel(0.25), '灵敏');
      expect(service.resolveWakeWordSensitivityLabel(0.42), '均衡');
      expect(service.resolveWakeWordSensitivityLabel(0.58), '严格');
    });

    test('tracks wake counts for today and total', () async {
      final now = DateTime(2026, 3, 30, 9, 0);

      await service.incrementWakeCount(now: now);
      await service.incrementWakeCount(now: now);

      final stats = await service.getUsageStats(now: now);
      expect(stats.todayWakeCount, 2);
      expect(stats.totalWakeCount, 2);
      expect(stats.todaySuspectedFalseWakeCount, 0);
      expect(stats.totalSuspectedFalseWakeCount, 0);
    });

    test('tracks suspected false wakes for today and total', () async {
      final now = DateTime(2026, 3, 30, 10, 0);

      await service.incrementSuspectedFalseWakeCount(now: now);

      final stats = await service.getUsageStats(now: now);
      expect(stats.todayWakeCount, 0);
      expect(stats.totalWakeCount, 0);
      expect(stats.todaySuspectedFalseWakeCount, 1);
      expect(stats.totalSuspectedFalseWakeCount, 1);
    });

    test('resets daily stats on date rollover and preserves totals', () async {
      final dayOne = DateTime(2026, 3, 30, 22, 30);
      final dayTwo = DateTime(2026, 3, 31, 8, 15);

      await service.incrementWakeCount(now: dayOne);
      await service.incrementWakeCount(now: dayOne);
      await service.incrementSuspectedFalseWakeCount(now: dayOne);

      final rolledStats = await service.getUsageStats(now: dayTwo);
      expect(rolledStats.todayWakeCount, 0);
      expect(rolledStats.todaySuspectedFalseWakeCount, 0);
      expect(rolledStats.totalWakeCount, 2);
      expect(rolledStats.totalSuspectedFalseWakeCount, 1);
      expect(rolledStats.statsDate, '2026-03-31');
    });
  });
}
