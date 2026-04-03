import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 玻璃拟态主题 - Glassmorphism Style
/// 
/// 设计特点：
/// - 半透明毛玻璃效果
/// - 模糊背景
/// - 柔和渐变
/// - 悬浮卡片
/// - 霓虹光晕
/// - 与卡通风格完全不同

class GlassTheme {
  // ========== 核心配色 - 霓虹紫蓝渐变系 ==========
  
  // 主色调 - 霓虹紫
  static const Color primaryColor = Color(0xFF8B5CF6);
  static const Color primaryLight = Color(0xFFA78BFA);
  static const Color primaryDark = Color(0xFF7C3AED);
  
  // 次要色调 - 电光蓝
  static const Color secondaryColor = Color(0xFF06B6D4);
  static const Color secondaryLight = Color(0xFF22D3EE);
  static const Color secondaryDark = Color(0xFF0891B2);
  
  // 强调色 - 霓虹粉
  static const Color accentColor = Color(0xFFF472B6);
  static const Color accentLight = Color(0xFFF9A8D4);
  
  // 收入/支出颜色
  static const Color incomeColor = Color(0xFF34D399);
  static const Color expenseColor = Color(0xFFFB7185);
  
  // 背景色 - 深空渐变
  static const Color backgroundStart = Color(0xFF0F0F23);
  static const Color backgroundEnd = Color(0xFF1A1A3E);
  static const Color backgroundMid = Color(0xFF16213E);
  
  // 玻璃色板
  static const Color glassWhite = Color(0xFFFFFFFF);
  static const Color glassWhite10 = Color(0x1AFFFFFF);
  static const Color glassWhite20 = Color(0x33FFFFFF);
  static const Color glassWhite30 = Color(0x4DFFFFFF);
  static const Color glassWhite50 = Color(0x80FFFFFF);
  static const Color glassWhite70 = Color(0xB3FFFFFF);
  
