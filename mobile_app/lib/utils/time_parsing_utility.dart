import 'time_parser.dart';

/// 统一时间解析工具类
/// 
/// 提供全面的时间表达式解析功能，支持：
/// - 相对时间：昨天、前天、大前天、上个月、上周等
/// - 具体日期时间：上个月 8 号上午 9 点、昨天下午 3 点半等
/// - 模糊时间：今天、明天、后天等
/// 
/// 所有时间解析都应该通过此类进行，确保一致性
class TimeParsingUtility {
  static final DynamicTimeParser _parser = DynamicTimeParser();

  /// 解析时间表达式，返回 DateTimeRange
  /// 
  /// 支持的格式：
  /// 1. 相对时间：
  ///    - 昨天、前天、大前天
  ///    - 今天、明天、后天、大后天
  ///    - 上周、本周、下周
  ///    - 上个月、本月、下个月
  ///    - 去年、今年、明年
  /// 
  /// 2. 具体日期 + 时间：
  ///    - 上个月 8 号上午 9 点
  ///    - 昨天下午 3 点半
  ///    - 前天晚上 8:30
  ///    - 3 月 15 号上午 10 点
  ///    - 2024 年 5 月 20 日下午 2 点
  /// 
  /// 3. 纯日期：
  ///    - 上个月 8 号
  ///    - 3 月 15 号
  ///    - 2024 年 1 月 1 日
  /// 
  /// 4. 纯时间（默认今天）：
  ///    - 上午 9 点
  ///    - 下午 3 点半
  ///    - 晚上 8:30
  /// 
  /// 返回：DateTimeRange 对象，包含 start 和 end 时间
  ///      如果无法解析，返回 null
  static DateTimeRange? parse(String timeExpression) {
    if (timeExpression.isEmpty || timeExpression == '_') {
      return null;
    }

    final now = DateTime.now();
    
    // 1. 先尝试解析带时间点的复合格式
    final dateTimeRange = _parseDateTimeWithTime(timeExpression, now);
    if (dateTimeRange != null) {
      return dateTimeRange;
    }

    // 2. 解析模糊时间
    final fuzzyRange = _parseFuzzyTime(timeExpression, now);
    if (fuzzyRange != null) {
      return fuzzyRange;
    }

    // 3. 使用原有的 DynamicTimeParser 解析其他格式
    return _parser.parse(timeExpression);
  }

