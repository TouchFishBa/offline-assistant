 /// 时间范围类
class DateTimeRange {
  final DateTime start;
  final DateTime end;
  final bool isCompare;
  final List<DateTimeRange>? subRanges;

  DateTimeRange({
    required this.start,
    required this.end,
    this.isCompare = false,
    this.subRanges,
  });

  @override
  String toString() {
    return 'DateTimeRange(${start.toIso8601String()} - ${end.toIso8601String()})';
  }
}

/// 动态时间解析器
/// 支持中文自然语言时间表达式的解析
/// 完全离线工作，使用设备系统时间作为参考点
class DynamicTimeParser {
  /// 参考时间点（用于测试时可注入，默认使用系统当前时间）
  final DateTime? referenceTime;

  DynamicTimeParser({this.referenceTime});

  /// 获取当前参考时间
  DateTime get now => referenceTime ?? DateTime.now();

  /// 解析时间字符串，返回起始和结束时间戳
  /// 
  /// 支持格式：
  /// - '_' 或 '' : 返回 null（表示全部时间）
  /// - 相对时间: 最近一周、最近三个月、近7天
  /// - 绝对时间: 5月13号、2024-01-15
  /// - 模糊时间: 今天、昨天、本周、上周、本月、上个月、今年
  /// - 扩展时间: 大前天、这个季度、上半年、去年双十一
  /// - 对比时间: 上个月,这个月、去年,今年
  DateTimeRange? parse(String timeStr) {
    if (timeStr == '_' || timeStr.isEmpty) return null;

    // 1. 解析扩展时间缩写（大前天、这个季度等）
    final extended = _parseExtended(timeStr);
    if (extended != null) return extended;

    // 2. 解析相对时间（最近X天/周/月）
    final relative = _parseRelative(timeStr);
    if (relative != null) return relative;

    // 3. 解析对比时间（A,B）
    if (timeStr.contains(',')) {
      return _parseCompare(timeStr);
    }

    // 4. 解析具体日期（X月X号、yyyy-MM-dd）
    final absolute = _parseAbsolute(timeStr);
    if (absolute != null) return absolute;

    // 5. 解析模糊时间（今天、本月、今年）
    return _parseFuzzy(timeStr);
  }

  /// 解析扩展时间缩写
  /// 支持：大前天、前天、前X天、这个季度、上个季度、上半年、下半年、
  ///       去年、前年、去年双十一、春节期间等
  DateTimeRange? _parseExtended(String str) {
    final currentTime = now;

    // 多天前系列（固定表达）
    if (str.contains('大前天')) {
      final date = currentTime.subtract(const Duration(days: 3));
      return _createDayRange(date);
    }
    if (str.contains('前天')) {
      final date = currentTime.subtract(const Duration(days: 2));
      return _createDayRange(date);
    }

    // 动态"前X天"格式：前2天、前3天、前5天等
    final daysAgoPattern = RegExp(r'前\s*(\d+)\s*天');
    final daysAgoMatch = daysAgoPattern.firstMatch(str);
    if (daysAgoMatch != null) {
      final days = int.tryParse(daysAgoMatch.group(1)!) ?? 1;
      final date = currentTime.subtract(Duration(days: days));
      return _createDayRange(date);
    }

    // 季度系列
    if (str.contains('这个季度') || str.contains('本季度')) {
      return _getCurrentQuarter(currentTime);
    }
    if (str.contains('上个季度') || str.contains('上季度')) {
      return _getLastQuarter(currentTime);
    }

    // 半年系列
    if (str.contains('上半年')) {
      return _getFirstHalfYear(currentTime);
    }
    if (str.contains('下半年')) {
      return _getSecondHalfYear(currentTime);
    }

    // 年份系列
    if (str.contains('前年')) {
      return _getYearRange(currentTime.year - 2);
    }

    // 节日系列
    if (str.contains('双十一') || str.contains('双11')) {
      return _parseDoubleEleven(str, currentTime);
    }
    if (str.contains('春节')) {
      return _parseSpringFestival(str, currentTime);
    }
    if (str.contains('元旦')) {
      return _parseNewYear(str, currentTime);
    }
    if (str.contains('国庆')) {
      return _parseNationalDay(str, currentTime);
    }

    return null;
  }

  /// 创建单日时间范围
  DateTimeRange _createDayRange(DateTime date) {
    return DateTimeRange(
      start: DateTime(date.year, date.month, date.day, 0, 0, 0),
      end: DateTime(date.year, date.month, date.day, 23, 59, 59),
    );
  }

  /// 获取当前季度
  DateTimeRange _getCurrentQuarter(DateTime currentTime) {
    final quarter = (currentTime.month - 1) ~/ 3;
    final startMonth = quarter * 3 + 1;
    return DateTimeRange(
      start: DateTime(currentTime.year, startMonth, 1),
      end: currentTime,
    );
  }

