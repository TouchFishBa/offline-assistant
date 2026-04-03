import 'package:mobile_app/utils/todo_time_parser.dart';

void main() {
  final testCases = [
    '上个月15号上午9点',
    '上个月20号下午3点半',
    '上个月5号晚上8点',
    '昨天9点',
    '前天下午3点',
    '明天下午2点半',
  ];
  
  final now = DateTime.now();
  print('当前时间: $now\n');
  print('=' * 50);
  
  for (final text in testCases) {
    final result = TodoTimeParser.parse(text, referenceTime: now);
    final scheduledTime = result['scheduledTime'];
    final content = result['content'];
    
    print('输入: $text');
    print('内容: $content');
    if (scheduledTime != null) {
      final dt = DateTime.fromMillisecondsSinceEpoch(scheduledTime);
      print('解析时间: $dt');
    } else {
      print('解析时间: null');
    }
    print('-' * 50);
  }
}
