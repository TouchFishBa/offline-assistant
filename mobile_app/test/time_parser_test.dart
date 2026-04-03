import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/utils/time_parser.dart';

void main() {
  group('DynamicTimeParser Tests', () {
    late DynamicTimeParser parser;
    
    // 使用固定时间作为参考点：2024年1月15日 12:00:00
    final referenceTime = DateTime(2024, 1, 15, 12, 0, 0);
    
    setUp(() {
      parser = DynamicTimeParser(referenceTime: referenceTime);
    });

    group('基础格式测试', () {
      test('解析 "_" 应返回 null', () {
        final result = parser.parse('_');
        expect(result, isNull);
      });

      test('解析空字符串应返回 null', () {
        final result = parser.parse('');
        expect(result, isNull);
      });
    });

    group('相对时间测试', () {
      test('解析 "最近一周"', () {
        final result = parser.parse('最近一周');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 8, 12, 0, 0)));
        expect(result.end, equals(referenceTime));
      });

      test('解析 "近一周"', () {
        final result = parser.parse('近一周');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 8, 12, 0, 0)));
      });

      test('解析 "最近7天"', () {
        final result = parser.parse('最近7天');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 8, 12, 0, 0)));
      });

      test('解析 "最近30天"', () {
        final result = parser.parse('最近30天');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2023, 12, 16, 12, 0, 0)));
      });

      test('解析 "最近3个月"', () {
        final result = parser.parse('最近3个月');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2023, 10, 17, 12, 0, 0)));
      });

      test('解析 "最近1年"', () {
        final result = parser.parse('最近1年');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2023, 1, 15, 12, 0, 0)));
      });
    });

    group('绝对时间测试', () {
      test('解析 "5月13号"', () {
        final result = parser.parse('5月13号');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2023, 5, 13, 0, 0, 0)));
        expect(result.end, equals(DateTime(2023, 5, 13, 23, 59, 59)));
      });

      test('解析 "12月27号"（未来日期应转为去年）', () {
        final result = parser.parse('12月27号');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2023, 12, 27, 0, 0, 0)));
      });

      test('解析 "2024-01-10"', () {
        final result = parser.parse('2024-01-10');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 10, 0, 0, 0)));
      });

      test('解析无效日期 "13月45号" 应返回 null', () {
        final result = parser.parse('13月45号');
        expect(result, isNull);
      });
    });

    group('模糊时间测试', () {
      test('解析 "今天"', () {
        final result = parser.parse('今天');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 15)));
        expect(result.end, equals(referenceTime));
      });

      test('解析 "昨天"', () {
        final result = parser.parse('昨天');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 14, 0, 0, 0)));
        expect(result.end, equals(DateTime(2024, 1, 14, 23, 59, 59)));
      });

      test('解析 "本周"', () {
        final result = parser.parse('本周');
        expect(result, isNotNull);
        // 2024年1月15日是周一，本周开始于1月15日
        expect(result!.start.year, equals(2024));
        expect(result.start.month, equals(1));
        expect(result.start.day, equals(15));
      });

      test('解析 "上周"', () {
        final result = parser.parse('上周');
        expect(result, isNotNull);
        // 上周是1月8日-1月14日
        expect(result!.start.year, equals(2024));
        expect(result.start.month, equals(1));
        expect(result.start.day, equals(8));
        expect(result.end.year, equals(2024));
        expect(result.end.month, equals(1));
        expect(result.end.day, equals(14));
      });

      test('解析 "本月"', () {
        final result = parser.parse('本月');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 1)));
        expect(result.end, equals(referenceTime));
      });

      test('解析 "上个月"', () {
        final result = parser.parse('上个月');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2023, 12, 1)));
        expect(result.end, equals(DateTime(2023, 12, 31, 23, 59, 59)));
      });

      test('解析 "今年"', () {
        final result = parser.parse('今年');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 1)));
        expect(result.end, equals(referenceTime));
      });
    });

    group('扩展时间缩写测试', () {
      test('解析 "大前天"', () {
        final result = parser.parse('大前天');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 12, 0, 0, 0)));
        expect(result.end, equals(DateTime(2024, 1, 12, 23, 59, 59)));
      });

      test('解析 "前天"', () {
        final result = parser.parse('前天');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 13, 0, 0, 0)));
      });

      test('解析 "前2天"', () {
        final result = parser.parse('前2天');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 13, 0, 0, 0)));
        expect(result.end, equals(DateTime(2024, 1, 13, 23, 59, 59)));
      });

      test('解析 "前5天"', () {
        final result = parser.parse('前5天');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 10, 0, 0, 0)));
      });

      test('解析 "这个季度"', () {
        final result = parser.parse('这个季度');
        expect(result, isNotNull);
        // 1月15日属于第一季度（1-3月）
        expect(result!.start, equals(DateTime(2024, 1, 1)));
        expect(result.end, equals(referenceTime));
      });

      test('解析 "上个季度"', () {
        final result = parser.parse('上个季度');
        expect(result, isNotNull);
        // 上个季度是2023年第四季度（10-12月）
        expect(result!.start, equals(DateTime(2023, 10, 1)));
        expect(result.end, equals(DateTime(2023, 12, 31, 23, 59, 59)));
      });

      test('解析 "上半年"', () {
        final result = parser.parse('上半年');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 1)));
        expect(result.end, equals(DateTime(2024, 6, 30, 23, 59, 59)));
      });

      test('解析 "下半年"', () {
        final result = parser.parse('下半年');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 7, 1)));
        expect(result.end, equals(DateTime(2024, 12, 31, 23, 59, 59)));
      });

      test('解析 "前年"', () {
        final result = parser.parse('前年');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2022, 1, 1)));
        expect(result.end, equals(DateTime(2022, 12, 31, 23, 59, 59)));
      });

      test('解析 "去年双十一"', () {
        final result = parser.parse('去年双十一');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2023, 11, 11, 0, 0, 0)));
        expect(result.end, equals(DateTime(2023, 11, 11, 23, 59, 59)));
      });

      test('解析 "春节期间"', () {
        final result = parser.parse('春节期间');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 20)));
        expect(result.end, equals(DateTime(2024, 2, 20, 23, 59, 59)));
      });

      test('解析 "元旦"', () {
        final result = parser.parse('元旦');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 1, 1, 0, 0, 0)));
      });

      test('解析 "国庆"', () {
        final result = parser.parse('国庆');
        expect(result, isNotNull);
        expect(result!.start, equals(DateTime(2024, 10, 1, 0, 0, 0)));
      });
    });

    group('对比时间测试', () {
      test('解析 "上个月,这个月"', () {
        final result = parser.parse('上个月,这个月');
        expect(result, isNotNull);
        expect(result!.isCompare, isTrue);
        expect(result.subRanges, isNotNull);
        expect(result.subRanges!.length, equals(2));
      });

      test('解析 "去年,今年"', () {
        final result = parser.parse('去年,今年');
        expect(result, isNotNull);
        expect(result!.isCompare, isTrue);
      });
    });
  });

  group('TimeParserUtil Tests', () {
    test('parseToTimestamps 应返回毫秒时间戳', () {
      final result = TimeParserUtil.parseToTimestamps('今天');
      expect(result, isNotNull);
      expect(result!.containsKey('start'), isTrue);
      expect(result.containsKey('end'), isTrue);
      expect(result['start'], isA<int>());
      expect(result['end'], isA<int>());
    });

    test('getSupportedFormats 应返回支持的格式列表', () {
      final formats = TimeParserUtil.getSupportedFormats();
      expect(formats, isNotNull);
      expect(formats.isNotEmpty, isTrue);
      expect(formats.contains('今天'), isTrue);
      expect(formats.contains('昨天'), isTrue);
      expect(formats.contains('大前天'), isTrue);
    });
  });

  group('离线功能测试', () {
    test('应使用系统时间作为参考点', () {
      final offlineParser = DynamicTimeParser();
      final result = offlineParser.parse('今天');
      expect(result, isNotNull);
      // 验证使用的是系统当前时间
      final now = DateTime.now();
      expect(result!.start.year, equals(now.year));
      expect(result.start.month, equals(now.month));
      expect(result.start.day, equals(now.day));
    });

    test('注入参考时间应使用注入的时间', () {
      final testTime = DateTime(2023, 6, 15);
      final parser = DynamicTimeParser(referenceTime: testTime);
      final result = parser.parse('昨天');
      expect(result, isNotNull);
      expect(result!.start, equals(DateTime(2023, 6, 14, 0, 0, 0)));
    });
  });

  group('边界情况测试', () {
    late DynamicTimeParser parser;
    
    setUp(() {
      // 使用闰年2月29日作为测试点
      parser = DynamicTimeParser(referenceTime: DateTime(2024, 2, 29));
    });

    test('闰年2月29日解析 "上个月" 应正确处理', () {
      final result = parser.parse('上个月');
      expect(result, isNotNull);
      // 2月29日的上个月是1月
      expect(result!.start, equals(DateTime(2024, 1, 1)));
      expect(result.end, equals(DateTime(2024, 1, 31, 23, 59, 59)));
    });

    test('年末解析 "明年" 相关时间', () {
      final yearEndParser = DynamicTimeParser(referenceTime: DateTime(2024, 12, 31));
      final result = yearEndParser.parse('上周');
      expect(result, isNotNull);
      // 12月31日是周二，上周开始于12月23日
      expect(result!.start, equals(DateTime(2024, 12, 23)));
    });
  });
}
