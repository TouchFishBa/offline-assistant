import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import 'app_theme.dart';
import 'glass_theme.dart';
import 'minimal_theme.dart';
import 'warm_night_theme.dart';
import 'girlish_theme.dart';

/// 主题扩展
/// 提供统一的主题属性访问方法，避免重复的三元判断
/// 
/// 使用方式：
/// ```dart
/// context.themeType          // 获取当前主题类型
/// context.isGlassTheme       // 是否是玻璃主题
/// context.isMinimalTheme     // 是否是极简主题
/// context.isCartoonTheme     // 是否是卡通主题
/// 
/// context.primaryColor       // 获取主题主色
/// context.backgroundColor    // 获取背景色
/// context.cardColor          // 获取卡片背景色
/// context.cardDecoration     // 获取卡片装饰
/// context.primaryTextColor   // 获取主文字颜色
/// context.secondaryTextColor // 获取次要文字颜色
/// context.borderColor        // 获取边框颜色
/// context.radiusSmall        // 获取小圆角
/// context.radiusMedium       // 获取中圆角
/// context.radiusLarge        // 获取大圆角
/// ```
extension ThemeExtension on BuildContext {
  // ========== 主题类型判断 ==========
  
  /// 获取主题提供者
  ThemeProvider get _themeProvider => read<ThemeProvider>();
  
  /// 当前主题类型
  AppThemeType get themeType => _themeProvider.currentTheme;
  
  /// 是否是玻璃主题
  bool get isGlassTheme => _themeProvider.isGlassTheme;
  
  /// 是否是极简主题
  bool get isMinimalTheme => _themeProvider.isMinimalTheme;
  
  /// 是否是暖夜主题
  bool get isWarmNightTheme => _themeProvider.isWarmNightTheme;

  /// 是否是少女粉主题
  bool get isGirlishTheme => _themeProvider.isGirlishTheme;

  /// 是否是卡通主题
  bool get isCartoonTheme => !isGlassTheme && !isMinimalTheme && !isWarmNightTheme && !isGirlishTheme;
  /// 主题主色
  Color get primaryColor {
    if (isGlassTheme) return GlassTheme.primaryColor;
    if (isMinimalTheme) return MinimalTheme.primaryColor;
    if (isWarmNightTheme) return WarmNightTheme.primaryColor;
    if (isGirlishTheme) return GirlishTheme.primaryColor;
    return AppTheme.primaryColor;
  }

  /// 主题次色
  Color get secondaryColor {
    if (isGlassTheme) return GlassTheme.secondaryColor;
    if (isMinimalTheme) return MinimalTheme.secondaryColor;
    if (isWarmNightTheme) return WarmNightTheme.secondaryColor;
    if (isGirlishTheme) return GirlishTheme.secondaryColor;
    return AppTheme.secondaryColor;
  }

  /// 强调色
  Color get accentColor {
    if (isGlassTheme) return GlassTheme.accentColor;
    if (isMinimalTheme) return MinimalTheme.accentColor;
    if (isWarmNightTheme) return WarmNightTheme.accentColor;
    if (isGirlishTheme) return GirlishTheme.accentColor;
    return AppTheme.pinkAccent;
  }

  /// 背景色
  Color get backgroundColor {
    if (isGlassTheme) return Colors.transparent;
    if (isMinimalTheme) return MinimalTheme.background;
    if (isWarmNightTheme) return WarmNightTheme.background;
    if (isGirlishTheme) return GirlishTheme.background;
    return AppTheme.lightBackground;
  }

  /// 表面色（卡片背景等）
  Color get surfaceColor {
    if (isGlassTheme) return GlassTheme.glassWhite20;
    if (isMinimalTheme) return MinimalTheme.surface;
    if (isWarmNightTheme) return WarmNightTheme.surface;
    if (isGirlishTheme) return GirlishTheme.surface;
    return Colors.white;
  }

  /// 卡片背景色
  Color get cardColor {
    if (isGlassTheme) return GlassTheme.glassWhite10;
    if (isMinimalTheme) return MinimalTheme.card;
    if (isWarmNightTheme) return WarmNightTheme.card;
    if (isGirlishTheme) return GirlishTheme.card;
    return Colors.white;
  }

