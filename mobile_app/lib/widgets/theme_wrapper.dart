import 'package:flutter/material.dart';

import '../theme/glass_theme.dart';
import '../theme/theme_extension.dart';
import '../theme/warm_night_theme.dart';
import '../theme/girlish_theme.dart';

class ThemeWrapper extends StatelessWidget {
  final Widget child;
  final bool useGlassBackground;

  const ThemeWrapper({
    super.key,
    required this.child,
    this.useGlassBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    if (context.isGlassTheme && useGlassBackground) {
      return Container(
        decoration: const BoxDecoration(
          gradient: GlassTheme.backgroundGradient,
        ),
        child: child,
      );
    }

    if (context.isWarmNightTheme && useGlassBackground) {
      return Container(
        decoration: const BoxDecoration(
          gradient: WarmNightTheme.backgroundGradient,
        ),
        child: child,
      );
    }

    if (context.isGirlishTheme && useGlassBackground) {
      return Container(
        decoration: const BoxDecoration(
          gradient: GirlishTheme.backgroundGradient,
        ),
        child: child,
      );
    }

    return child;
  }
}
