import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/screens/settings/settings_screen.dart';
import 'package:voice_assistant/screens/settings/settings_theme_styles.dart';
import 'package:voice_assistant/theme/app_theme.dart';
import 'package:voice_assistant/theme/sticker_diary_theme.dart';
import 'package:voice_assistant/theme/theme_extension.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_theme': 'cartoon'});
  });

  test('sticker diary theme uses readable settings preview tokens', () {
    final cardStyle = SettingsThemeStyles.cardStyle(
      AppThemeType.stickerDiary,
      accentColor: StickerDiaryTheme.accentColor,
    );
    final dialogStyle =
        SettingsThemeStyles.dialogStyle(AppThemeType.stickerDiary);
    final selectedPreview = SettingsThemeStyles.previewStyle(
      AppThemeType.stickerDiary,
      isSelected: true,
    );
    final unselectedPreview = SettingsThemeStyles.previewStyle(
      AppThemeType.stickerDiary,
      isSelected: false,
    );

    expect(cardStyle.cardColor, StickerDiaryTheme.card);
    expect(cardStyle.titleColor, StickerDiaryTheme.textPrimary);
    expect(cardStyle.subtitleColor, StickerDiaryTheme.textSecondary);
    expect(cardStyle.useGradientBackground, isTrue);
    expect(dialogStyle.backgroundColor, StickerDiaryTheme.card);
    expect(dialogStyle.titleColor, StickerDiaryTheme.textPrimary);
    expect(dialogStyle.bodyColor, StickerDiaryTheme.textSecondary);
    expect(dialogStyle.actionColor, StickerDiaryTheme.primaryDark);
    expect(dialogStyle.surfaceGradient, isNotNull);
    expect(selectedPreview.hasGradient, isTrue);
    expect(selectedPreview.borderColor, StickerDiaryTheme.primaryColor);
    expect(selectedPreview.titleColor, StickerDiaryTheme.textPrimary);
    expect(selectedPreview.subtitleColor, StickerDiaryTheme.textSecondary);
    expect(selectedPreview.badgeForegroundColor, Colors.white);
    expect(unselectedPreview.borderColor, StickerDiaryTheme.borderLight);
  });

  testWidgets('settings screen shows sticker diary entry in theme picker', (
    tester,
  ) async {
    final themeProvider = ThemeProvider();
    await themeProvider.initTheme();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );

    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(AppThemeType.stickerDiary.displayName), findsOneWidget);
    expect(
      find.text('日系贴纸本风，柔和留白且易读'),
      findsOneWidget,
    );
  });
}
