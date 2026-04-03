import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/screens/settings/settings_screen.dart';
import 'package:voice_assistant/screens/settings/usage_guide_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_theme': 'cartoon'});
  });

  testWidgets('settings screen shows usage guide entry', (tester) async {
    final themeProvider = ThemeProvider();
    await themeProvider.initTheme();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );

    expect(find.text('使用说明'), findsOneWidget);
  });

  testWidgets('usage guide screen shows key sections', (tester) async {
    final themeProvider = ThemeProvider();
    await themeProvider.initTheme();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: const MaterialApp(home: UsageGuideScreen()),
      ),
    );

    await tester.pump();

    expect(find.text('快速开始'), findsOneWidget);
    expect(find.text('指令示例'), findsOneWidget);
  });
}