  /// 主文字颜色
  Color get primaryTextColor {
    if (isGlassTheme) return Colors.white;
    if (isMinimalTheme) return MinimalTheme.textPrimary;
    if (isWarmNightTheme) return WarmNightTheme.textPrimary;
    if (isGirlishTheme) return GirlishTheme.textPrimary;
    return AppTheme.lightOnBackground;
  }

  /// 次要文字颜色
  Color get secondaryTextColor {
    if (isGlassTheme) return GlassTheme.textSecondary;
    if (isMinimalTheme) return MinimalTheme.textSecondary;
    if (isWarmNightTheme) return WarmNightTheme.textSecondary;
    if (isGirlishTheme) return GirlishTheme.textSecondary;
    return AppTheme.lightOnSurface;
  }

  /// 第三级文字颜色
  Color get tertiaryTextColor {
    if (isGlassTheme) return GlassTheme.textTertiary;
    if (isMinimalTheme) return MinimalTheme.textTertiary;
    if (isWarmNightTheme) return WarmNightTheme.textTertiary;
    if (isGirlishTheme) return GirlishTheme.textTertiary;
    return AppTheme.lightOnBackground.withOpacity(0.7);
  }

  /// 边框颜色
  Color get borderColor {
    if (isGlassTheme) return GlassTheme.borderLight;
    if (isMinimalTheme) return MinimalTheme.borderLight;
    if (isWarmNightTheme) return WarmNightTheme.borderMedium;
    if (isGirlishTheme) return GirlishTheme.borderLight;
    return AppTheme.primaryColor.withOpacity(0.3);
  }

  /// 收入颜色（绿色）
  Color get incomeColor {
    if (isGlassTheme) return GlassTheme.incomeColor;
    if (isMinimalTheme) return MinimalTheme.incomeColor;
    if (isWarmNightTheme) return WarmNightTheme.incomeColor;
    if (isGirlishTheme) return GirlishTheme.incomeColor;
    return const Color(0xFF00B894);
  }

  /// 支出颜色（红色）
  Color get expenseColor {
    if (isGlassTheme) return GlassTheme.expenseColor;
    if (isMinimalTheme) return MinimalTheme.expenseColor;
    if (isWarmNightTheme) return WarmNightTheme.expenseColor;
    if (isGirlishTheme) return GirlishTheme.expenseColor;
    return const Color(0xFFFF6B6B);
  }

  /// 趋势图 - 收入柱颜色（主题专属）
  Color get barIncomeColor {
    if (isGlassTheme) return const Color(0xFF00E5FF);   // 霓虹青
    if (isMinimalTheme) return const Color(0xFF10B981); // 翠绿
    if (isWarmNightTheme) return const Color(0xFFF59E0B); // 琥珀
    if (isGirlishTheme) return const Color(0xFF10B981);   // 薄荷绿
    return const Color(0xFF00B894); // 卡通: 青绿
  }

  /// 趋势图 - 支出柱颜色（主题专属）
  Color get barExpenseColor {
    if (isGlassTheme) return const Color(0xFFFF4081);   // 霓虹粉
    if (isMinimalTheme) return const Color(0xFF64748B); // 板岩灰
    if (isWarmNightTheme) return const Color(0xFFF43F5E); // 玫瑰红
    if (isGirlishTheme) return const Color(0xFFEC4899);   // 深粉
    return const Color(0xFFFF6B6B); // 卡通: 珊瑚红
  }

  // ========== 圆角获取 ==========

  /// 小圆角
  double get radiusSmall {
    if (isGlassTheme) return GlassTheme.radiusSmall;
    if (isMinimalTheme) return MinimalTheme.radiusSmall;
    if (isWarmNightTheme) return WarmNightTheme.radiusSmall;
    if (isGirlishTheme) return GirlishTheme.radiusSmall;
    return 8.0;
  }

