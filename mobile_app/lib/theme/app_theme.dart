import 'package:flutter/material.dart';

/// 卡通风格主题配置
/// 使用 Material 3 设计规范，明亮活泼的配色方案
class AppTheme {
  // 私有构造函数，防止实例化
  AppTheme._();

  // ==================== 品牌颜色 ====================
  /// 主色调 - 活力橙
  static const Color primaryColor = Color(0xFFFF8C42);
  
  /// 次要色调 - 天空蓝
  static const Color secondaryColor = Color(0xFF4ECDC4);
  
  /// 第三色调 - 青草绿
  static const Color tertiaryColor = Color(0xFF95E1D3);
  
  /// 强调色 - 阳光黄
  static const Color accentColor = Color(0xFFFFD93D);
  
  /// 粉色点缀
  static const Color pinkAccent = Color(0xFFFF6B9D);
  
  /// 紫色点缀
  static const Color purpleAccent = Color(0xFFC9B1FF);

  // ==================== 亮色主题颜色 ====================
  /// 亮色背景
  static const Color lightBackground = Color(0xFFFEF9F3);
  
  /// 亮色表面
  static const Color lightSurface = Color(0xFFFFFFFF);
  
  /// 亮色卡片背景
  static const Color lightCard = Color(0xFFFFF8F0);
  
  /// 亮色错误色
  static const Color lightError = Color(0xFFFF6B6B);

  // ==================== 暗色主题颜色 ====================
  /// 暗色背景
  static const Color darkBackground = Color(0xFF1A1A2E);
  
  /// 暗色表面
  static const Color darkSurface = Color(0xFF16213E);
  
  /// 暗色卡片背景
  static const Color darkCard = Color(0xFF0F3460);
  
  /// 暗色错误色
  static const Color darkError = Color(0xFFFF6B6B);

  // ==================== 文字颜色 ====================
  /// 亮色主题主要文字
  static const Color lightOnBackground = Color(0xFF2D3436);
  
  /// 亮色主题次要文字
  static const Color lightOnSurface = Color(0xFF636E72);
  
  /// 暗色主题主要文字
  static const Color darkOnBackground = Color(0xFFFEF9F3);
  
  /// 暗色主题次要文字
  static const Color darkOnSurface = Color(0xFFB2BEC3);

