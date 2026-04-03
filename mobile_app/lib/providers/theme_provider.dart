import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../theme/glass_theme.dart';
import '../theme/minimal_theme.dart';
import '../theme/warm_night_theme.dart';
import '../theme/girlish_theme.dart';

/// 主题类型枚举
enum AppThemeType {
  cartoon('卡通风格', 'cartoon'),
  glass('霓虹玻璃', 'glass'),
  minimal('极简风格', 'minimal'),
  warmNight('暖夜', 'warm_night'),
  girlish('少女粉', 'girlish');

  final String label;
  final String value;

  const AppThemeType(this.label, this.value);

  static AppThemeType fromValue(String value) {
    return AppThemeType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => AppThemeType.cartoon,
    );
  }
}

/// 字体风格枚举
enum AppFontStyle {
  system('系统默认', 'system'),
  zcoolKuaiLe('快乐圆润体', 'zcool_kuaile'),
  zcoolQingKe('手写黄油体', 'zcool_qingke'),
  maShanZheng('楷书清秀体', 'ma_shan_zheng'),
  zcoolXiaoWei('萌萌可爱体', 'zcool_xiao_wei'),
  zhiMangXing('星点装饰体', 'zhi_mang_xing');

  final String label;
  final String value;

  const AppFontStyle(this.label, this.value);

  static AppFontStyle fromValue(String value) {
    return AppFontStyle.values.firstWhere(
      (f) => f.value == value,
      orElse: () => AppFontStyle.system,
    );
  }
}

/// 主题管理器
class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'app_theme';
  static const String _fontKey = 'app_font';

  AppThemeType _currentTheme = AppThemeType.cartoon;
  AppFontStyle _currentFont = AppFontStyle.system;
  bool _isInitialized = false;

  AppThemeType get currentTheme => _currentTheme;
  AppFontStyle get currentFont => _currentFont;

  /// 是否已初始化
  bool get isInitialized => _isInitialized;

  /// 初始化主题（从存储加载）
  Future<void> initTheme() async {
    if (_isInitialized) return;
    
    final prefs = await SharedPreferences.getInstance();
    final themeValue = prefs.getString(_themeKey);
    if (themeValue != null) {
      _currentTheme = AppThemeType.fromValue(themeValue);
    }
    final fontValue = prefs.getString(_fontKey);
    if (fontValue != null) {
      _currentFont = AppFontStyle.fromValue(fontValue);
    }
    _isInitialized = true;
    notifyListeners();
  }

  /// 获取当前主题的标题
  String get currentThemeLabel => _currentTheme.label;

  /// 是否为玻璃主题
  bool get isGlassTheme => _currentTheme == AppThemeType.glass;

  /// 是否为极简主题
  bool get isMinimalTheme => _currentTheme == AppThemeType.minimal;

  /// 是否为暖夜主题
  bool get isWarmNightTheme => _currentTheme == AppThemeType.warmNight;

  /// 是否为少女粉主题
  bool get isGirlishTheme => _currentTheme == AppThemeType.girlish;

  /// 是否为暗色主题（glass 或 warmNight）
  bool get isDarkTheme =>
      _currentTheme == AppThemeType.glass ||
      _currentTheme == AppThemeType.warmNight;

  /// 将字体应用到 ThemeData
  ThemeData _applyFont(ThemeData base) {
    if (_currentFont == AppFontStyle.system) return base;
    final fontFamily = switch (_currentFont) {
      AppFontStyle.zcoolKuaiLe => 'ZCOOLKuaiLe',
      AppFontStyle.zcoolQingKe => 'ZCOOLQingKe',
      AppFontStyle.maShanZheng => 'MaShanZheng',
      AppFontStyle.zcoolXiaoWei => 'ZCOOLXiaoWei',
      AppFontStyle.zhiMangXing => 'ZhiMangXing',
      AppFontStyle.system => '',
    };
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: fontFamily),
    );
  }

  /// 获取浅色主题（用于MaterialApp的theme属性）
  ThemeData get lightTheme {
    final base = switch (_currentTheme) {
      AppThemeType.glass => GlassTheme.theme,
      AppThemeType.minimal => MinimalTheme.lightTheme,
      AppThemeType.warmNight => WarmNightTheme.theme,
      AppThemeType.girlish => GirlishTheme.theme,
      AppThemeType.cartoon => AppTheme.lightTheme,
    };
    return _applyFont(base);
  }

  /// 获取深色主题（用于MaterialApp的darkTheme属性）
  ThemeData get darkTheme {
    final base = switch (_currentTheme) {
      AppThemeType.glass => GlassTheme.theme,
      AppThemeType.minimal => MinimalTheme.lightTheme,
      AppThemeType.warmNight => WarmNightTheme.theme,
      AppThemeType.girlish => GirlishTheme.theme,
      AppThemeType.cartoon => AppTheme.darkTheme,
    };
    return _applyFont(base);
  }

  /// 获取主题模式
  ThemeMode get themeMode {
    switch (_currentTheme) {
      case AppThemeType.glass:
      case AppThemeType.warmNight:
        return ThemeMode.dark;
      case AppThemeType.minimal:
      case AppThemeType.cartoon:
      case AppThemeType.girlish:
        return ThemeMode.light;
    }
  }

  /// 设置主题类型
  Future<void> setTheme(AppThemeType theme) async {
    if (_currentTheme == theme) return;
    _currentTheme = theme;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, theme.value);
    notifyListeners();
  }

  /// 设置字体风格
  Future<void> setFont(AppFontStyle font) async {
    if (_currentFont == font) return;
    _currentFont = font;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fontKey, font.value);
    notifyListeners();
  }
}

