import 'package:flutter/material.dart';

import '../../providers/theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass_theme.dart';
import '../../theme/minimal_theme.dart';
import '../../theme/warm_night_theme.dart';
import '../../theme/girlish_theme.dart';

class SettingsCardStyleData {
  const SettingsCardStyleData({
    required this.cardColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.iconSurfaceColor,
    required this.actionSurfaceColor,
    required this.shadowColor,
    required this.useGradientBackground,
  });

  final Color cardColor;
  final Color titleColor;
  final Color subtitleColor;
  final Color iconSurfaceColor;
  final Color actionSurfaceColor;
  final Color shadowColor;
  final bool useGradientBackground;
}

class SettingsDialogStyleData {
  const SettingsDialogStyleData({
    required this.backgroundColor,
    required this.titleColor,
    required this.bodyColor,
    required this.actionColor,
    required this.selectedColor,
    required this.borderColor,
    this.surfaceGradient,
  });

  final Color backgroundColor;
  final Color titleColor;
  final Color bodyColor;
  final Color actionColor;
  final Color selectedColor;
  final Color borderColor;
  final Gradient? surfaceGradient;
}

class SettingsPreviewStyleData {
  const SettingsPreviewStyleData({
    required this.backgroundColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.badgeColor,
    required this.badgeForegroundColor,
    required this.hasGradient,
    this.gradient,
  });

  final Color backgroundColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final Color badgeColor;
  final Color badgeForegroundColor;
  final bool hasGradient;
  final Gradient? gradient;
}

class SettingsThemeStyles {
  const SettingsThemeStyles._();

  static SettingsCardStyleData cardStyle(
    AppThemeType themeType, {
    required Color accentColor,
  }) {
    switch (themeType) {
      case AppThemeType.glass:
        return SettingsCardStyleData(
          cardColor: GlassTheme.glassWhite10,
          titleColor: GlassTheme.textPrimary,
          subtitleColor: GlassTheme.textSecondary,
          iconSurfaceColor: accentColor.withAlpha(50),
          actionSurfaceColor: accentColor.withAlpha(45),
          shadowColor: Colors.black.withAlpha(30),
          useGradientBackground: true,
        );
      case AppThemeType.minimal:
        return const SettingsCardStyleData(
          cardColor: MinimalTheme.card,
          titleColor: MinimalTheme.textPrimary,
          subtitleColor: MinimalTheme.textSecondary,
          iconSurfaceColor: MinimalTheme.gray100,
          actionSurfaceColor: MinimalTheme.gray100,
          shadowColor: Colors.transparent,
          useGradientBackground: false,
        );
      case AppThemeType.cartoon:
        return SettingsCardStyleData(
          cardColor: Colors.white,
          titleColor: AppTheme.lightOnBackground,
          subtitleColor: AppTheme.lightOnSurface,
          iconSurfaceColor: accentColor.withValues(alpha: 0.12),
          actionSurfaceColor: accentColor.withValues(alpha: 0.12),
          shadowColor: accentColor.withValues(alpha: 0.15),
          useGradientBackground: false,
        );
      case AppThemeType.warmNight:
        return SettingsCardStyleData(
          cardColor: WarmNightTheme.card,
          titleColor: WarmNightTheme.textPrimary,
          subtitleColor: WarmNightTheme.textSecondary,
          iconSurfaceColor: accentColor.withAlpha(45),
          actionSurfaceColor: accentColor.withAlpha(40),
          shadowColor: Colors.black.withAlpha(60),
          useGradientBackground: true,
        );
      case AppThemeType.girlish:
        return SettingsCardStyleData(
          cardColor: GirlishTheme.card,
          titleColor: GirlishTheme.textPrimary,
          subtitleColor: GirlishTheme.textSecondary,
          iconSurfaceColor: accentColor.withAlpha(30),
          actionSurfaceColor: accentColor.withAlpha(25),
          shadowColor: GirlishTheme.primaryColor.withAlpha(20),
          useGradientBackground: true,
        );
    }
  }

