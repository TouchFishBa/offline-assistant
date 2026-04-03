import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../theme/theme_extension.dart';
import 'data/data_screen.dart';
import 'home/home_screen.dart';
import 'ledger/ledger_screen.dart';
import 'notes/notes_screen.dart';

/// 主导航组件
///
/// 使用 IndexedStack 保持四个页面状态，
/// 同时把悬浮小记挂在整个导航层之上，这样不管当前在哪个 tab，
/// 唤醒后的 Flutter 悬浮窗都能显示。
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeProvider, AppProvider>(
      builder: (context, themeProvider, appProvider, child) {
        final themeKey = ValueKey(themeProvider.currentTheme);
        final pages = <Widget>[
          HomeScreen(key: themeKey),
          NotesScreen(key: themeKey),
          LedgerScreen(key: themeKey),
          DataScreen(key: themeKey),
        ];

        return Scaffold(
          body: IndexedStack(index: _currentIndex, children: pages),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: context.cardColor,
              border: context.isGlassTheme
                  ? Border(
                      top: BorderSide(color: context.borderColor, width: 1),
                    )
                  : null,
              boxShadow: context.cardShadow,
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    indicatorColor: Colors.transparent,
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.primaryTextColor,
                        );
                      }
                      return TextStyle(
                        fontSize: 12,
                        color: context.tertiaryTextColor,
                      );
                    }),
                  ),
                  child: NavigationBar(
                    selectedIndex: _currentIndex,
                    onDestinationSelected: (index) {
                      setState(() {
                        _currentIndex = index;
                      });
                    },
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    indicatorColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    destinations: [
                      _buildNavDestination(
                          0, Icons.home_outlined, Icons.home, '首页'),
                      _buildNavDestination(
                          1, Icons.note_outlined, Icons.note, '笔记'),
                      _buildNavDestination(
                        2,
                        Icons.account_balance_wallet_outlined,
                        Icons.account_balance_wallet,
                        '账本',
                      ),
                      _buildNavDestination(
                        3,
                        Icons.bar_chart_outlined,
                        Icons.bar_chart,
                        '数据',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  NavigationDestination _buildNavDestination(
    int index,
    IconData icon,
    IconData selectedIcon,
    String label,
  ) {
    final isSelected = index == _currentIndex;
    final color = isSelected
        ? (context.isGlassTheme
            ? context.primaryColor
            : _getCartoonColor(index))
        : context.tertiaryTextColor;

    return NavigationDestination(
      icon: _buildIcon(icon: icon, color: color, isSelected: false),
      selectedIcon: _buildIcon(
        icon: selectedIcon,
        color: context.isGlassTheme
            ? context.primaryColor
            : _getCartoonColor(index),
        isSelected: true,
      ),
      label: label,
    );
  }

  Widget _buildIcon({
    required IconData icon,
    required Color color,
    required bool isSelected,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: null,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: isSelected
              ? BoxDecoration(
                  gradient: context.isGlassTheme
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [color.withAlpha(60), color.withAlpha(30)],
                        )
                      : null,
                  color: context.isGlassTheme
                      ? null
                      : color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: context.isGlassTheme
                      ? Border.all(color: color.withAlpha(80))
                      : null,
                  boxShadow: context.isGlassTheme && isSelected
                      ? [
                          BoxShadow(
                            color: color.withAlpha(40),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                )
              : null,
          child: Center(
            child: Icon(icon, color: color, size: 24),
          ),
        ),
      ),
    );
  }

  Color _getCartoonColor(int index) {
    switch (index) {
      case 0:
        return AppTheme.primaryColor;
      case 1:
        return AppTheme.secondaryColor;
      case 2:
        return AppTheme.pinkAccent;
      case 3:
        return AppTheme.purpleAccent;
      default:
        return AppTheme.primaryColor;
    }
  }
}
