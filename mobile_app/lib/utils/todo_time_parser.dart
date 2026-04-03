import 'time_parser.dart';

/// TODO 时间解析器
/// 用于解析 TODO 内容中的相对时间并转换为绝对时间
class TodoTimeParser {
  /// 解析 TODO 内容中的时间信息
  /// 
  /// 输入: "明天9点开会"
  /// 输出: {
  ///   'content': '开会',
  ///   'scheduledTime': DateTime(2026, 3, 2, 9, 0), // 绝对时间
  ///   'originalText': '明天9点开会'
  /// }
  static Map<String, dynamic> parse(String text, {DateTime? referenceTime}) {
    final now = referenceTime ?? DateTime.now();
    String remainingText = text;
    DateTime? scheduledTime;

    // 1. 解析日期关键词
    final dateResult = _parseDateKeyword(remainingText, now);
    if (dateResult.date != null) {
      scheduledTime = dateResult.date;
      remainingText = dateResult.remainingText;
    }

    // 2. 解析时间（几点）
    final timeResult = _parseTimeKeyword(remainingText);
    if (timeResult.hour != null) {
      // 合并日期和时间
      if (scheduledTime != null) {
        scheduledTime = DateTime(
          scheduledTime.year,
          scheduledTime.month,
          scheduledTime.day,
          timeResult.hour!,
          timeResult.minute ?? 0,
        );
      } else {
        // 没有日期，默认今天
        scheduledTime = DateTime(
          now.year,
          now.month,
          now.day,
          timeResult.hour!,
          timeResult.minute ?? 0,
        );
      }
      remainingText = timeResult.remainingText;
    }

    // 3. 清理文本，移除时间相关词汇
    final cleanContent = _cleanTimeKeywords(remainingText);

    return {
      'content': cleanContent.isEmpty ? text : cleanContent,
      'scheduledTime': scheduledTime?.millisecondsSinceEpoch,
      'originalText': text,
    };
  }