  /// 中圆角
  double get radiusMedium {
    if (isGlassTheme) return GlassTheme.radiusMedium;
    if (isMinimalTheme) return MinimalTheme.radiusMedium;
    if (isWarmNightTheme) return WarmNightTheme.radiusMedium;
    if (isGirlishTheme) return GirlishTheme.radiusMedium;
    return 12.0;
  }

  /// 大圆角
  double get radiusLarge {
    if (isGlassTheme) return GlassTheme.radiusLarge;
    if (isMinimalTheme) return MinimalTheme.radiusLarge;
    if (isWarmNightTheme) return WarmNightTheme.radiusLarge;
    if (isGirlishTheme) return GirlishTheme.radiusLarge;
    return 24.0;
  }

  /// 超大圆角
  double get radiusXLarge {
    if (isGlassTheme) return GlassTheme.radiusXLarge;
    if (isMinimalTheme) return MinimalTheme.radiusXLarge;
    if (isWarmNightTheme) return WarmNightTheme.radiusXLarge;
    if (isGirlishTheme) return GirlishTheme.radiusXLarge;
    return 28.0;
  }

  // ========== 装饰获取 ==========

  /// 获取卡片装饰
  /// 
  /// [customColor] - 自定义颜色（可选）
  /// [hasShadow] - 是否有阴影（默认true）
  BoxDecoration getCardDecoration({Color? customColor, bool hasShadow = true}) {
    if (isGlassTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [GlassTheme.glassWhite20, GlassTheme.glassWhite10],
        ),
        borderRadius: BorderRadius.circular(GlassTheme.radiusLarge),
        border: Border.all(color: GlassTheme.borderLight, width: 1),
        boxShadow: hasShadow ? [
          BoxShadow(
            color: (customColor ?? GlassTheme.primaryColor).withAlpha(20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ] : null,
      );
    }
    
    if (isMinimalTheme) {
      return BoxDecoration(
        color: MinimalTheme.card,
        borderRadius: BorderRadius.circular(MinimalTheme.radiusMedium),
        border: Border.all(color: MinimalTheme.borderLight, width: 1),
      );
    }

    if (isWarmNightTheme) {
      return BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WarmNightTheme.cardHighlight, WarmNightTheme.card],
        ),
        borderRadius: BorderRadius.circular(WarmNightTheme.radiusMedium),
        border: Border.all(color: WarmNightTheme.borderMedium, width: 1),
        boxShadow: hasShadow
            ? [
                BoxShadow(
                  color: (customColor ?? WarmNightTheme.primaryColor)
                      .withOpacity(0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      );
    }

    if (isGirlishTheme) {
      return BoxDecoration(
        color: GirlishTheme.card,
        borderRadius: BorderRadius.circular(GirlishTheme.radiusMedium),
        border: Border.all(color: GirlishTheme.borderLight, width: 1),
        boxShadow: hasShadow ? GirlishTheme.shadowSmall : null,
      );
    }

    // 卡通主题
    final color = customColor ?? AppTheme.primaryColor;
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withOpacity(0.3), width: 2),
      boxShadow: hasShadow ? [
        BoxShadow(
          color: color.withOpacity(0.15),
          blurRadius: 8,
          offset: const Offset(0, 4),
        ),
      ] : null,
    );
  }
  
  /// 获取选中状态装饰
  BoxDecoration getSelectedDecoration({Color? customColor}) {
    if (isGlassTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (customColor ?? GlassTheme.primaryColor).withAlpha(60),
            (customColor ?? GlassTheme.primaryColor).withAlpha(30),
          ],
        ),
        borderRadius: BorderRadius.circular(GlassTheme.radiusMedium),
        border: Border.all(
          color: (customColor ?? GlassTheme.primaryColor).withAlpha(100),
        ),
      );
    }
    
    if (isMinimalTheme) {
      return BoxDecoration(
        color: MinimalTheme.gray100,
        borderRadius: BorderRadius.circular(MinimalTheme.radiusMedium),
        border: Border.all(color: MinimalTheme.accentColor, width: 1.5),
      );
    }

    if (isWarmNightTheme) {
      final color = customColor ?? WarmNightTheme.primaryColor;
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.18), color.withOpacity(0.08)],
        ),
        borderRadius: BorderRadius.circular(WarmNightTheme.radiusMedium),
        border: Border.all(color: color.withOpacity(0.55), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );
    }

    if (isGirlishTheme) {
      final color = customColor ?? GirlishTheme.primaryColor;
      return BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(GirlishTheme.radiusMedium),
        border: Border.all(color: color.withOpacity(0.45), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      );
    }

    // 卡通主题
    final color = customColor ?? AppTheme.primaryColor;
    return BoxDecoration(
      color: color.withOpacity(0.15),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withOpacity(0.5), width: 2),
    );
  }
  
  /// 获取输入框装饰
  BoxDecoration getInputDecoration() {
    if (isGlassTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [GlassTheme.glassWhite30, GlassTheme.glassWhite10],
        ),
        borderRadius: BorderRadius.circular(GlassTheme.radiusXLarge),
        border: Border.all(color: GlassTheme.borderLight, width: 1),
      );
    }
    
    if (isMinimalTheme) {
      return BoxDecoration(
        color: MinimalTheme.gray50,
        borderRadius: BorderRadius.circular(MinimalTheme.radiusSmall),
        border: Border.all(color: MinimalTheme.borderMedium, width: 1),
      );
    }
    
    if (isWarmNightTheme) {
      return BoxDecoration(
        color: WarmNightTheme.surface,
        borderRadius: BorderRadius.circular(WarmNightTheme.radiusMedium),
        border: Border.all(color: WarmNightTheme.borderMedium, width: 1),
      );
    }

    if (isGirlishTheme) {
      return BoxDecoration(
        color: GirlishTheme.card,
        borderRadius: BorderRadius.circular(GirlishTheme.radiusMedium),
        border: Border.all(color: GirlishTheme.borderLight, width: 1),
      );
    }

    // 卡通主题
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.grey.shade200, width: 1),
    );
  }

  BoxDecoration getIconContainerDecoration({Color? color, bool isCircle = false}) {
    if (isGlassTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (color ?? GlassTheme.primaryColor).withAlpha(60),
            (color ?? GlassTheme.primaryColor).withAlpha(30),
          ],
        ),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(GlassTheme.radiusSmall),
        border: Border.all(color: (color ?? GlassTheme.primaryColor).withAlpha(80)),
      );
    }
    
    if (isMinimalTheme) {
      return BoxDecoration(
        color: MinimalTheme.gray100,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(MinimalTheme.radiusSmall),
        border: Border.all(color: MinimalTheme.borderLight),
      );
    }

    if (isWarmNightTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (color ?? WarmNightTheme.primaryColor).withOpacity(0.25),
            (color ?? WarmNightTheme.primaryColor).withOpacity(0.12),
          ],
        ),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(WarmNightTheme.radiusSmall),
        border: Border.all(
            color: (color ?? WarmNightTheme.primaryColor).withOpacity(0.4)),
      );
    }

    if (isGirlishTheme) {
      return BoxDecoration(
        color: (color ?? GirlishTheme.primaryColor).withOpacity(0.12),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(GirlishTheme.radiusSmall),
        border: Border.all(
            color: (color ?? GirlishTheme.primaryColor).withOpacity(0.25)),
      );
    }

    // 卡通主题
    final baseColor = color ?? AppTheme.primaryColor;
    return BoxDecoration(
      color: baseColor.withOpacity(0.1),
      shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: isCircle ? null : BorderRadius.circular(12),
    );
  }
  
  /// 获取按钮装饰
  BoxDecoration getButtonDecoration({bool isPrimary = true, Color? color}) {
    if (isGlassTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isPrimary
              ? [GlassTheme.primaryColor, GlassTheme.secondaryColor]
              : [GlassTheme.glassWhite20, GlassTheme.glassWhite10],
        ),
        borderRadius: BorderRadius.circular(GlassTheme.radiusMedium),
        border: Border.all(color: GlassTheme.borderLight),
      );
    }
    
    if (isMinimalTheme) {
      return BoxDecoration(
        color: isPrimary ? MinimalTheme.primaryColor : Colors.transparent,
        borderRadius: BorderRadius.circular(MinimalTheme.radiusSmall),
        border: isPrimary
            ? null
            : Border.all(color: MinimalTheme.borderDark, width: 1),
      );
    }

    if (isWarmNightTheme) {
      final baseColor = color ?? WarmNightTheme.primaryColor;
      return BoxDecoration(
        gradient: isPrimary
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [WarmNightTheme.primaryColor, WarmNightTheme.primaryDark],
              )
            : null,
        color: isPrimary ? null : Colors.transparent,
        borderRadius: BorderRadius.circular(WarmNightTheme.radiusMedium),
        border: isPrimary
            ? null
            : Border.all(color: baseColor.withOpacity(0.5), width: 1.5),
      );
    }

    if (isGirlishTheme) {
      final baseColor = color ?? GirlishTheme.primaryColor;
      return BoxDecoration(
        gradient: isPrimary
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [GirlishTheme.primaryColor, GirlishTheme.primaryDark],
              )
            : null,
        color: isPrimary ? null : Colors.transparent,
        borderRadius: BorderRadius.circular(GirlishTheme.radiusMedium),
        border: isPrimary
            ? null
            : Border.all(color: baseColor.withOpacity(0.45), width: 1.5),
      );
    }

    // 卡通主题
    final baseColor = color ?? AppTheme.primaryColor;
    return BoxDecoration(
      color: isPrimary ? baseColor : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      border: isPrimary ? null : Border.all(color: baseColor, width: 2),
    );
  }
  
  // ========== 阴影获取 ==========
  
  /// 获取卡片阴影
  List<BoxShadow>? get cardShadow {
    if (isGlassTheme) {
      return [
        BoxShadow(
          color: GlassTheme.primaryColor.withAlpha(30),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: Colors.black.withAlpha(40),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ];
    }
    
    if (isMinimalTheme) {
      return null; // 极简主题无阴影
    }
    
    if (isWarmNightTheme) {
      return [
        BoxShadow(
          color: WarmNightTheme.primaryColor.withOpacity(0.18),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: Colors.black.withOpacity(0.45),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];
    }

    if (isGirlishTheme) {
      return GirlishTheme.shadowMedium;
    }

    // 卡通主题
    return [
      BoxShadow(
        color: AppTheme.primaryColor.withOpacity(0.15),
        blurRadius: 8,
        offset: const Offset(0, 4),
      ),
    ];
  }
  
  /// 获取小阴影
  List<BoxShadow>? get smallShadow {
    if (isGlassTheme) {
      return [
        BoxShadow(
          color: GlassTheme.primaryColor.withAlpha(20),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ];
    }
    
    if (isMinimalTheme) {
      return null;
    }
    
    if (isWarmNightTheme) {
      return [
        BoxShadow(
          color: WarmNightTheme.primaryColor.withOpacity(0.12),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ];
    }

    if (isGirlishTheme) {
      return GirlishTheme.shadowSmall;
    }

    // 卡通主题
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.1),
        blurRadius: 4,
        offset: const Offset(0, 2),
      ),
    ];
  }
  
  // ========== 文字样式获取 ==========
  
  /// 获取标题文字样式
  TextStyle get titleStyle {
    return TextStyle(
      fontSize: 20,
      fontWeight: (isMinimalTheme || isWarmNightTheme || isGirlishTheme)
          ? FontWeight.w600
          : FontWeight.bold,
      color: primaryTextColor,
    );
  }
  
  /// 获取副标题文字样式
  TextStyle get subtitleStyle {
    return TextStyle(
      fontSize: 16,
      fontWeight: (isMinimalTheme || isWarmNightTheme || isGirlishTheme)
          ? FontWeight.w500
          : FontWeight.w600,
      color: secondaryTextColor,
    );
  }
  
  /// 获取正文文字样式
  TextStyle get bodyStyle {
    return TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.normal,
      color: primaryTextColor,
      height: 1.5,
    );
  }
  
  /// 获取标签文字样式
  TextStyle get labelStyle {
    return TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: secondaryTextColor,
    );
  }
}

