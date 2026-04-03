import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/services/floating_widget_position_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FloatingWidgetPositionService', () {
    late FloatingWidgetPositionService service;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      service = FloatingWidgetPositionService();
    });

    test('returns null when no saved position exists', () async {
      expect(await service.loadPosition(), isNull);
    });

    test('persists and restores floating widget position', () async {
      const position = Offset(123.5, 256.0);

      await service.savePosition(position);

      expect(await service.loadPosition(), position);
    });
  });
}
