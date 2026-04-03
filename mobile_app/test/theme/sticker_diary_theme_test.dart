import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/theme/sticker_diary_theme.dart';
import 'package:voice_assistant/theme/theme_extension.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('sticker diary theme enum exposes the expected metadata', () {
    expect(AppThemeType.stickerDiary.value, 'sticker_diary');
    expect(AppThemeType.stickerDiary.label, '贴纸日记');
    expect(AppThemeType.stickerDiary.displayName, '贴纸日记');
    expect(AppThemeType.stickerDiary.previewColors, hasLength(3));
    expect(
      AppThemeType.stickerDiary.previewColors.first,
      StickerDiaryTheme.primaryColor,
    );
  });

  testWidgets('theme provider resolves sticker diary themes and mode', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_theme': 'sticker_diary',
    });

    final provider = ThemeProvider();
    await provider.initTheme();

    expect(provider.currentTheme, AppThemeType.stickerDiary);
    expect(provider.currentThemeLabel, '贴纸日记');
    expect(provider.isStickerDiaryTheme, isTrue);
    expect(provider.isDarkTheme, isFalse);
    expect(provider.themeMode, ThemeMode.light);
    expect(provider.lightTheme.scaffoldBackgroundColor,
        StickerDiaryTheme.background);
    expect(provider.darkTheme.scaffoldBackgroundColor,
        StickerDiaryTheme.background);
  });

  testWidgets('theme extension uses sticker diary tokens explicitly', (
    tester,
  ) async {
    final provider = ThemeProvider();
    await provider.initTheme();
    await provider.setTheme(AppThemeType.stickerDiary);

    late Color primaryColor;
    late Color backgroundColor;
    late Color cardColor;
    late bool isStickerDiaryTheme;
    late bool isCartoonTheme;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              primaryColor = context.primaryColor;
              backgroundColor = context.backgroundColor;
              cardColor = context.cardColor;
              isStickerDiaryTheme = context.isStickerDiaryTheme;
              isCartoonTheme = context.isCartoonTheme;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(primaryColor, StickerDiaryTheme.primaryColor);
    expect(backgroundColor, StickerDiaryTheme.background);
    expect(cardColor, StickerDiaryTheme.card);
    expect(isStickerDiaryTheme, isTrue);
    expect(isCartoonTheme, isFalse);
  });
}

