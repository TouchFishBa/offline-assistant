import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 暖夜主题 - Warm Night Style
///
/// 设计灵感：
/// - 深棕暖黑底色，营造沉稳夜晚氛围
/// - 琥珀金强调色，温润而有力
/// - 层次丰富的暗系卡片背景
/// - 区别于霓虹玻璃的"冷酷科技感"，提供"暖系奢华感"
class WarmNightTheme {
  // ========== 背景色板 ==========

  static const Color background = Color(0xFF16130E); // 深暖黑
  static const Color surface = Color(0xFF1E1916); // 比背景略亮
  static const Color card = Color(0xFF24201A); // 卡片底色
  static const Color cardHighlight = Color(0xFF2C2620); // 悬停/激活

  // ========== 琥珀金主色 ==========

  static const Color primaryColor = Color(0xFFF59E0B); // amber-500
  static const Color primaryLight = Color(0xFFFDE68A); // amber-200，用于发光高亮
  static const Color primaryDark = Color(0xFFD97706); // amber-600，按压态
  static const Color secondaryColor = Color(0xFFB45309); // amber-700
  static const Color secondaryLight = Color(0xFFFCD34D); // amber-300
  static const Color accentColor = Color(0xFFF59E0B); // 与主色一致

  // ========== 文字色板 ==========

  static const Color textPrimary = Color(0xFFFEF3C7); // amber-100，暖白
  static const Color textSecondary = Color(0xFFB8895A); // 暖棕灰
  static const Color textTertiary = Color(0xFF7C5A3E); // 深暖棕
  static const Color textInverse = Color(0xFF16130E); // 反色（深色背景上用白，浅色上用此）

  // ========== 边框色板 ==========

  static const Color borderLight = Color(0xFF2E2820); // 极细暗边框
  static const Color borderMedium = Color(0xFF3D3428); // 普通边框
  static const Color borderGlow = Color(0xFFF59E0B); // 琥珀发光边框，配合 withOpacity 使用

  // ========== 状态色 ==========

  static const Color incomeColor = Color(0xFF34D399); // emerald-400 鲜绿
  static const Color expenseColor = Color(0xFFF87171); // red-400 柔红

  // ========== 圆角 ==========

  static const double radiusSmall = 8.0;
  static const double radiusMedium = 14.0;
  static const double radiusLarge = 20.0;
  static const double radiusXLarge = 28.0;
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
      Color(0xFF1A1510), // 略亮暖黑
      Color(0xFF16130E), // 深暖黑
      Color(0xFF120F0A), // 最深角
    ],
    stops: [0.0, 0.5, 1.0],
  );

  // ========== 阴影 ==========

  static List<BoxShadow> get shadowSmall => [
    BoxShadow(
      color: primaryColor.withOpacity(0.12),
      blurRadius: 8,
      offset: const Offset(0, 3),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.35),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get shadowMedium => [
    BoxShadow(
      color: primaryColor.withOpacity(0.18),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.45),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  // ========== 卡片装饰 ==========

  static BoxDecoration get cardDecoration => BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2C2620), Color(0xFF24201A)],
    ),
    borderRadius: BorderRadius.circular(radiusMedium),
    border: Border.all(color: borderMedium, width: 1),
    boxShadow: shadowSmall,
  );

  // ========== ThemeData ==========

  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: primaryColor,
        onPrimary: textInverse,
        primaryContainer: const Color(0xFF2C2210),
        onPrimaryContainer: primaryLight,
        secondary: secondaryColor,
        onSecondary: textInverse,
        secondaryContainer: const Color(0xFF281B08),
        onSecondaryContainer: secondaryLight,
        surface: surface,
        onSurface: textPrimary,
        surfaceContainerHighest: cardHighlight,
        onSurfaceVariant: textSecondary,
        outline: borderMedium,
        outlineVariant: borderLight,
        error: expenseColor,
        onError: textInverse,
        shadow: Colors.black.withOpacity(0.5),
      ),
      scaffoldBackgroundColor: background,
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          side: const BorderSide(color: borderMedium, width: 1),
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
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primaryColor,
        unselectedItemColor: textSecondary,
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
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: borderMedium),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: borderMedium),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
        hintStyle: const TextStyle(color: textSecondary),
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
        linearTrackColor: borderMedium,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        labelStyle: const TextStyle(color: textPrimary, fontSize: 12),
        side: const BorderSide(color: borderMedium),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: cardHighlight,
        contentTextStyle: const TextStyle(color: textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