  // 文字颜色
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB3FFFFFF);
  static const Color textTertiary = Color(0x80FFFFFF);
  
  // 边框颜色
  static const Color borderLight = Color(0x33FFFFFF);
  static const Color borderMedium = Color(0x4DFFFFFF);
  static const Color borderGlow = Color(0x66FFFFFF);
  
  // ========== 渐变定义 ==========
  
  // 背景渐变
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [backgroundStart, backgroundMid, backgroundEnd],
    stops: [0.0, 0.5, 1.0],
  );
  
  // 霓虹渐变
  static const LinearGradient neonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryColor, secondaryColor],
  );
  
  // 玻璃渐变
  static const LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [glassWhite20, glassWhite10],
  );
  
  // 收入渐变
  static const LinearGradient incomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [incomeColor, Color(0xFF6EE7B7)],
  );
  
  // 支出渐变
  static const LinearGradient expenseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [expenseColor, Color(0xFFFCA5A5)],
  );
  
  // ========== 圆角定义 ==========
  static const double radiusSmall = 12.0;
  static const double radiusMedium = 20.0;
  static const double radiusLarge = 28.0;
  static const double radiusXLarge = 36.0;
  static const double radiusCircular = 100.0;
  
  // ========== 间距定义 ==========
  static const double spacingXSmall = 4.0;
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;
  static const double spacingXLarge = 32.0;
  
  // ========== 玻璃效果装饰 ==========
  
  /// 玻璃卡片装饰
  static BoxDecoration get glassCardDecoration => BoxDecoration(
    gradient: glassGradient,
    borderRadius: BorderRadius.circular(radiusLarge),
    border: Border.all(color: borderLight, width: 1),
    boxShadow: [
      BoxShadow(
        color: primaryColor.withAlpha(30),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
      BoxShadow(
        color: Colors.black.withAlpha(40),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );
  
  /// 霓虹发光装饰
  static BoxDecoration get neonGlowDecoration => BoxDecoration(
    gradient: neonGradient,
    borderRadius: BorderRadius.circular(radiusCircular),
    boxShadow: [
      BoxShadow(
        color: primaryColor.withAlpha(100),
        blurRadius: 20,
        spreadRadius: 2,
      ),
      BoxShadow(
        color: secondaryColor.withAlpha(60),
        blurRadius: 40,
        spreadRadius: 4,
      ),
    ],
  );
  
  /// 悬浮玻璃装饰
  static BoxDecoration get floatingGlassDecoration => BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [glassWhite30, glassWhite10],
    ),
    borderRadius: BorderRadius.circular(radiusXLarge),
    border: Border.all(color: borderMedium, width: 1.5),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withAlpha(50),
        blurRadius: 30,
        offset: const Offset(0, 10),
      ),
      BoxShadow(
        color: primaryColor.withAlpha(20),
        blurRadius: 20,
        offset: const Offset(0, 5),
      ),
    ],
  );
  
  // ========== 主题数据 ==========
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      
      // 颜色方案
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFF4C1D95),
        onPrimaryContainer: primaryLight,
        secondary: secondaryColor,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFF164E63),
        onSecondaryContainer: secondaryLight,
        surface: Colors.transparent,
        onSurface: textPrimary,
        surfaceContainerHighest: glassWhite10,
        onSurfaceVariant: textSecondary,
        outline: borderLight,
        outlineVariant: borderMedium,
        error: expenseColor,
        onError: Colors.white,
        shadow: Colors.black,
      ),
      
      // scaffold 背景
      scaffoldBackgroundColor: Colors.transparent,
      
      // 卡片主题
      cardTheme: CardThemeData(
        color: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
        margin: const EdgeInsets.all(0),
      ),
      
      // 应用栏主题
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: textPrimary,
          letterSpacing: -0.5,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      
      // 底部导航栏主题
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: primaryLight,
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
      
      // 导航栏主题 (Material 3)
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: glassWhite10,
        indicatorColor: primaryColor.withAlpha(50),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: primaryLight,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: textTertiary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primaryLight);
          }
          return const IconThemeData(color: textTertiary);
        }),
        elevation: 0,
        shadowColor: Colors.transparent,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),
      
      // 浮动按钮主题
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 8,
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
          ),
        ),
      ),
      
      // 填充按钮主题
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: glassWhite30,
          foregroundColor: Colors.white,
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
          ),
        ),
      ),
      
      // 轮廓按钮主题
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryLight,
          side: const BorderSide(color: borderMedium, width: 1.5),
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
          ),
        ),
      ),
      
      // 文本按钮主题
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryLight,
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
        fillColor: glassWhite10,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spacingMedium,
          vertical: spacingMedium,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primaryLight, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: expenseColor, width: 1.5),
        ),
        hintStyle: const TextStyle(
          color: textTertiary,
          fontSize: 14,
        ),
      ),
      
      // 对话框主题
      dialogTheme: DialogThemeData(
        backgroundColor: backgroundMid,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXLarge),
        ),
      ),
      
      // snackBar 主题
      snackBarTheme: SnackBarThemeData(
        backgroundColor: glassWhite20,
        contentTextStyle: const TextStyle(color: textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusMedium)),
          side: const BorderSide(color: borderLight),
        ),
      ),
      
      // chip 主题
      chipTheme: ChipThemeData(
        backgroundColor: glassWhite10,
        selectedColor: primaryColor.withAlpha(50),
        labelStyle: const TextStyle(color: textPrimary),
        secondaryLabelStyle: const TextStyle(color: primaryLight),
        padding: const EdgeInsets.symmetric(
          horizontal: spacingSmall,
          vertical: spacingXSmall,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          side: const BorderSide(color: borderLight),
        ),
      ),
      
      // 分割线主题
      dividerTheme: const DividerThemeData(
        color: borderLight,
        thickness: 1,
        space: spacingMedium,
      ),
      
      // 文字主题
      textTheme: _buildTextTheme(),
    );
  }
  
  // ========== 文字主题构建 ==========
  static TextTheme _buildTextTheme() {
    return const TextTheme(
      // 大标题
      displayLarge: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.bold,
        color: textPrimary,
        letterSpacing: -1,
        height: 1.2,
      ),
      displayMedium: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: textPrimary,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      displaySmall: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: textPrimary,
        letterSpacing: -0.5,
        height: 1.3,
      ),
      
      // 页面标题
      headlineLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: -0.5,
        height: 1.3,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: -0.5,
        height: 1.3,
      ),
      headlineSmall: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: -0.3,
        height: 1.4,
      ),
      
      // 卡片标题
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: -0.3,
        height: 1.4,
      ),
      titleMedium: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0,
        height: 1.4,
      ),
      titleSmall: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: textSecondary,
        letterSpacing: 0,
        height: 1.4,
      ),
      
      // 正文
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: textPrimary,
        letterSpacing: 0,
        height: 1.6,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: textPrimary,
        letterSpacing: 0,
        height: 1.6,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: textSecondary,
        letterSpacing: 0,
        height: 1.5,
      ),
      
      // 标签
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        letterSpacing: 0.3,
        height: 1.4,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: textSecondary,
        letterSpacing: 0.3,
        height: 1.4,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: textTertiary,
        letterSpacing: 0.4,
        height: 1.3,
      ),
    );
  }
}

/// 玻璃容器组件
class GlassContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final Color? backgroundColor;
  final List<BoxShadow>? boxShadow;
  final Border? border;
  
  const GlassContainer({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.backgroundColor,
    this.boxShadow,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            backgroundColor ?? GlassTheme.glassWhite20,
            (backgroundColor ?? GlassTheme.glassWhite10).withAlpha(100),
          ],
        ),
        borderRadius: BorderRadius.circular(borderRadius ?? GlassTheme.radiusLarge),
        border: border ?? Border.all(color: GlassTheme.borderLight, width: 1),
        boxShadow: boxShadow ?? [
          BoxShadow(
            color: GlassTheme.primaryColor.withAlpha(20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// 霓虹发光按钮
class NeonButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool isPrimary;
  
  const NeonButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.isPrimary = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: GlassTheme.spacingLarge,
          vertical: GlassTheme.spacingMedium,
        ),
        decoration: BoxDecoration(
          gradient: isPrimary ? GlassTheme.neonGradient : null,
          color: isPrimary ? null : GlassTheme.glassWhite20,
          borderRadius: BorderRadius.circular(GlassTheme.radiusMedium),
          border: Border.all(
            color: isPrimary ? Colors.transparent : GlassTheme.borderMedium,
            width: 1.5,
          ),
          boxShadow: isPrimary ? [
            BoxShadow(
              color: GlassTheme.primaryColor.withAlpha(80),
              blurRadius: 15,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: GlassTheme.secondaryColor.withAlpha(40),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
            ],
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