  /// 解析日期关键词
  static _DateParseResult _parseDateKeyword(String text, DateTime now) {
    final patterns = [
      // 明天
      _DatePattern(
        RegExp(r'明天|明日|明儿'),
        (now, match) => DateTime(now.year, now.month, now.day + 1),
      ),
      // 后天
      _DatePattern(
        RegExp(r'后天|后日'),
        (now, match) => DateTime(now.year, now.month, now.day + 2),
      ),
      // 今天
      _DatePattern(
        RegExp(r'今天|今日|今儿'),
        (now, match) => DateTime(now.year, now.month, now.day),
      ),
      // 大后天
      _DatePattern(
        RegExp(r'大后天|大后日'),
        (now, match) => DateTime(now.year, now.month, now.day + 3),
      ),
      // 昨天
      _DatePattern(
        RegExp(r'昨天|昨日|昨儿'),
        (now, match) => DateTime(now.year, now.month, now.day - 1),
      ),
      // 前天
      _DatePattern(
        RegExp(r'前天|前日'),
        (now, match) => DateTime(now.year, now.month, now.day - 2),
      ),
      // 大前天
      _DatePattern(
        RegExp(r'大前天|大前日'),
        (now, match) => DateTime(now.year, now.month, now.day - 3),
      ),
      // 具体日期：3月15号
      _DatePattern(
        RegExp(r'(\d{1,2})月(\d{1,2})(?:号|日)'),
        (now, match) {
          final month = int.parse(match!.group(1)!);
          final day = int.parse(match.group(2)!);
          var year = now.year;
          // 如果月份已过，可能是明年
          if (month < now.month || (month == now.month && day < now.day)) {
            year++;
          }
          return DateTime(year, month, day);
        },
      ),
      // 上个月 X 号：上月15号、上个月5号
      _DatePattern(
        RegExp(r'上(?:个)?月(\d{1,2})(?:号|日)'),
        (now, match) {
          final day = int.parse(match!.group(1)!);
          var year = now.year;
          var month = now.month - 1;
          if (month == 0) {
            month = 12;
            year--;
          }
          return DateTime(year, month, day);
        },
      ),
      // 具体日期带年份：2024年3月15号
      _DatePattern(
        RegExp(r'(\d{4})年(\d{1,2})月(\d{1,2})(?:号|日)'),
        (now, match) {
          final year = int.parse(match!.group(1)!);
          final month = int.parse(match.group(2)!);
          final day = int.parse(match.group(3)!);
          return DateTime(year, month, day);
        },
      ),
      // 星期X
      _DatePattern(
        RegExp(r'星期([一二三四五六日天])'),
        (now, match) {
          final weekdayMap = {'一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '日': 7, '天': 7};
          final targetWeekday = weekdayMap[match!.group(1)!] ?? 1;
          final currentWeekday = now.weekday;
          var daysToAdd = targetWeekday - currentWeekday;
          if (daysToAdd <= 0) {
            daysToAdd += 7; // 下周
          }
          return DateTime(now.year, now.month, now.day + daysToAdd);
        },
      ),
      // 下周X
      _DatePattern(
        RegExp(r'下周([一二三四五六日天])'),
        (now, match) {
          final weekdayMap = {'一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '日': 7, '天': 7};
          final targetWeekday = weekdayMap[match!.group(1)!] ?? 1;
          final currentWeekday = now.weekday;
          var daysToAdd = 7 - currentWeekday + targetWeekday;
          return DateTime(now.year, now.month, now.day + daysToAdd);
        },
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.regex.firstMatch(text);
      if (match != null) {
        final date = pattern.getDate(now, match);
        final remainingText = text.replaceFirst(match.group(0)!, '');
        return _DateParseResult(date: date, remainingText: remainingText.trim());
      }
    }

    return _DateParseResult(date: null, remainingText: text);
  }

  /// 解析时间关键词（几点）
  static _TimeParseResult _parseTimeKeyword(String text) {
    // 匹配模式：
    // - 9点、10点、9:30、10:30
    // - 上午9点、下午3点、晚上8点
    // - 9点半、10点15分

    final patterns = [
      // 9:30、10:15
      RegExp(r'(上午|下午|晚上|早晨|早上|中午|傍晚|凌晨)?\s*(\d{1,2}):(\d{2})'),
      // 9点、9点半、9点30分、10点15
      RegExp(r'(上午|下午|晚上|早晨|早上|中午|傍晚|凌晨)?\s*(\d{1,2})点(?:(\d{1,2})分?|半)?'),
    ];

    for (final regex in patterns) {
      final match = regex.firstMatch(text);
      if (match != null) {
        final period = match.group(1); // 上午/下午等
        final hour = int.parse(match.group(2)!);
        var minute = 0;

        // 处理分钟
        if (match.groupCount >= 3 && match.group(3) != null) {
          if (match.group(3) == '半') {
            minute = 30;
          } else {
            minute = int.tryParse(match.group(3)!) ?? 0;
          }
        }

        // 处理上午/下午
        var adjustedHour = hour;
        if (period == '下午' || period == '晚上' || period == '傍晚') {
          if (hour < 12) adjustedHour += 12;
        } else if (period == '上午' || period == '早晨' || period == '早上') {
          // 保持原样
        } else if (period == '凌晨') {
          // 保持原样（0-5点）
        } else if (period == null && hour <= 6) {
          // 无时段且小时<=6，可能是下午/晚上（如"6点吃饭"通常是18点）
          // 但这里保持原样，由调用方判断
        }

        final remainingText = text.replaceFirst(match.group(0)!, '');
        return _TimeParseResult(
          hour: adjustedHour,
          minute: minute,
          remainingText: remainingText.trim(),
        );
      }
    }

    return _TimeParseResult(hour: null, minute: null, remainingText: text);
  }

  /// 清理时间关键词，保留纯内容
  static String _cleanTimeKeywords(String text) {
    // 移除常见的时间相关词汇
    final timeKeywords = [
      '记得', '提醒', '叫我', '我要', '去', '准备', '开始',
      '的时候', '之前', '之后', '左右',
    ];

    var result = text;
    for (final keyword in timeKeywords) {
      result = result.replaceAll(keyword, '');
    }

    return result.trim();
  }

  /// 查询时匹配 TODO 记录
  /// 
  /// 用户问: "明天几点开会"
  /// 系统解析: 明天 = 3月3日
  /// 查询: 查找 scheduled_time 在 3月3日范围内的记录
  static List<Map<String, dynamic>> matchTodos(
    List<Map<String, dynamic>> todos,
    String queryText,
    DateTime referenceTime,
  ) {
    // 解析查询中的时间
    final queryParse = parse(queryText, referenceTime: referenceTime);
    final queryTime = queryParse['scheduledTime'] as int?;

    if (queryTime == null) {
      // 无时间信息，按关键词匹配
      return todos.where((todo) {
        final content = todo['content'] as String? ?? '';
        return content.contains(queryText.replaceAll(RegExp(r'几点|什么时候|何时'), ''));
      }).toList();
    }

    // 有时间信息，按时间范围匹配
    final queryDate = DateTime.fromMillisecondsSinceEpoch(queryTime);
    final startOfDay = DateTime(queryDate.year, queryDate.month, queryDate.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return todos.where((todo) {
      final scheduledTime = todo['scheduled_time'] as int?;
      if (scheduledTime == null) return false;

      final todoDate = DateTime.fromMillisecondsSinceEpoch(scheduledTime);
      return todoDate.isAfter(startOfDay) && todoDate.isBefore(endOfDay);
    }).toList();
  }
}

/// 日期解析结果
class _DateParseResult {
  final DateTime? date;
  final String remainingText;

  _DateParseResult({required this.date, required this.remainingText});
}

/// 时间解析结果
class _TimeParseResult {
  final int? hour;
  final int? minute;
  final String remainingText;

  _TimeParseResult({
    required this.hour,
    required this.minute,
    required this.remainingText,
  });
}

/// 日期模式
class _DatePattern {
  final RegExp regex;
  final DateTime Function(DateTime, RegExpMatch?) getDate;

  _DatePattern(this.regex, this.getDate);
}
