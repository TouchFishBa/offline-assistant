import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/app_provider.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/theme/sticker_diary_theme.dart';
import 'package:voice_assistant/widgets/model_loading_dialog.dart';
import 'package:voice_assistant/widgets/themed_segmented_selector.dart';
import 'package:voice_assistant/screens/main_navigation.dart';

void main() {
  Future<ThemeProvider> buildThemeProvider() async {
    SharedPreferences.setMockInitialValues({'app_theme': 'sticker_diary'});
    final provider = ThemeProvider();
    await provider.initTheme();
    return provider;
  }

  Future<Widget> buildHarness(Widget child) async {
    final themeProvider = await buildThemeProvider();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<AppProvider>(
          create: (_) => AppProvider(),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('main navigation uses sticker diary navigation colors', (
    tester,
  ) async {
    await tester.pumpWidget(await buildHarness(const MainNavigation()));
    await tester.pump();

    final homeIcon = tester.widget<Icon>(find.byIcon(Icons.home));
    expect(homeIcon.color, StickerDiaryTheme.primaryColor);
  });

  testWidgets('model loading dialog uses sticker diary surface colors', (
    tester,
  ) async {
    await tester.pumpWidget(
      await buildHarness(
        const ModelLoadingDialog(
          stage: ModelLoadingStage.llm,
          wakeWordEnabled: true,
          stageTitle: '备用标题',
          stageDescription: '备用描述',
          guidanceText: '提示文案',
        ),
      ),
    );

    final containers = tester.widgetList<Container>(find.byType(Container));
    final themedContainer = containers.firstWhere((container) {
      final decoration = container.decoration;
      if (decoration is! BoxDecoration) {
        return false;
      }
      return decoration.color == StickerDiaryTheme.card ||
          decoration.gradient != null;
    });

    final decoration = themedContainer.decoration as BoxDecoration;
    expect(decoration.color, StickerDiaryTheme.card);
  });

  testWidgets('themed segmented selector uses sticker diary selected styling', (
    tester,
  ) async {
    await tester.pumpWidget(
      await buildHarness(
        ThemedSegmentedSelector<String>(
          value: 'expense',
          options: const [
            ThemedSegmentedOption<String>(
              value: 'expense',
              label: '支出',
              icon: Icons.arrow_upward_rounded,
            ),
            ThemedSegmentedOption<String>(
              value: 'income',
              label: '收入',
              icon: Icons.arrow_downward_rounded,
            ),
          ],
          onChanged: (_) {},
        ),
      ),
    );

    final inks = tester.widgetList<Ink>(find.byType(Ink)).toList();
    final selectedDecoration = inks.first.decoration as BoxDecoration;

    expect(selectedDecoration.border, isNotNull);
    expect(selectedDecoration.border, isA<Border>());
    expect(selectedDecoration.border!.top.color, StickerDiaryTheme.primaryColor);
  });
}
