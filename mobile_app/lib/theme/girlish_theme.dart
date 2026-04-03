import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 少女粉主题 - Girlish / Sakura Style
///
/// 设计灵感：
/// - 樱花粉 + 薰衣草紫的渐变背景，少女感满满
/// - 玫瑰粉主色调，优雅而不刺眼
/// - 白色卡片配粉色边框，清新纯净
/// - 深梅红文字色，与粉色调和谐统一
/// - 轻盈的阴影带粉色调，梦幻浪漫
class GirlishTheme {
  // ========== 背景色板 ==========

  static const Color background = Color(0xFFFFF0F5); // 薰衣草腮红
  static const Color surface = Color(0xFFFFF0F3); // 玫瑰白
  static const Color card = Color(0xFFFFFFFF); // 纯白卡片
  static const Color cardHighlight = Color(0xFFFFF5F8); // 极浅粉

  // ========== 玫瑰粉主色 ==========

  static const Color primaryColor = Color(0xFFF472B6); // pink-400
  static const Color primaryLight = Color(0xFFFBCFE8); // pink-200
  static const Color primaryDark = Color(0xFFEC4899); // pink-500
  static const Color secondaryColor = Color(0xFFA78BFA); // violet-400
  static const Color secondaryLight = Color(0xFFDDD6FE); // violet-200
  static const Color accentColor = Color(0xFFFB7185); // rose-400

  // ========== 文字色板 (深梅色系，与粉色和谐) ==========

  static const Color textPrimary = Color(0xFF4A1942); // 深梅紫
  static const Color textSecondary = Color(0xFF7E5475); // 柔梅色
  static const Color textTertiary = Color(0xFFA88BA0); // 淡梅灰
  static const Color textInverse = Color(0xFFFFFFFF); // 白色

  // ========== 边框色板 ==========

  static const Color borderLight = Color(0xFFFFE4EC); // 极浅粉边
  static const Color borderMedium = Color(0xFFF9A8C9); // 中粉边框
  static const Color borderGlow = Color(0xFFEC4899); // 粉色发光

  // ========== 状态色 ==========

  static const Color incomeColor = Color(0xFF10B981); // emerald-500
  static const Color expenseColor = Color(0xFFF43F5E); // rose-500

  // ========== 圆角 (微微更大，更柔和) ==========

  static const double radiusSmall = 10.0;
  static const double radiusMedium = 16.0;
  static const double radiusLarge = 22.0;
  static const double radiusXLarge = 30.0;
  static const double radiusCircular = 100.0;

  // ========== 间距 ==========

  static const double spacingXSmall = 4.0;
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;
  static const double spacingXLarge = 32.0;

  // ========== 渐变背景 ==========

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFF5F8), // 暖粉
      Color(0xFFFFF0F5), // 薰衣草腮红
      Color(0xFFF5EDFF), // 淡紫
    ],
    stops: [0.0, 0.5, 1.0],
  );

  // ========== 阴影 (粉色调轻盈阴影) ==========

  static List<BoxShadow> get shadowSmall => [
    BoxShadow(
      color: primaryColor.withOpacity(0.10),
      blurRadius: 8,
      offset: const Offset(0, 3),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 4,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get shadowMedium => [
    BoxShadow(
      color: primaryColor.withOpacity(0.14),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  // ========== 卡片装饰 ==========

  static BoxDecoration get cardDecoration => BoxDecoration(
    color: card,
    borderRadius: BorderRadius.circular(radiusMedium),
    border: Border.all(color: borderLight, width: 1),
    boxShadow: shadowSmall,
  );

  // ========== ThemeData ==========

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: primaryColor,
        onPrimary: textInverse,
        primaryContainer: primaryLight,
        onPrimaryContainer: primaryDark,
        secondary: secondaryColor,
        onSecondary: textInverse,
        secondaryContainer: secondaryLight,
        onSecondaryContainer: const Color(0xFF5B21B6),
        surface: surface,
        onSurface: textPrimary,
        surfaceContainerHighest: cardHighlight,
        onSurfaceVariant: textSecondary,
        outline: borderMedium,
        outlineVariant: borderLight,
        error: expenseColor,
        onError: textInverse,
        shadow: Colors.black.withOpacity(0.08),
      ),
      scaffoldBackgroundColor: background,
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          side: const BorderSide(color: borderLight, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: background,
        foregroundColor: textPrimary,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: textPrimary,
          letterSpacing: -0.3,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: card,
        selectedItemColor: primaryColor,
        unselectedItemColor: textTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderLight,
        thickness: 1,
        space: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: borderMedium),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
        hintStyle: const TextStyle(color: textTertiary),
        labelStyle: const TextStyle(color: textSecondary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: textInverse,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          elevation: 0,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primaryColor),
      ),
      iconTheme: const IconThemeData(color: textSecondary, size: 24),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primaryColor,
        linearTrackColor: borderLight,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardHighlight,
        labelStyle: const TextStyle(color: textPrimary, fontSize: 12),
        side: const BorderSide(color: borderLight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: card,
        contentTextStyle: const TextStyle(color: textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
