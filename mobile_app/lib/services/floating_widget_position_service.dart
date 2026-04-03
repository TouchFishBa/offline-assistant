import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_settings_keys.dart';

class FloatingWidgetPositionService {
  Future<Offset?> loadPosition() async {
    final prefs = await SharedPreferences.getInstance();
    final dx = prefs.getDouble(AppSettingsKeys.floatingWidgetOffsetDx);
    final dy = prefs.getDouble(AppSettingsKeys.floatingWidgetOffsetDy);

    if (dx == null || dy == null) {
      return null;
    }

    return Offset(dx, dy);
  }

  Future<void> savePosition(Offset position) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(
      AppSettingsKeys.floatingWidgetOffsetDx,
      position.dx,
    );
    await prefs.setDouble(
      AppSettingsKeys.floatingWidgetOffsetDy,
      position.dy,
    );
  }
}
