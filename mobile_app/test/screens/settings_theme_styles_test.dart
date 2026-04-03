import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/screens/settings/settings_theme_styles.dart';
import 'package:voice_assistant/theme/app_theme.dart';
import 'package:voice_assistant/theme/glass_theme.dart';
import 'package:voice_assistant/theme/minimal_theme.dart';

void main() {
  group('SettingsThemeStyles', () {
    test('uses non-cartoon tokens for glass theme cards', () {
      final style = SettingsThemeStyles.cardStyle(
        AppThemeType.glass,
        accentColor: Colors.blue,
      );

      expect(style.titleColor, GlassTheme.textPrimary);
      expect(style.subtitleColor, GlassTheme.textSecondary);
      expect(style.useGradientBackground, isTrue);
      expect(style.shadowColor, isNot(AppTheme.primaryColor.withOpacity(0.15)));
    });

    test('uses minimal tokens for minimal theme cards', () {
      final style = SettingsThemeStyles.cardStyle(
        AppThemeType.minimal,
        accentColor: Colors.blue,
      );

      expect(style.titleColor, MinimalTheme.textPrimary);
      expect(style.subtitleColor, MinimalTheme.textSecondary);
      expect(style.cardColor, MinimalTheme.card);
      expect(style.useGradientBackground, isFalse);
    });

    test('uses theme-aware dialog palette', () {
      final glassDialog = SettingsThemeStyles.dialogStyle(AppThemeType.glass);
      final minimalDialog =
          SettingsThemeStyles.dialogStyle(AppThemeType.minimal);

      expect(glassDialog.surfaceGradient, isNotNull);
      expect(glassDialog.borderColor, GlassTheme.borderGlow);
      expect(glassDialog.titleColor, GlassTheme.textPrimary);
      expect(minimalDialog.surfaceGradient, isNull);
      expect(minimalDialog.backgroundColor, MinimalTheme.card);
      expect(minimalDialog.titleColor, MinimalTheme.textPrimary);
    });

    test('builds distinct preview styles for each theme option', () {
      final cartoonPreview = SettingsThemeStyles.previewStyle(
        AppThemeType.cartoon,
        isSelected: false,
      );
      final glassPreview = SettingsThemeStyles.previewStyle(
        AppThemeType.glass,
        isSelected: true,
      );
      final minimalPreview = SettingsThemeStyles.previewStyle(
        AppThemeType.minimal,
        isSelected: false,
      );

      expect(cartoonPreview.hasGradient, isTrue);
      expect(glassPreview.hasGradient, isTrue);
      expect(minimalPreview.hasGradient, isFalse);
      expect(cartoonPreview.borderColor, isNot(glassPreview.borderColor));
      expect(minimalPreview.backgroundColor, MinimalTheme.card);
    });
  });
}