  /// 获取上个季度
  DateTimeRange _getLastQuarter(DateTime currentTime) {
    var year = currentTime.year;
    var quarter = (currentTime.month - 1) ~/ 3 - 1;
    
    if (quarter < 0) {
      quarter = 3;
      year--;
    }
    
    final startMonth = quarter * 3 + 1;
    final endMonth = startMonth + 3;
    
    return DateTimeRange(
      start: DateTime(year, startMonth, 1),
      end: DateTime(year, endMonth, 0, 23, 59, 59),
    );
  }

  /// 获取上半年
  DateTimeRange _getFirstHalfYear(DateTime currentTime) {
    return DateTimeRange(
      start: DateTime(currentTime.year, 1, 1),
      end: DateTime(currentTime.year, 6, 30, 23, 59, 59),
    );
  }

  /// 获取下半年
  DateTimeRange _getSecondHalfYear(DateTime currentTime) {
    return DateTimeRange(
      start: DateTime(currentTime.year, 7, 1),
      end: DateTime(currentTime.year, 12, 31, 23, 59, 59),
    );
  }

  /// 获取指定年份范围
  DateTimeRange _getYearRange(int year) {
    return DateTimeRange(
      start: DateTime(year, 1, 1),
      end: DateTime(year, 12, 31, 23, 59, 59),
    );
  }

  /// 解析双十一
  DateTimeRange _parseDoubleEleven(String str, DateTime currentTime) {
    var year = currentTime.year;
    
    if (str.contains('去年')) {
      year--;
    } else if (str.contains('前年')) {
      year -= 2;
    }
    
    // 双十一是11月11日
    return _createDayRange(DateTime(year, 11, 11));
  }

  /// 解析春节（简化版，使用固定日期范围）
  /// 实际春节日期每年不同，这里使用常见的春节前后10天
  DateTimeRange _parseSpringFestival(String str, DateTime currentTime) {
    var year = currentTime.year;
    
    if (str.contains('去年')) {
      year--;
    } else if (str.contains('前年')) {
      year -= 2;
    }
    
    // 春节通常在1月下旬到2月中旬
    // 简化处理：返回2月1日前后15天
    return DateTimeRange(
      start: DateTime(year, 1, 20),
      end: DateTime(year, 2, 20, 23, 59, 59),
    );
  }

  /// 解析元旦
  DateTimeRange _parseNewYear(String str, DateTime currentTime) {
    var year = currentTime.year;
    
    if (str.contains('去年')) {
      year--;
    } else if (str.contains('前年')) {
      year -= 2;
    }
    
    return _createDayRange(DateTime(year, 1, 1));
  }

  /// 解析国庆
  DateTimeRange _parseNationalDay(String str, DateTime currentTime) {
    var year = currentTime.year;
    
    if (str.contains('去年')) {
      year--;
    } else if (str.contains('前年')) {
      year -= 2;
    }
    
    return _createDayRange(DateTime(year, 10, 1));
  }

  /// 解析相对时间：最近X天/周/月/年
  DateTimeRange? _parseRelative(String str) {
    // 匹配模式：最近/近 + 数字 + [个] + 天/周/星期/月/年
    // 支持：最近3个月、最近3月、近3个月、近3月
    final pattern = RegExp(r'(?:最近|近)\s*(\d+)\s*(个)?\s*(天|周|星期|月|年)');
    final match = pattern.firstMatch(str);

    if (match != null) {
      final num = int.tryParse(match.group(1)!) ?? 1;
      final unit = match.group(3);  // group(2) 是可选的 "个"

      final days = switch (unit) {
        '天' => num,
        '周' || '星期' => num * 7,
        '月' => num * 30,
        '年' => num * 365,
        _ => num,
      };

      final currentTime = now;
      return DateTimeRange(
        start: currentTime.subtract(Duration(days: days)),
        end: currentTime,
      );
    }

    // 特殊：最近一周（无数字）
    if (str.contains('最近一周') || str.contains('近一周')) {
      final currentTime = now;
      return DateTimeRange(
        start: currentTime.subtract(const Duration(days: 7)),
        end: currentTime,
      );
    }

    return null;
  }