  /// 解析带时间点的日期时间表达式
  static DateTimeRange? _parseDateTimeWithTime(String text, DateTime now) {
    // 清理空格
    final cleanText = text.trim();
    
    // 尝试各种日期 + 时间组合
    final patterns = [
      // 上个月 X 号 + 时间
      _PatternConfig(
        dateRegex: RegExp(r'上(?:个)?月(\d{1,2}|[一二三四五六七八九十]+)(?:号|日)'),
        timeRegex: RegExp(r'(上午|下午|晚上|早晨|早上|中午|傍晚|凌晨)?\s*(\d{1,2}|[一二三四五六七八九十]+)(?::(\d{1,2})|点(?:(\d{1,2})分?|半))?'),
        getDate: (match) {
          final dayStr = match!.group(1)!;
          final day = _parseChineseNumber(dayStr);
          var year = now.year;
          var month = now.month - 1;
          if (month == 0) {
            month = 12;
            year--;
          }
          return DateTime(year, month, day);
        },
      ),
      // 昨天/前天/大前天 + 时间
      _PatternConfig(
        dateRegex: RegExp(r'(昨天|昨日|前天|前日|大前天|大前日|明天|明日|后天|大后天)'),
        timeRegex: RegExp(r'(上午|下午|晚上|早晨|早上|中午|傍晚|凌晨)?\s*(\d{1,2}|[一二三四五六七八九十]+)(?::(\d{1,2})|点(?:(\d{1,2})分?|半))?'),
        getDate: (match) {
          final dateStr = match!.group(1)!;
          if (dateStr.contains('昨天') || dateStr.contains('昨日')) {
            return now.subtract(const Duration(days: 1));
          } else if (dateStr.contains('前天') || dateStr.contains('前日')) {
            return now.subtract(const Duration(days: 2));
          } else if (dateStr.contains('大前天') || dateStr.contains('大前日')) {
            return now.subtract(const Duration(days: 3));
          } else if (dateStr.contains('明天') || dateStr.contains('明日')) {
            return now.add(const Duration(days: 1));
          } else if (dateStr.contains('后天')) {
            return now.add(const Duration(days: 2));
          } else if (dateStr.contains('大后天')) {
            return now.add(const Duration(days: 3));
          }
          return now;
        },
      ),
      // X 月 X 号 + 时间
      _PatternConfig(
        dateRegex: RegExp(r'(\d{1,2}|[一二三四五六七八九十]+)月(\d{1,2}|[一二三四五六七八九十]+)(?:号|日)'),
        timeRegex: RegExp(r'(上午|下午|晚上|早晨|早上|中午|傍晚|凌晨)?\s*(\d{1,2}|[一二三四五六七八九十]+)(?::(\d{1,2})|点(?:(\d{1,2})分?|半))?'),
        getDate: (match) {
          final monthStr = match!.group(1)!;
          final dayStr = match.group(2)!;
          final month = _parseChineseNumber(monthStr);
          final day = _parseChineseNumber(dayStr);
          var year = now.year;
          // 如果日期已过，可能是去年
          if (month < now.month || (month == now.month && day < now.day)) {
            year--;
          }
          return DateTime(year, month, day);
        },
      ),
      // 具体年月日 + 时间
      _PatternConfig(
        dateRegex: RegExp(r'(\d{4})年(\d{1,2}|[一二三四五六七八九十]+)月(\d{1,2}|[一二三四五六七八九十]+)(?:号|日)'),
        timeRegex: RegExp(r'(上午|下午|晚上|早晨|早上|中午|傍晚|凌晨)?\s*(\d{1,2}|[一二三四五六七八九十]+)(?::(\d{1,2})|点(?:(\d{1,2})分?|半))?'),
        getDate: (match) {
          final year = int.parse(match!.group(1)!);
          final monthStr = match.group(2)!;
          final dayStr = match.group(3)!;
          final month = _parseChineseNumber(monthStr);
          final day = _parseChineseNumber(dayStr);
          return DateTime(year, month, day);
        },
      ),
    ];

    for (final pattern in patterns) {
      final dateMatch = pattern.dateRegex.firstMatch(cleanText);
      if (dateMatch != null) {
        final date = pattern.getDate(dateMatch);
        final remainingText = cleanText.replaceAll(dateMatch.group(0)!, '').trim();
        
        // 尝试解析时间
        final timeMatch = pattern.timeRegex.firstMatch(remainingText);
        if (timeMatch != null) {
          final time = _parseTimeOfDay(timeMatch);
          if (time != null) {
            final dateTime = DateTime(
              date.year,
              date.month,
              date.day,
              time['hour']!,
              time['minute']!,
            );
            return DateTimeRange(start: dateTime, end: dateTime);
          }
        }
        
        // 只有日期，没有时间
        return _createDayRange(date);
      }
    }

    return null;
  }

  /// 解析中文数字
  static int _parseChineseNumber(String str) {
    final chineseNumbers = {
      '一': 1, '二': 2, '三': 3, '四': 4, '五': 5,
      '六': 6, '七': 7, '八': 8, '九': 9, '十': 10,
      '零': 0,
    };
    
    // 如果是阿拉伯数字
    if (RegExp(r'^\d+$').hasMatch(str)) {
      return int.parse(str);
    }
    
    // 处理中文数字
    final chars = str.split('');
    if (chars.length == 1) {
      return chineseNumbers[chars[0]] ?? 0;
    }
    
    // 处理"十一"、"十二"等
    if (chars.length == 2) {
      if (chars[0] == '十') {
        return 10 + (chineseNumbers[chars[1]] ?? 0);
      } else if (chars[1] == '十') {
        return (chineseNumbers[chars[0]] ?? 0) * 10;
      } else {
        return (chineseNumbers[chars[0]] ?? 0) * 10 + (chineseNumbers[chars[1]] ?? 0);
      }
    }
    
    return 0;
  }

