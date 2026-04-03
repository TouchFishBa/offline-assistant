import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/app_provider.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/widgets/app_floating_overlay_host.dart';
import 'package:voice_assistant/widgets/floating_xiaoji_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_theme': 'cartoon'});
  });

  testWidgets('host can render floating widget without auto starting wake flow', (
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
          builder: (context, child) => AppFloatingOverlayHost(
            enableWakeFlow: false,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      ),
    );

    appProvider.debugSetWakeWordTriggered(true);
    await tester.pump();
    await tester.pump();

    expect(find.byType(FloatingXiaojiWidget), findsOneWidget);
    expect(find.byKey(const Key('app-floating-overlay-draggable')), findsOneWidget);
    expect(find.byIcon(Icons.mic_none), findsOneWidget);
  });
}