  static SettingsDialogStyleData dialogStyle(AppThemeType themeType) {
    switch (themeType) {
      case AppThemeType.glass:
        return SettingsDialogStyleData(
          backgroundColor: GlassTheme.backgroundMid,
          titleColor: GlassTheme.textPrimary,
          bodyColor: GlassTheme.textSecondary,
          actionColor: GlassTheme.accentColor,
          selectedColor: GlassTheme.primaryLight,
          borderColor: GlassTheme.borderGlow,
          surfaceGradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              GlassTheme.primaryColor.withAlpha(55),
              GlassTheme.backgroundMid,
              GlassTheme.secondaryColor.withAlpha(45),
            ],
          ),
        );
      case AppThemeType.minimal:
        return const SettingsDialogStyleData(
          backgroundColor: MinimalTheme.card,
          titleColor: MinimalTheme.textPrimary,
          bodyColor: MinimalTheme.textSecondary,
          actionColor: MinimalTheme.accentColor,
          selectedColor: MinimalTheme.accentColor,
          borderColor: MinimalTheme.borderMedium,
        );
      case AppThemeType.cartoon:
        return const SettingsDialogStyleData(
          backgroundColor: Colors.white,
          titleColor: AppTheme.lightOnBackground,
          bodyColor: AppTheme.lightOnSurface,
          actionColor: AppTheme.primaryColor,
          selectedColor: AppTheme.primaryColor,
          borderColor: AppTheme.primaryColor,
          surfaceGradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFAF1), Color(0xFFFFF0F7)],
          ),
        );
      case AppThemeType.warmNight:
        return SettingsDialogStyleData(
          backgroundColor: WarmNightTheme.card,
          titleColor: WarmNightTheme.textPrimary,
          bodyColor: WarmNightTheme.textSecondary,
          actionColor: WarmNightTheme.primaryColor,
          selectedColor: WarmNightTheme.primaryLight,
          borderColor: WarmNightTheme.borderGlow.withOpacity(0.45),
          surfaceGradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              WarmNightTheme.cardHighlight,
              WarmNightTheme.card,
            ],
          ),
        );
      case AppThemeType.girlish:
        return SettingsDialogStyleData(
          backgroundColor: GirlishTheme.card,
          titleColor: GirlishTheme.textPrimary,
          bodyColor: GirlishTheme.textSecondary,
          actionColor: GirlishTheme.primaryColor,
          selectedColor: GirlishTheme.primaryDark,
          borderColor: GirlishTheme.borderMedium,
          surfaceGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF5F8), Color(0xFFFFF0F5)],
          ),
        );
    }
  }

  static SettingsPreviewStyleData previewStyle(
    AppThemeType themeType, {
    required bool isSelected,
  }) {
    switch (themeType) {
      case AppThemeType.cartoon:
        return SettingsPreviewStyleData(
          backgroundColor: const Color(0xFFFFF8F0),
          borderColor:
              isSelected ? AppTheme.primaryColor : AppTheme.secondaryColor,
          titleColor: AppTheme.lightOnBackground,
          subtitleColor: AppTheme.lightOnSurface,
          badgeColor: AppTheme.accentColor,
          badgeForegroundColor: AppTheme.lightOnBackground,
          hasGradient: true,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF1DE), Color(0xFFFFE7F1)],
          ),
        );
      case AppThemeType.glass:
        return SettingsPreviewStyleData(
          backgroundColor: GlassTheme.glassWhite10,
          borderColor:
              isSelected ? GlassTheme.primaryLight : GlassTheme.borderLight,
          titleColor: GlassTheme.textPrimary,
          subtitleColor: GlassTheme.textSecondary,
          badgeColor: GlassTheme.primaryLight,
          badgeForegroundColor: GlassTheme.backgroundMid,
          hasGradient: true,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              GlassTheme.primaryColor.withAlpha(80),
              GlassTheme.secondaryColor.withAlpha(50),
            ],
          ),
        );
      case AppThemeType.minimal:
        return SettingsPreviewStyleData(
          backgroundColor: MinimalTheme.card,
          borderColor: isSelected
              ? MinimalTheme.accentColor
              : MinimalTheme.borderMedium,
          titleColor: MinimalTheme.textPrimary,
          subtitleColor: MinimalTheme.textSecondary,
          badgeColor: MinimalTheme.accentColor,
          badgeForegroundColor: MinimalTheme.textInverse,
          hasGradient: false,
        );
      case AppThemeType.warmNight:
        return SettingsPreviewStyleData(
          backgroundColor: WarmNightTheme.card,
          borderColor: isSelected
              ? WarmNightTheme.primaryColor
              : WarmNightTheme.borderMedium,
          titleColor: WarmNightTheme.textPrimary,
          subtitleColor: WarmNightTheme.textSecondary,
          badgeColor: WarmNightTheme.primaryColor,
          badgeForegroundColor: WarmNightTheme.textInverse,
          hasGradient: true,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [WarmNightTheme.cardHighlight, WarmNightTheme.card],
          ),
        );
      case AppThemeType.girlish:
        return SettingsPreviewStyleData(
          backgroundColor: GirlishTheme.card,
          borderColor: isSelected
              ? GirlishTheme.primaryColor
              : GirlishTheme.borderLight,
          titleColor: GirlishTheme.textPrimary,
          subtitleColor: GirlishTheme.textSecondary,
          badgeColor: GirlishTheme.primaryColor,
          badgeForegroundColor: GirlishTheme.textInverse,
          hasGradient: true,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [GirlishTheme.cardHighlight, GirlishTheme.card],
          ),
        );
    }
  }
}