/// 主题类型枚举扩展
extension AppThemeTypeExtension on AppThemeType {
  /// 获取主题名称
  String get displayName {
    switch (this) {
      case AppThemeType.cartoon:
        return '卡通风格';
      case AppThemeType.glass:
        return '霓虹玻璃';
      case AppThemeType.minimal:
        return '极简风格';
      case AppThemeType.warmNight:
        return '暖夜';
      case AppThemeType.girlish:
        return '少女粉';
    }
  }
  
  /// 获取主题预览颜色
  List<Color> get previewColors {
    switch (this) {
      case AppThemeType.cartoon:
        return [
          AppTheme.primaryColor,
          AppTheme.secondaryColor,
          AppTheme.pinkAccent,
        ];
      case AppThemeType.glass:
        return [
          GlassTheme.primaryColor,
          GlassTheme.secondaryColor,
          GlassTheme.accentColor,
        ];
      case AppThemeType.minimal:
        return [
          MinimalTheme.accentColor,
          MinimalTheme.primaryColor,
          MinimalTheme.gray400,
        ];
      case AppThemeType.warmNight:
        return [
          WarmNightTheme.primaryColor,
          WarmNightTheme.primaryLight,
          WarmNightTheme.primaryDark,
        ];
      case AppThemeType.girlish:
        return [
          GirlishTheme.primaryColor,
          GirlishTheme.secondaryColor,
          GirlishTheme.accentColor,
        ];
    }
  }

