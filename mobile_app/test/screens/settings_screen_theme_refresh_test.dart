import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/screens/settings/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_theme': 'cartoon'});
  });

  testWidgets('settings screen refreshes theme subtitle after selection', (
    tester,
  ) async {
    final themeProvider = ThemeProvider();
    await themeProvider.initTheme();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: MaterialApp(home: const SettingsScreen()),
      ),
    );

    expect(find.text('当前：卡通风格'), findsOneWidget);

    await tester.tap(find.text('主题选择'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('极简风格'));
    await tester.pumpAndSettle();

    expect(find.text('当前：极简风格'), findsOneWidget);
  });
}
