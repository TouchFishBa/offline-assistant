import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass_theme.dart';
import '../../theme/girlish_theme.dart';
import '../../theme/minimal_theme.dart';
import '../../theme/theme_extension.dart';
import '../../theme/warm_night_theme.dart';
import '../../widgets/theme_wrapper.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ThemeWrapper(
      child: Scaffold(
        backgroundColor: (context.isGlassTheme ||
                context.isWarmNightTheme ||
                context.isGirlishTheme)
            ? Colors.transparent
            : context.backgroundColor,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context)),
              SliverToBoxAdapter(child: _buildSectionLabel(context, '主题风格')),
              SliverToBoxAdapter(child: _buildThemeSection(context)),
              SliverToBoxAdapter(child: _buildSectionLabel(context, '字体风格')),
              SliverToBoxAdapter(child: _buildFontSection(context)),
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: context.getIconContainerDecoration(),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: context.primaryColor,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            '主题与字体',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: context.secondaryTextColor,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  // ─── 主题区 ────────────────────────────────────────────────────────────────

  Widget _buildThemeSection(BuildContext context) {
    final currentTheme = context.watch<ThemeProvider>().currentTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            // 右侧只留 8px，让第4张卡片露出一角暗示可以右滑
            padding: const EdgeInsets.only(left: 20, right: 8),
            clipBehavior: Clip.none,
            itemCount: AppThemeType.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (ctx, index) {
              final themeType = AppThemeType.values[index];
              final isSelected = themeType == currentTheme;
              return _ThemeCard(themeType: themeType, isSelected: isSelected);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 22, top: 8),
          child: Row(
            children: [
              Icon(
                Icons.swipe_right_alt_rounded,
                size: 14,
                color: context.secondaryTextColor,
              ),
              const SizedBox(width: 4),
              Text(
                '左右滑动查看全部主题',
                style: TextStyle(
                  fontSize: 12,
                  color: context.secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── 字体区 ────────────────────────────────────────────────────────────────

  Widget _buildFontSection(BuildContext context) {
    final currentFont = context.watch<ThemeProvider>().currentFont;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: AppFontStyle.values.map((font) {
          final isSelected = font == currentFont;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _FontCard(font: font, isSelected: isSelected),
          );
        }).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 主题卡片
// ─────────────────────────────────────────────────────────────────────────────
class _ThemeCard extends StatelessWidget {
  final AppThemeType themeType;
  final bool isSelected;

  const _ThemeCard({required this.themeType, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final colors = themeType.previewColors;
    final accent = colors.first;

    return GestureDetector(
      onTap: () => context.read<ThemeProvider>().setTheme(themeType),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 120,
        decoration: BoxDecoration(
          color: _cardBg(themeType),
          gradient: _cardGradient(themeType),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? accent : accent.withOpacity(0.25),
            width: isSelected ? 2.2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accent.withOpacity(0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  )
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 三色点预览
              Row(
                children: colors
                    .map((c) => Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const Spacer(),
              Text(
                themeType.displayName,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _cardText(themeType),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                themeType.description,
                style: TextStyle(
                  fontSize: 10,
                  color: _cardText(themeType).withOpacity(0.65),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (isSelected) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: accent.withOpacity(0.5)),
                      ),
                      child: Text(
                        '当前',
                        style: TextStyle(
                          fontSize: 10,
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color? _cardBg(AppThemeType t) {
    switch (t) {
      case AppThemeType.glass:
        return null;
      case AppThemeType.minimal:
        return MinimalTheme.surface;
      case AppThemeType.warmNight:
        return null;
      case AppThemeType.girlish:
        return GirlishTheme.card;
      case AppThemeType.cartoon:
        return Colors.white;
    }
  }

  Gradient? _cardGradient(AppThemeType t) {
    switch (t) {
      case AppThemeType.glass:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A0533), Color(0xFF0D1B4B)],
        );
      case AppThemeType.warmNight:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WarmNightTheme.card, WarmNightTheme.cardHighlight],
        );
      default:
        return null;
    }
  }

  Color _cardText(AppThemeType t) {
    switch (t) {
      case AppThemeType.glass:
      case AppThemeType.warmNight:
        return Colors.white;
      case AppThemeType.girlish:
        return GirlishTheme.textPrimary;
      default:
        return AppTheme.lightOnBackground;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 字体卡片
// ─────────────────────────────────────────────────────────────────────────────
class _FontCard extends StatelessWidget {
  final AppFontStyle font;
  final bool isSelected;

  const _FontCard({required this.font, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final accent = context.primaryColor;

    return GestureDetector(
      onTap: () => context.read<ThemeProvider>().setFont(font),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: isSelected
            ? context.getSelectedDecoration()
            : context.getCardDecoration(hasShadow: false),
        child: Row(
          children: [
            // 字体名称
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    font.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? accent : context.primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // 样本文字：Latin 数字能体现字体差异
                  Text(
                    _sampleText(font),
                    style: _sampleStyle(font, context),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 16),
              )
            else
              Icon(Icons.radio_button_unchecked_rounded,
                  color: context.tertiaryTextColor, size: 24),
          ],
        ),
      ),
    );
  }

  String _sampleText(AppFontStyle f) {
    switch (f) {
      case AppFontStyle.system:
        return '¥1,234.56  记账小助手';
      case AppFontStyle.zcoolKuaiLe:
        return '¥1,234.56  快乐记账每一天';
      case AppFontStyle.zcoolQingKe:
        return '¥1,234.56  随手写下花费笔记';
      case AppFontStyle.maShanZheng:
        return '¥1,234.56  楷书端正工整有序';
      case AppFontStyle.zcoolXiaoWei:
        return '¥1,234.56  萌萌可爱少女心动';
      case AppFontStyle.zhiMangXing:
        return '¥1,234.56  星点独特装饰风格';
    }
  }

  TextStyle _sampleStyle(AppFontStyle f, BuildContext ctx) {
    final color = ctx.secondaryTextColor;
    const size = 13.0;
    if (f == AppFontStyle.system) {
      return TextStyle(fontSize: size, color: color);
    }
    final fontFamily = switch (f) {
      AppFontStyle.zcoolKuaiLe => 'ZCOOLKuaiLe',
      AppFontStyle.zcoolQingKe => 'ZCOOLQingKe',
      AppFontStyle.maShanZheng => 'MaShanZheng',
      AppFontStyle.zcoolXiaoWei => 'ZCOOLXiaoWei',
      AppFontStyle.zhiMangXing => 'ZhiMangXing',
      AppFontStyle.system => '',
    };
    return TextStyle(fontFamily: fontFamily, fontSize: size, color: color);
  }
}