  /// 主题描述文字
  String get description {
    switch (this) {
      case AppThemeType.cartoon:
        return '活泼可爱，色彩丰富';
      case AppThemeType.glass:
        return '霓虹玻璃，视觉更强';
      case AppThemeType.minimal:
        return '简洁克制，阅读清爽';
      case AppThemeType.warmNight:
        return '深沉暖夜，琥珀金调';
      case AppThemeType.girlish:
        return '樱花梦幻，少女心动';
    }
  }
}

/// 每主题饼图调色板
/// 供 data_screen 等异步场景使用（在 async gap 前捕获 themeType 后调用）
List<Color> getThemePiePalette(AppThemeType themeType, {required bool isIncome}) {
  switch (themeType) {
    case AppThemeType.glass:
      return isIncome
          ? const [Color(0xFF00E5FF), Color(0xFF40C4FF), Color(0xFF18FFFF), Color(0xFF448AFF), Color(0xFF00B0FF)]
          : const [Color(0xFFFF4081), Color(0xFFE040FB), Color(0xFF7C4DFF), Color(0xFFFF6E40), Color(0xFFFF6B9D)];
    case AppThemeType.minimal:
      return isIncome
          ? const [Color(0xFF10B981), Color(0xFF059669), Color(0xFF047857), Color(0xFF34D399), Color(0xFF6EE7B7)]
          : const [Color(0xFF64748B), Color(0xFF475569), Color(0xFF94A3B8), Color(0xFF334155), Color(0xFF1E293B)];
    case AppThemeType.warmNight:
      return isIncome
          ? const [Color(0xFFF59E0B), Color(0xFFFBBF24), Color(0xFFD97706), Color(0xFFB45309), Color(0xFFFCD34D)]
          : const [Color(0xFFF43F5E), Color(0xFFFB7185), Color(0xFFE11D48), Color(0xFFFF8C00), Color(0xFFFF6B35)];
    case AppThemeType.girlish:
      return isIncome
          ? const [Color(0xFF10B981), Color(0xFF34D399), Color(0xFF6EE7B7), Color(0xFF2DD4BF), Color(0xFF059669)]
          : const [Color(0xFFEC4899), Color(0xFFA78BFA), Color(0xFFF472B6), Color(0xFFFB7185), Color(0xFFC084FC)];
    case AppThemeType.cartoon:
      return isIncome
          ? const [Color(0xFF00B894), Color(0xFF00CEC9), Color(0xFF55EFC4), Color(0xFF81ECEC), Color(0xFF6C5CE7)]
          : const [Color(0xFFFF7675), Color(0xFFE17055), Color(0xFFFDCB6E), Color(0xFFFF6B6B), Color(0xFFA29BFE)];
  }
}