  // ==================== 渐变颜色 ====================
  /// 主渐变
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFF8C42), Color(0xFFFF6B9D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  /// 次要渐变
  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [Color(0xFF4ECDC4), Color(0xFF95E1D3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  /// 彩虹渐变
  static const LinearGradient rainbowGradient = LinearGradient(
    colors: [
      Color(0xFFFF8C42),
      Color(0xFFFFD93D),
      Color(0xFF4ECDC4),
      Color(0xFF95E1D3),
      Color(0xFFC9B1FF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ==================== 圆角 ====================
  /// 小圆角
  static const double radiusSmall = 8.0;
  
  /// 中等圆角
  static const double radiusMedium = 16.0;
  
  /// 大圆角
  static const double radiusLarge = 24.0;
  
  /// 超大圆角
  static const double radiusXLarge = 32.0;
  
  /// 圆形
  static const double radiusCircular = 100.0;

  // ==================== 阴影 ====================
  /// 小阴影
  static List<BoxShadow> get shadowSmall => [
    BoxShadow(
      color: primaryColor.withOpacity(0.15),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];
  
  /// 中等阴影
  static List<BoxShadow> get shadowMedium => [
    BoxShadow(
      color: primaryColor.withOpacity(0.2),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
  
  /// 大阴影
  static List<BoxShadow> get shadowLarge => [
    BoxShadow(
      color: primaryColor.withOpacity(0.25),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
  
  /// 卡通风格阴影（彩色偏移）
  static List<BoxShadow> get cartoonShadow => [
    BoxShadow(
      color: secondaryColor.withOpacity(0.3),
      blurRadius: 0,
      offset: const Offset(4, 4),
    ),
    BoxShadow(
      color: accentColor.withOpacity(0.2),
      blurRadius: 0,
      offset: const Offset(-2, -2),
    ),
  ];

  // ==================== 间距 ====================
  /// 超小间距
  static const double spacingXSmall = 4.0;
  
  /// 小间距
  static const double spacingSmall = 8.0;
  
  /// 中间距
  static const double spacingMedium = 16.0;
  
  /// 大间距
  static const double spacingLarge = 24.0;
  
  /// 超大间距
  static const double spacingXLarge = 32.0;

  // ==================== 亮色主题 ====================
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      
      // 颜色方案
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFFFFE5D9),
        onPrimaryContainer: Color(0xFF8B4513),
        secondary: secondaryColor,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFFE0F7FA),
        onSecondaryContainer: Color(0xFF006064),
        tertiary: tertiaryColor,
        onTertiary: Color(0xFF2D3436),
        tertiaryContainer: Color(0xFFE8F8F5),
        onTertiaryContainer: Color(0xFF1E8449),
        surface: lightSurface,
        onSurface: lightOnBackground,
        surfaceContainerHighest: lightCard,
        onSurfaceVariant: lightOnSurface,
        error: lightError,
        onError: Colors.white,
        errorContainer: Color(0xFFFFE5E5),
        onErrorContainer: Color(0xFFB71C1C),
        outline: Color(0xFFDDD5C7),
        shadow: Color(0x3D000000),
      ),
      
      //  scaffold 背景
      scaffoldBackgroundColor: lightBackground,
      
      // 卡片主题
      cardTheme: CardThemeData(
        color: lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
        margin: const EdgeInsets.all(0),
      ),
      
      // 应用栏主题
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: lightBackground,
        foregroundColor: lightOnBackground,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: lightOnBackground,
          letterSpacing: 0.5,
        ),
      ),
      
      // 底部导航栏主题
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: lightSurface,
        selectedItemColor: primaryColor,
        unselectedItemColor: lightOnSurface,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      
      // 浮动按钮主题
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCircular),
        ),
      ),
      
      // 按钮主题
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: spacingLarge,
            vertical: spacingMedium,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor, width: 2),
          padding: const EdgeInsets.symmetric(
            horizontal: spacingLarge,
            vertical: spacingMedium,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(
            horizontal: spacingMedium,
            vertical: spacingSmall,
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      
      // 输入框主题
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightCard,
        contentPadding: const EdgeInsets.all(spacingMedium),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: lightError, width: 2),
        ),
        hintStyle: const TextStyle(
          color: lightOnSurface,
          fontSize: 14,
        ),
      ),
      
      // 对话框主题
      dialogTheme: DialogThemeData(
        backgroundColor: lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      
      //  snackBar 主题
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: darkSurface,
        contentTextStyle: TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
      ),
      
      //  chip 主题
      chipTheme: ChipThemeData(
        backgroundColor: lightCard,
        selectedColor: primaryColor.withOpacity(0.2),
        labelStyle: const TextStyle(color: lightOnBackground),
        secondaryLabelStyle: const TextStyle(color: primaryColor),
        padding: const EdgeInsets.symmetric(
          horizontal: spacingSmall,
          vertical: spacingXSmall,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      
      // 分割线主题
      dividerTheme: const DividerThemeData(
        color: Color(0xFFEEE5D7),
        thickness: 1,
        space: spacingMedium,
      ),
      
      // 文字主题
      textTheme: _buildTextTheme(Brightness.light),
    );
  }

  // ==================== 暗色主题 ====================
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      
      // 颜色方案
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFF8B4513),
        onPrimaryContainer: Color(0xFFFFE5D9),
        secondary: secondaryColor,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFF006064),
        onSecondaryContainer: Color(0xFFE0F7FA),
        tertiary: tertiaryColor,
        onTertiary: Color(0xFF2D3436),
        tertiaryContainer: Color(0xFF1E8449),
        onTertiaryContainer: Color(0xFFE8F8F5),
        surface: darkSurface,
        onSurface: darkOnBackground,
        surfaceContainerHighest: darkCard,
        onSurfaceVariant: darkOnSurface,
        error: darkError,
        onError: Colors.white,
        errorContainer: Color(0xFFB71C1C),
        onErrorContainer: Color(0xFFFFE5E5),
        outline: Color(0xFF3D4F6F),
        shadow: Color(0x3D000000),
      ),
      
      // scaffold 背景
      scaffoldBackgroundColor: darkBackground,
      
      // 卡片主题
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
        margin: const EdgeInsets.all(0),
      ),
      
      // 应用栏主题
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: darkBackground,
        foregroundColor: darkOnBackground,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: darkOnBackground,
          letterSpacing: 0.5,
        ),
      ),
      
      // 底部导航栏主题
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: primaryColor,
        unselectedItemColor: darkOnSurface,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      
      // 浮动按钮主题
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCircular),
        ),
      ),
      
      // 按钮主题
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: spacingLarge,
            vertical: spacingMedium,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor, width: 2),
          padding: const EdgeInsets.symmetric(
            horizontal: spacingLarge,
            vertical: spacingMedium,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(
            horizontal: spacingMedium,
            vertical: spacingSmall,
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      
      // 输入框主题
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCard,
        contentPadding: const EdgeInsets.all(spacingMedium),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: darkError, width: 2),
        ),
        hintStyle: const TextStyle(
          color: darkOnSurface,
          fontSize: 14,
        ),
      ),
      
      // 对话框主题
      dialogTheme: DialogThemeData(
        backgroundColor: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      
      // snackBar 主题
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: lightSurface,
        contentTextStyle: TextStyle(color: lightOnBackground),
        behavior: SnackBarBehavior.floating,
      ),
      
      // chip 主题
      chipTheme: ChipThemeData(
        backgroundColor: darkCard,
        selectedColor: primaryColor.withOpacity(0.3),
        labelStyle: const TextStyle(color: darkOnBackground),
        secondaryLabelStyle: const TextStyle(color: primaryColor),
        padding: const EdgeInsets.symmetric(
          horizontal: spacingSmall,
          vertical: spacingXSmall,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      
      // 分割线主题
      dividerTheme: const DividerThemeData(
        color: Color(0xFF3D4F6F),
        thickness: 1,
        space: spacingMedium,
      ),
      
      // 文字主题
      textTheme: _buildTextTheme(Brightness.dark),
    );
  }

  // ==================== 文字主题构建 ====================
  static TextTheme _buildTextTheme(Brightness brightness) {
    final Color textColor = brightness == Brightness.light 
        ? lightOnBackground 
        : darkOnBackground;
    final Color secondaryTextColor = brightness == Brightness.light 
        ? lightOnSurface 
        : darkOnSurface;

    return TextTheme(
      // 大标题
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: textColor,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: textColor,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      displaySmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: textColor,
        letterSpacing: -0.5,
        height: 1.3,
      ),
      
      // 标题
      headlineLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: textColor,
        letterSpacing: 0,
        height: 1.3,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: textColor,
        letterSpacing: 0,
        height: 1.3,
      ),
      headlineSmall: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textColor,
        letterSpacing: 0,
        height: 1.4,
      ),
      
      // 小标题
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textColor,
        letterSpacing: 0.15,
        height: 1.4,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: textColor,
        letterSpacing: 0.15,
        height: 1.4,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: textColor,
        letterSpacing: 0.1,
        height: 1.4,
      ),
      
      // 正文
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.normal,
        color: textColor,
        letterSpacing: 0.5,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: textColor,
        letterSpacing: 0.25,
        height: 1.5,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: secondaryTextColor,
        letterSpacing: 0.4,
        height: 1.5,
      ),
      
      // 标签
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: textColor,
        letterSpacing: 0.1,
        height: 1.4,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: secondaryTextColor,
        letterSpacing: 0.5,
        height: 1.4,
      ),
      labelSmall: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: secondaryTextColor,
        letterSpacing: 0.5,
        height: 1.4,
      ),
    );
  }
}

/// 扩展方法，方便使用主题
extension AppThemeExtension on BuildContext {
  /// 获取当前主题
  ThemeData get theme => Theme.of(this);
  
  /// 获取当前颜色方案
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  
  /// 获取文字主题
  TextTheme get textTheme => Theme.of(this).textTheme;
  
  /// 判断是否为暗色模式
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
