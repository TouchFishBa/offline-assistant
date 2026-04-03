import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/database_service.dart';

void main() {
  test('TODO lookup prefers scheduled_time over created_at', () {
    final timestamp = resolveTodoLookupDisplayTimestamp({
      'scheduled_time': 2000,
      'created_at': 1000,
    });

    expect(timestamp, 2000);
  });

  test('TODO lookup falls back to created_at when scheduled_time is missing', () {
    final timestamp = resolveTodoLookupDisplayTimestamp({
      'scheduled_time': null,
      'created_at': 1000,
    });

    expect(timestamp, 1000);
  });
}