  /// 解析模糊时间表达式
  static DateTimeRange? _parseFuzzyTime(String text, DateTime now) {
    final cleanText = text.trim();
    
    return switch (cleanText) {
      '今天' || '今日' || '今儿' => DateTimeRange(
        start: DateTime(now.year, now.month, now.day),
        end: DateTime(now.year, now.month, now.day, 23, 59, 59),
      ),
      '昨天' || '昨日' || '昨儿' => _createDayRange(
        now.subtract(const Duration(days: 1)),
      ),
      '前天' || '前日' => _createDayRange(
        now.subtract(const Duration(days: 2)),
      ),
      '大前天' || '大前日' => _createDayRange(
        now.subtract(const Duration(days: 3)),
      ),
      '明天' || '明日' || '明儿' => _createDayRange(
        now.add(const Duration(days: 1)),
      ),
      '后天' || '后日' => _createDayRange(
        now.add(const Duration(days: 2)),
      ),
      '大后天' || '大后日' => _createDayRange(
        now.add(const Duration(days: 3)),
      ),
      '本周' || '这周' => DateTimeRange(
        start: DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1)),
        end: now,
      ),
      '上周' => DateTimeRange(
        start: now.subtract(Duration(days: now.weekday + 6)),
        end: now.subtract(Duration(days: now.weekday)).add(const Duration(hours: 23, minutes: 59, seconds: 59)),
      ),
      '本月' || '这个月' => DateTimeRange(
        start: DateTime(now.year, now.month, 1),
        end: now,
      ),
      '上个月' => _getLastMonthRange(now),
      '下个月' => _getNextMonthRange(now),
      '今年' => DateTimeRange(
        start: DateTime(now.year, 1, 1),
        end: now,
      ),
      '去年' => _getYearRange(now.year - 1),
      '明年' => _getYearRange(now.year + 1),
      _ => null,
    };
  }

  /// 解析一天中的时间
  static Map<String, int>? _parseTimeOfDay(RegExpMatch match) {
    final period = match.group(1);
    final hourStr = match.group(2);
    var minute = 0;

    if (hourStr == null) return null;

    // 解析小时（支持中文数字）
    var hour = _parseChineseNumber(hourStr);

    if (match.groupCount >= 3 && match.group(3) != null) {
      minute = int.tryParse(match.group(3)!) ?? 0;
    } else if (match.groupCount >= 4 && match.group(4) != null) {
      if (match.group(4) == '半') {
        minute = 30;
      } else {
        minute = int.tryParse(match.group(4)!) ?? 0;
      }
    }

    // 处理上午/下午
    var adjustedHour = hour;
    if (period == '下午' || period == '晚上' || period == '傍晚') {
      if (hour < 12) adjustedHour += 12;
    } else if (period == '上午' || period == '早晨' || period == '早上') {
      // 保持原样
    } else if (period == '凌晨') {
      // 保持原样（0-5 点）
    } else if (period == '中午') {
      if (hour == 12) {
        adjustedHour = 12;
      }
    }

    return {'hour': adjustedHour, 'minute': minute};
  }

  /// 创建单日时间范围
  static DateTimeRange _createDayRange(DateTime date) {
    return DateTimeRange(
      start: DateTime(date.year, date.month, date.day, 0, 0, 0),
      end: DateTime(date.year, date.month, date.day, 23, 59, 59),
    );
  }

  /// 获取上个月范围
  static DateTimeRange _getLastMonthRange(DateTime now) {
    var year = now.year;
    var month = now.month - 1;
    if (month == 0) {
      month = 12;
      year--;
    }
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTimeRange(
      start: DateTime(year, month, 1),
      end: DateTime(year, month, lastDay, 23, 59, 59),
    );
  }

  /// 获取下个月范围
  static DateTimeRange _getNextMonthRange(DateTime now) {
    var year = now.year;
    var month = now.month + 1;
    if (month == 13) {
      month = 1;
      year++;
    }
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTimeRange(
      start: DateTime(year, month, 1),
      end: DateTime(year, month, lastDay, 23, 59, 59),
    );
  }

  /// 获取年份范围
  static DateTimeRange _getYearRange(int year) {
    return DateTimeRange(
      start: DateTime(year, 1, 1),
      end: DateTime(year, 12, 31, 23, 59, 59),
    );
  }

  /// 获取支持的时间格式列表
  static List<String> getSupportedFormats() {
    return [
      // 相对时间
      '昨天、前天、大前天',
      '今天、明天、后天、大后天',
      '上周、本周、下周',
      '上个月、本月、下个月',
      '去年、今年、明年',
      
      // 日期 + 时间组合
      '上个月 X 号上午 9 点',
      '昨天下午 3 点半',
      '前天晚上 8:30',
      '3 月 15 号上午 10 点',
      '2024 年 5 月 20 日下午 2 点',
      
      // 纯日期
      '上个月 8 号',
      '3 月 15 号',
      '2024 年 1 月 1 日',
      
      // 纯时间（默认今天）
      '上午 9 点',
      '下午 3 点半',
      '晚上 8:30',
    ];
  }
}

/// 模式配置
class _PatternConfig {
  final RegExp dateRegex;
  final RegExp timeRegex;
  final DateTime Function(RegExpMatch?) getDate;

  _PatternConfig({
    required this.dateRegex,
    required this.timeRegex,
    required this.getDate,
  });
}