  /// 解析绝对时间：X月X号 或 yyyy-MM-dd
  DateTimeRange? _parseAbsolute(String str) {
    // 匹配：X月X号、X月X日
    final pattern = RegExp(r'(\d{1,2})月(\d{1,2})(?:号|日)');
    final match = pattern.firstMatch(str);

    if (match != null) {
      final month = int.parse(match.group(1)!);
      final day = int.parse(match.group(2)!);
      final currentTime = now;

      // 验证月份和日期有效性
      if (month < 1 || month > 12 || day < 1 || day > 31) {
        return null;
      }

      var date = DateTime(currentTime.year, month, day);
      // 如果日期在未来，可能是去年的
      if (date.isAfter(currentTime)) {
        date = DateTime(currentTime.year - 1, month, day);
      }

      return _createDayRange(date);
    }

    // 匹配：yyyy-MM-dd 格式
    final isoPattern = RegExp(r'(\d{4})-(\d{2})-(\d{2})');
    final isoMatch = isoPattern.firstMatch(str);

    if (isoMatch != null) {
      final year = int.parse(isoMatch.group(1)!);
      final month = int.parse(isoMatch.group(2)!);
      final day = int.parse(isoMatch.group(3)!);

      // 验证日期有效性
      if (month < 1 || month > 12 || day < 1 || day > 31) {
        return null;
      }

      try {
        final date = DateTime(year, month, day);
        return _createDayRange(date);
      } catch (e) {
        return null;
      }
    }

    return null;
  }

  /// 解析模糊时间：今天、昨天、上周、本月等
  DateTimeRange? _parseFuzzy(String str) {
    final currentTime = now;

    // 先尝试解析带时间点的格式：昨天上午 9 点、上个月 15 号下午 3 点
    final dateTimeResult = _parseDateTimeWithTime(str, currentTime);
    if (dateTimeResult != null) {
      return dateTimeResult;
    }

    return switch (str) {
      '今天' => DateTimeRange(
        start: DateTime(currentTime.year, currentTime.month, currentTime.day),
        end: currentTime,
      ),
      '昨天' => _createDayRange(
        currentTime.subtract(const Duration(days: 1)),
      ),
      '前天' => _createDayRange(
        currentTime.subtract(const Duration(days: 2)),
      ),
      '大前天' => _createDayRange(
        currentTime.subtract(const Duration(days: 3)),
      ),
      '本周' || '这周' => DateTimeRange(
        start: currentTime.subtract(Duration(days: currentTime.weekday - 1)),
        end: currentTime,
      ),
      '上周' => DateTimeRange(
        start: currentTime.subtract(Duration(days: currentTime.weekday + 6)),
        end: currentTime.subtract(Duration(days: currentTime.weekday)),
      ),
      '本月' || '这个月' => DateTimeRange(
        start: DateTime(currentTime.year, currentTime.month, 1),
        end: currentTime,
      ),
      '上个月' => _getLastMonth(currentTime),
      '去年' => _getYearRange(currentTime.year - 1),
      '今年' => DateTimeRange(
        start: DateTime(currentTime.year, 1, 1),
        end: currentTime,
      ),
      _ => null,
    };
  }

  /// 解析带时间点的日期时间：昨天上午 9 点、上个月 15 号下午 3 点
  DateTimeRange? _parseDateTimeWithTime(String str, DateTime currentTime) {
    // 解析日期部分
    DateTime? date;
    String remainingText = str;

    // 昨天/前天/大前天
    if (str.contains('昨天') || str.contains('昨日')) {
      date = currentTime.subtract(const Duration(days: 1));
      remainingText = str.replaceAll(RegExp(r'昨天 | 昨日'), '');
    } else if (str.contains('前天') || str.contains('前日')) {
      date = currentTime.subtract(const Duration(days: 2));
      remainingText = str.replaceAll(RegExp(r'前天 | 前日'), '');
    } else if (str.contains('大前天') || str.contains('大前日')) {
      date = currentTime.subtract(const Duration(days: 3));
      remainingText = str.replaceAll(RegExp(r'大前天 | 大前日'), '');
    } else if (str.contains('明天') || str.contains('明日')) {
      date = currentTime.add(const Duration(days: 1));
      remainingText = str.replaceAll(RegExp(r'明天 | 明日'), '');
    } else if (str.contains('后天')) {
      date = currentTime.add(const Duration(days: 2));
      remainingText = str.replaceAll(RegExp(r'后天'), '');
    } else if (str.contains('大后天')) {
      date = currentTime.add(const Duration(days: 3));
      remainingText = str.replaceAll(RegExp(r'大后天'), '');
    }
    // 上个月 X 号
    else {
      final lastMonthPattern = RegExp(r'上 (?:个)? 月 (\d{1,2})(?:号 | 日)');
      final lastMonthMatch = lastMonthPattern.firstMatch(str);
      if (lastMonthMatch != null) {
        final day = int.parse(lastMonthMatch.group(1)!);
        var year = currentTime.year;
        var month = currentTime.month - 1;
        if (month == 0) {
          month = 12;
          year--;
        }
        date = DateTime(year, month, day);
        remainingText = str.replaceAll(lastMonthMatch.group(0)!, '');
      }
      // X 月 X 号
      else {
        final datePattern = RegExp(r'(\d{1,2})月(\d{1,2})(?:号 | 日)');
        final dateMatch = datePattern.firstMatch(str);
        if (dateMatch != null) {
          final month = int.parse(dateMatch.group(1)!);
          final day = int.parse(dateMatch.group(2)!);
          var year = currentTime.year;
          if (month < currentTime.month || (month == currentTime.month && day < currentTime.day)) {
            year--;
          }
          date = DateTime(year, month, day);
          remainingText = str.replaceAll(dateMatch.group(0)!, '');
        }
      }
    }

    if (date == null) return null;

    // 解析时间部分
    final timeResult = _parseTimeOfDay(remainingText);
    if (timeResult != null) {
      final hour = timeResult['hour'] as int;
      final minute = timeResult['minute'] as int;
      final dateTime = DateTime(date!.year, date!.month, date!.day, hour, minute);
      return DateTimeRange(
        start: dateTime,
        end: dateTime,
      );
    }

    return null;
  }

