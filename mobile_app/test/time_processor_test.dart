import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/utils/time_processor.dart';

void main() {
  group('TimeProcessor Tests', () {
    group('processTime', () {
      test('处理 "_" 应返回 null', () {
        final result = TimeProcessor.processTime('_');
        expect(result, isNull);
      });

      test('处理 null 应返回 null', () {
        final result = TimeProcessor.processTime(null);
        expect(result, isNull);
      });

      test('处理空字符串应返回 null', () {
        final result = TimeProcessor.processTime('');
        expect(result, isNull);
      });

      test('处理 "今天"', () {
        final result = TimeProcessor.processTime('今天');
        expect(result, isNotNull);
        expect(result!.containsKey('start'), isTrue);
        expect(result.containsKey('end'), isTrue);
        expect(result['start'], isA<int>());
        expect(result['end'], isA<int>());
      });

      test('处理 "昨天"', () {
        final result = TimeProcessor.processTime('昨天');
        expect(result, isNotNull);
        expect(result!['start'], isA<int>());
        expect(result['end'], isA<int>());
      });

      test('处理 "最近一周"', () {
        final result = TimeProcessor.processTime('最近一周');
        expect(result, isNotNull);
      });

      test('处理 "前2天"', () {
        final result = TimeProcessor.processTime('前2天');
        expect(result, isNotNull);
      });

      test('处理 "5月13号"', () {
        final result = TimeProcessor.processTime('5月13号');
        expect(result, isNotNull);
      });
    });

    group('processFromAI', () {
      test('处理 AI 时间字段 "今天"', () {
        final result = TimeProcessor.processFromAI('今天');
        expect(result, isNotNull);
        expect(result!['start'], isA<int>());
      });

      test('处理 AI 时间字段 null', () {
        final result = TimeProcessor.processFromAI(null);
        expect(result, isNull);
      });
    });

    group('isCompareTime', () {
      test('"上个月,这个月" 应返回 true', () {
        final result = TimeProcessor.isCompareTime('上个月,这个月');
        expect(result, isTrue);
      });

      test('"去年,今年" 应返回 true', () {
        final result = TimeProcessor.isCompareTime('去年,今年');
        expect(result, isTrue);
      });

      test('"今天" 应返回 false', () {
        final result = TimeProcessor.isCompareTime('今天');
        expect(result, isFalse);
      });

      test('null 应返回 false', () {
        final result = TimeProcessor.isCompareTime(null);
        expect(result, isFalse);
      });
    });

    group('getCompareRanges', () {
      test('获取 "上个月,这个月" 的子范围', () {
        final result = TimeProcessor.getCompareRanges('上个月,这个月');
        expect(result, isNotNull);
        expect(result!.length, equals(2));
      });

      test('获取 "今天" 的子范围应返回 null', () {
        final result = TimeProcessor.getCompareRanges('今天');
        expect(result, isNull);
      });
    });

    group('formatTimestamp', () {
      test('格式化时间戳', () {
        final timestamp = DateTime(2024, 1, 15).millisecondsSinceEpoch;
        final result = TimeProcessor.formatTimestamp(timestamp);
        expect(result, equals('2024年1月15日'));
      });
    });

    group('formatTimeRange', () {
      test('格式化时间范围', () {
        final range = {
          'start': DateTime(2024, 1, 15).millisecondsSinceEpoch,
          'end': DateTime(2024, 1, 20).millisecondsSinceEpoch,
        };
        final result = TimeProcessor.formatTimeRange(range);
        expect(result, contains('2024年1月15日'));
        expect(result, contains('至'));
        expect(result, contains('2024年1月20日'));
      });
    });

    group('isValidTimeString', () {
      test('"今天" 应返回 true', () {
        final result = TimeProcessor.isValidTimeString('今天');
        expect(result, isTrue);
      });

      test('"_" 应返回 true', () {
        final result = TimeProcessor.isValidTimeString('_');
        expect(result, isTrue);
      });

      test('无效字符串应返回 false', () {
        final result = TimeProcessor.isValidTimeString('无效时间');
        expect(result, isFalse);
      });

      test('null 应返回 false', () {
        final result = TimeProcessor.isValidTimeString(null);
        expect(result, isFalse);
      });
    });
  });

  group('TimeProcessResult Tests', () {
    test('hasRange 应正确判断', () {
      final result = TimeProcessResult(
        startTimestamp: 1705276800000,
        endTimestamp: 1705363199999,
      );
      expect(result.hasRange, isTrue);
    });

    test('无时间范围时 hasRange 应返回 false', () {
      final result = TimeProcessResult();
      expect(result.hasRange, isFalse);
    });

    test('toQueryParams 应返回正确格式', () {
      final result = TimeProcessResult(
        startTimestamp: 1705276800000,
        endTimestamp: 1705363199999,
      );
      final params = result.toQueryParams();
      expect(params, isNotNull);
      expect(params!['start'], equals(1705276800000));
      expect(params['end'], equals(1705363199999));
    });

    test('displayString 应格式化正确', () {
      final result = TimeProcessResult(
        startTimestamp: DateTime(2024, 1, 15).millisecondsSinceEpoch,
        endTimestamp: DateTime(2024, 1, 15, 23, 59, 59).millisecondsSinceEpoch,
      );
      expect(result.displayString, equals('2024年1月15日'));
    });
  });

  group('AdvancedTimeProcessor Tests', () {
    late AdvancedTimeProcessor processor;

    setUp(() {
      processor = AdvancedTimeProcessor(
        referenceTime: DateTime(2024, 1, 15, 12, 0, 0),
      );
    });

    test('处理 "今天"', () {
      final result = processor.process('今天');
      expect(result, isNotNull);
      expect(result.hasRange, isTrue);
      expect(result.isCompare, isFalse);
    });

    test('处理 "上个月,这个月"', () {
      final result = processor.process('上个月,这个月');
      expect(result, isNotNull);
      expect(result.isCompare, isTrue);
      expect(result.subRanges, isNotNull);
      expect(result.subRanges!.length, equals(2));
    });

    test('处理 "_"', () {
      final result = processor.process('_');
      expect(result, isNotNull);
      expect(result.hasRange, isFalse);
    });
  });
}
