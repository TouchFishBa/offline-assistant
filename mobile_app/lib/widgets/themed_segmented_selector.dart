import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/glass_theme.dart';
import '../theme/minimal_theme.dart';
import '../theme/theme_extension.dart';
import '../theme/warm_night_theme.dart';
import '../theme/girlish_theme.dart';

class ThemedSegmentedOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Color? color;
  final String? description;

  const ThemedSegmentedOption({
    required this.value,
    required this.label,
    this.icon,
    this.color,
    this.description,
  });
}

class ThemedSegmentedSelector<T> extends StatelessWidget {
  final T value;
  final List<ThemedSegmentedOption<T>> options;
  final ValueChanged<T> onChanged;

  const ThemedSegmentedSelector({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          Expanded(
            child: _SegmentedOptionTile<T>(
              option: options[i],
              selected: options[i].value == value,
              onTap: () => onChanged(options[i].value),
            ),
          ),
          if (i != options.length - 1)
            const SizedBox(width: AppTheme.spacingSmall),
        ],
      ],
    );
  }
}

class _SegmentedOptionTile<T> extends StatelessWidget {
  final ThemedSegmentedOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentedOptionTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = option.color ?? context.primaryColor;
    final decoration = _buildDecoration(context, accent);
    final titleColor = selected ? _selectedTextColor(context) : accent;
    final subtitleColor = selected
        ? _selectedSubtleTextColor(context)
        : context.secondaryTextColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.radiusLarge),
        child: Ink(
          decoration: decoration,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMedium,
              vertical: AppTheme.spacingMedium,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: selected
                        ? (context.isWarmNightTheme
                            ? accent.withOpacity(0.2)
                            : context.isGirlishTheme
                                ? accent.withOpacity(0.12)
                                : Colors.white.withOpacity(context.isMinimalTheme ? 0.18 : 0.16))
                        : accent.withOpacity(context.isMinimalTheme ? 0.08 : 0.14),
                    borderRadius: BorderRadius.circular(context.radiusMedium),
                  ),
                  child: Icon(
                    option.icon,
                    color: titleColor,
                    size: 20,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                Text(
                  option.label,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (option.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    option.description!,
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration _buildDecoration(BuildContext context, Color accent) {
    if (selected) {
      if (context.isGlassTheme) {
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withAlpha(170),
              GlassTheme.backgroundMid,
            ],
          ),
          borderRadius: BorderRadius.circular(context.radiusLarge),
          border: Border.all(color: accent.withAlpha(220), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: accent.withAlpha(70),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        );
      }

      if (context.isMinimalTheme) {
        return BoxDecoration(
          color: accent.withOpacity(0.08),
          borderRadius: BorderRadius.circular(context.radiusLarge),
          border: Border.all(color: accent.withOpacity(0.6), width: 1.2),
        );
      }

      if (context.isWarmNightTheme) {
        return BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2C2620), Color(0xFF24201A)],
          ),
          borderRadius: BorderRadius.circular(context.radiusLarge),
          border: Border.all(color: accent.withOpacity(0.72), width: 1.6),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.2),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        );
      }

      if (context.isGirlishTheme) {
        return BoxDecoration(
          color: accent.withOpacity(0.10),
          borderRadius: BorderRadius.circular(context.radiusLarge),
          border: Border.all(color: accent.withOpacity(0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        );
      }

      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withOpacity(0.95),
            accent.withOpacity(0.75),
          ],
        ),
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(color: accent.withOpacity(0.85), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      );
    }

    if (context.isGlassTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            GlassTheme.glassWhite20,
            GlassTheme.glassWhite10,
          ],
        ),
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(color: GlassTheme.borderLight),
      );
    }

    if (context.isMinimalTheme) {
      return BoxDecoration(
        color: MinimalTheme.gray50,
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(color: MinimalTheme.borderLight),
      );
    }

    if (context.isWarmNightTheme) {
      return BoxDecoration(
        color: WarmNightTheme.card,
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(color: WarmNightTheme.borderMedium),
      );
    }

    if (context.isGirlishTheme) {
      return BoxDecoration(
        color: GirlishTheme.card,
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(color: GirlishTheme.borderLight),
      );
    }

    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(context.radiusLarge),
      border: Border.all(color: accent.withOpacity(0.18)),
      boxShadow: AppTheme.shadowSmall,
    );
  }

  Color _selectedTextColor(BuildContext context) {
    if (context.isMinimalTheme) {
      return context.primaryTextColor;
    }
    if (context.isWarmNightTheme) {
      return WarmNightTheme.primaryColor;
    }
    if (context.isGirlishTheme) {
      return GirlishTheme.primaryColor;
    }
    return Colors.white;
  }

  Color _selectedSubtleTextColor(BuildContext context) {
    if (context.isMinimalTheme) {
      return context.secondaryTextColor;
    }
    if (context.isWarmNightTheme) {
      return WarmNightTheme.textSecondary;
    }
    if (context.isGirlishTheme) {
      return GirlishTheme.textSecondary;
    }
    return Colors.white.withOpacity(0.78);
  }
}