  /// 解析一天中的时间：上午 9 点、下午 3 点半、晚上 8:30
  Map<String, int>? _parseTimeOfDay(String text) {
    final patterns = [
      // 9:30、10:15
      RegExp(r'(上午 | 下午 | 晚上 | 早晨 | 早上 | 中午 | 傍晚 | 凌晨)?\s*(\d{1,2}):(\d{2})'),
      // 9 点、9 点半、9 点 30 分、10 点 15
      RegExp(r'(上午 | 下午 | 晚上 | 早晨 | 早上 | 中午 | 傍晚 | 凌晨)?\s*(\d{1,2})点 (?:(\d{1,2})分？|半)?'),
    ];

    for (final regex in patterns) {
      final match = regex.firstMatch(text);
      if (match != null) {
        final period = match.group(1);
        final hour = int.parse(match.group(2)!);
        var minute = 0;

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
          // 保持原样（0-5 点）
        }

        return {'hour': adjustedHour, 'minute': minute};
      }
    }

    return null;
  }

  /// 获取上个月
  DateTimeRange _getLastMonth(DateTime currentTime) {
    var year = currentTime.year;
    var month = currentTime.month - 1;

    if (month == 0) {
      month = 12;
      year--;
    }

    return DateTimeRange(
      start: DateTime(year, month, 1),
      end: DateTime(currentTime.year, currentTime.month, 0, 23, 59, 59),
    );
  }

  /// 解析对比时间：上个月,这个月
  DateTimeRange? _parseCompare(String str) {
    final parts = str.split(',');
    if (parts.length == 2) {
      // 返回多个时间段，由上层处理对比逻辑
      final range1 = parse(parts[0].trim());
      final range2 = parse(parts[1].trim());
      if (range1 != null && range2 != null) {
        return DateTimeRange(
          start: range1.start,
          end: range2.end,
          isCompare: true,
          subRanges: [range1, range2],
        );
      }
    }
    return null;
  }
}

/// 时间解析工具类
/// 提供便捷的时间解析方法
class TimeParserUtil {
  static final DynamicTimeParser _parser = DynamicTimeParser();

  /// 解析时间字符串
  static DateTimeRange? parse(String timeStr) {
    return _parser.parse(timeStr);
  }

  /// 解析为数据库查询用的毫秒时间戳
  static Map<String, int>? parseToTimestamps(String timeStr) {
    final range = _parser.parse(timeStr);
    if (range == null) return null;

    return {
      'start': range.start.millisecondsSinceEpoch,
      'end': range.end.millisecondsSinceEpoch,
    };
  }

  /// 获取支持的时间格式列表
  static List<String> getSupportedFormats() {
    return [
      // 基础格式
      '_ (全部时间)',
      '最近一周 / 近一周',
      '最近X天 / 近X天 (如: 最近30天)',
      '最近X月 / 近X月 (如: 最近3个月)',
      '最近X年 / 近X年 (如: 最近1年)',
      
      // 具体日期
      'X月X号 (如: 5月13号)',
      'yyyy-MM-dd (如: 2024-01-15)',
      
      // 相对时间
      '今天',
      '昨天',
      '前天',
      '大前天',
      '本周 / 这周',
      '上周',
      '本月 / 这个月',
      '上个月',
      '今年',
      '去年',
      '前年',
      
      // 季度和半年
      '这个季度 / 本季度',
      '上个季度 / 上季度',
      '上半年',
      '下半年',
      
      // 节日
      '去年双十一 / 双11',
      '春节期间',
      '元旦',
      '国庆',
      
      // 对比
      '上个月,这个月',
      '去年,今年',
      '上周,这周',
    ];
  }
}
