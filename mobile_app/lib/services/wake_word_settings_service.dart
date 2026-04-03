import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_settings_keys.dart';

class WakeWordUsageStats {
  const WakeWordUsageStats({
    required this.statsDate,
    required this.todayWakeCount,
    required this.totalWakeCount,
    required this.todaySuspectedFalseWakeCount,
    required this.totalSuspectedFalseWakeCount,
  });

  final String statsDate;
  final int todayWakeCount;
  final int totalWakeCount;
  final int todaySuspectedFalseWakeCount;
  final int totalSuspectedFalseWakeCount;

  static const WakeWordUsageStats empty = WakeWordUsageStats(
    statsDate: '',
    todayWakeCount: 0,
    totalWakeCount: 0,
    todaySuspectedFalseWakeCount: 0,
    totalSuspectedFalseWakeCount: 0,
  );
}

class WakeWordSettingsService {
  static const bool defaultWakeWordEnabled = false;
  static const double defaultWakeWordThreshold = 0.25;
  static const List<String> defaultEditableWakeWords = <String>['小记'];

  Future<bool> isWakeWordEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppSettingsKeys.wakeWordEnabled) ??
        defaultWakeWordEnabled;
  }

  Future<void> setWakeWordEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppSettingsKeys.wakeWordEnabled, enabled);
  }

  Future<List<String>> getCustomWakeWords() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(AppSettingsKeys.customWakeWords)) {
      return List<String>.from(defaultEditableWakeWords);
    }

    final stored =
        prefs.getStringList(AppSettingsKeys.customWakeWords) ?? <String>[];
    if (stored.isEmpty) {
      return <String>[];
    }

    final normalized = <String>[];
    final seen = <String>{};
    for (final keyword in stored) {
      final trimmed = keyword.trim();
      if (!_isValidCustomWakeWord(trimmed)) {
        continue;
      }
      if (seen.add(trimmed)) {
        normalized.add(trimmed);
      }
    }

    if (normalized.isNotEmpty) {
      if (normalized.length != stored.length) {
        await prefs.setStringList(AppSettingsKeys.customWakeWords, normalized);
      }
      return normalized;
    }

    // Recover historical corrupted entries to a stable default wake word.
    final recovered = List<String>.from(defaultEditableWakeWords);
    await prefs.setStringList(AppSettingsKeys.customWakeWords, recovered);
    return recovered;
  }

  Future<void> setCustomWakeWords(List<String> keywords) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppSettingsKeys.customWakeWords, keywords);
  }

  Future<double> getWakeWordThreshold() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(AppSettingsKeys.wakeWordThreshold) ??
        defaultWakeWordThreshold;
  }

  Future<void> setWakeWordThreshold(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppSettingsKeys.wakeWordThreshold, value);
  }

  Future<WakeWordUsageStats> getUsageStats({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedDate = _normalizeStatsDate(now ?? DateTime.now());
    await _rollDailyStatsIfNeeded(prefs, normalizedDate);

    return WakeWordUsageStats(
      statsDate: prefs.getString(AppSettingsKeys.wakeWordStatsDate) ??
          normalizedDate,
      todayWakeCount: prefs.getInt(AppSettingsKeys.wakeWordTodayCount) ?? 0,
      totalWakeCount: prefs.getInt(AppSettingsKeys.wakeWordTotalCount) ?? 0,
      todaySuspectedFalseWakeCount:
          prefs.getInt(AppSettingsKeys.wakeWordTodayFalseCount) ?? 0,
      totalSuspectedFalseWakeCount:
          prefs.getInt(AppSettingsKeys.wakeWordTotalFalseCount) ?? 0,
    );
  }

  Future<WakeWordUsageStats> incrementWakeCount({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedDate = _normalizeStatsDate(now ?? DateTime.now());
    await _rollDailyStatsIfNeeded(prefs, normalizedDate);

    final nextToday =
        (prefs.getInt(AppSettingsKeys.wakeWordTodayCount) ?? 0) + 1;
    final nextTotal =
        (prefs.getInt(AppSettingsKeys.wakeWordTotalCount) ?? 0) + 1;

    await prefs.setInt(AppSettingsKeys.wakeWordTodayCount, nextToday);
    await prefs.setInt(AppSettingsKeys.wakeWordTotalCount, nextTotal);

    return getUsageStats(now: now);
  }

  Future<WakeWordUsageStats> incrementSuspectedFalseWakeCount({
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final normalizedDate = _normalizeStatsDate(now ?? DateTime.now());
    await _rollDailyStatsIfNeeded(prefs, normalizedDate);

    final nextToday =
        (prefs.getInt(AppSettingsKeys.wakeWordTodayFalseCount) ?? 0) + 1;
    final nextTotal =
        (prefs.getInt(AppSettingsKeys.wakeWordTotalFalseCount) ?? 0) + 1;

    await prefs.setInt(AppSettingsKeys.wakeWordTodayFalseCount, nextToday);
    await prefs.setInt(AppSettingsKeys.wakeWordTotalFalseCount, nextTotal);

    return getUsageStats(now: now);
  }

  String resolveWakeWordSensitivityLabel(double threshold) {
    if (threshold < 0.30) {
      return '灵敏';
    }
    if (threshold < 0.50) {
      return '均衡';
    }
    return '严格';
  }

  Future<void> _rollDailyStatsIfNeeded(
    SharedPreferences prefs,
    String normalizedDate,
  ) async {
    final storedDate = prefs.getString(AppSettingsKeys.wakeWordStatsDate);
    if (storedDate == normalizedDate) {
      return;
    }

    await prefs.setString(AppSettingsKeys.wakeWordStatsDate, normalizedDate);
    await prefs.setInt(AppSettingsKeys.wakeWordTodayCount, 0);
    await prefs.setInt(AppSettingsKeys.wakeWordTodayFalseCount, 0);
  }

  String _normalizeStatsDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  bool _isValidCustomWakeWord(String value) {
    if (value.length < 2 || value.length > 8) {
      return false;
    }
    return RegExp(r'^[\u4e00-\u9fff]+$').hasMatch(value);
  }
}
