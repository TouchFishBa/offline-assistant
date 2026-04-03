import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/app_provider.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/screens/main_navigation.dart';
import 'package:voice_assistant/widgets/app_floating_overlay_host.dart';
import 'package:voice_assistant/widgets/floating_xiaoji_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_theme': 'cartoon'});
  });

  testWidgets('shows floating widget even when current tab is not home', (
    tester,
  ) async {
    final appProvider = AppProvider();
    final themeProvider = ThemeProvider();
    await themeProvider.initTheme();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppProvider>.value(value: appProvider),
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ],
        child: MaterialApp(
          home: const MainNavigation(),
          builder: (context, child) => AppFloatingOverlayHost(
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );

    await tester.tap(find.text('笔记'));
    await tester.pump(const Duration(milliseconds: 200));

    appProvider.debugSetWakeWordTriggered(true);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(FloatingXiaojiWidget), findsOneWidget);

    appProvider.debugSetWakeWordTriggered(false);
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pumpAndSettle();
  });
}
