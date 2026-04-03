import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/glass_theme.dart';
import '../theme/minimal_theme.dart';
import '../theme/theme_extension.dart';
import '../theme/warm_night_theme.dart';
import '../theme/girlish_theme.dart';

Future<DateTime?> showThemedDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String title = '选择日期',
}) {
  return showDialog<DateTime>(
    context: context,
    barrierColor: Colors.black.withOpacity(0.45),
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ThemedDatePickerDialog(
        title: title,
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
      ),
    ),
  );
}

class ThemedDatePickerDialog extends StatefulWidget {
  final String title;
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime>? onConfirm;

  const ThemedDatePickerDialog({
    super.key,
    required this.title,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.onConfirm,
  });

  @override
  State<ThemedDatePickerDialog> createState() => _ThemedDatePickerDialogState();
}

class _ThemedDatePickerDialogState extends State<ThemedDatePickerDialog> {
  late DateTime _selectedDate;
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateUtils.dateOnly(widget.initialDate);
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.primaryColor;
    final surfaceDecoration = _buildSurfaceDecoration(context);
    final selectedGradient = _selectedGradient(context);

    return Container(
      decoration: surfaceDecoration,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: TextStyle(
                  color: context.secondaryTextColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                decoration: _buildHeaderDecoration(context, accent),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatSelectedDate(_selectedDate),
                      style: TextStyle(
                        color: context.isMinimalTheme
                            ? context.primaryTextColor
                            : context.isWarmNightTheme
                                ? WarmNightTheme.primaryColor
                                : context.isGirlishTheme
                                    ? GirlishTheme.textPrimary
                                    : Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatMonth(_displayedMonth),
                      style: TextStyle(
                        color: context.isMinimalTheme
                            ? context.secondaryTextColor
                            : context.isWarmNightTheme
                                ? WarmNightTheme.textSecondary
                                : context.isGirlishTheme
                                    ? GirlishTheme.textSecondary
                                    : Colors.white.withOpacity(0.8),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacingMedium),
              Row(
                children: [
                  _buildMonthControl(
                    context,
                    icon: Icons.chevron_left_rounded,
                    onTap: _canMoveMonth(-1) ? () => _moveMonth(-1) : null,
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        _formatMonth(_displayedMonth),
                        style: TextStyle(
                          color: context.primaryTextColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  _buildMonthControl(
                    context,
                    icon: Icons.chevron_right_rounded,
                    onTap: _canMoveMonth(1) ? () => _moveMonth(1) : null,
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMedium),
              CalendarDatePicker(
                initialDate: _selectedDate,
                firstDate: widget.firstDate,
                lastDate: widget.lastDate,
                currentDate: widget.initialDate,
                onDisplayedMonthChanged: (value) {
                  setState(() => _displayedMonth = DateTime(value.year, value.month));
                },
                onDateChanged: (value) {
                  setState(() {
                    _selectedDate = DateUtils.dateOnly(value);
                    _displayedMonth = DateTime(value.year, value.month);
                  });
                },
              ),
              const SizedBox(height: AppTheme.spacingMedium),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingMedium,
                  vertical: AppTheme.spacingSmall,
                ),
                decoration: BoxDecoration(
                  gradient: selectedGradient,
                  color: selectedGradient == null ? accent.withOpacity(0.08) : null,
                  borderRadius: BorderRadius.circular(context.radiusMedium),
                  border: Border.all(color: accent.withOpacity(0.18)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_available_rounded, color: accent, size: 18),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Expanded(
                      child: Text(
                        '已选择 ${_selectedDate.year}.${_selectedDate.month.toString().padLeft(2, '0')}.${_selectedDate.day.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          color: context.primaryTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacingLarge),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMedium),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        widget.onConfirm?.call(_selectedDate);
                        Navigator.of(context).pop(_selectedDate);
                      },
                      child: const Text('确定'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _buildSurfaceDecoration(BuildContext context) {
    if (context.isGlassTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            GlassTheme.backgroundMid,
            GlassTheme.backgroundStart,
          ],
        ),
        borderRadius: BorderRadius.circular(context.radiusXLarge),
        border: Border.all(color: GlassTheme.borderLight),
        boxShadow: [
          BoxShadow(
            color: GlassTheme.primaryColor.withAlpha(55),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.black.withAlpha(55),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      );
    }

    if (context.isMinimalTheme) {
      return BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(context.radiusXLarge),
        border: Border.all(color: context.borderColor),
      );
    }

    if (context.isWarmNightTheme) {
      return BoxDecoration(
        color: WarmNightTheme.card,
        borderRadius: BorderRadius.circular(context.radiusXLarge),
        border: Border.all(color: WarmNightTheme.borderMedium),
        boxShadow: [
          BoxShadow(
            color: WarmNightTheme.primaryColor.withOpacity(0.15),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      );
    }

    if (context.isGirlishTheme) {
      return BoxDecoration(
        color: GirlishTheme.card,
        borderRadius: BorderRadius.circular(context.radiusXLarge),
        border: Border.all(color: GirlishTheme.borderLight),
        boxShadow: GirlishTheme.shadowMedium,
      );
    }

    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(context.radiusXLarge),
      border: Border.all(color: context.primaryColor.withOpacity(0.12)),
      boxShadow: AppTheme.shadowLarge,
    );
  }

  BoxDecoration _buildHeaderDecoration(BuildContext context, Color accent) {
    if (context.isGlassTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            GlassTheme.primaryColor.withAlpha(185),
            GlassTheme.secondaryColor.withAlpha(145),
          ],
        ),
        borderRadius: BorderRadius.circular(context.radiusLarge),
      );
    }

    if (context.isMinimalTheme) {
      return BoxDecoration(
        color: MinimalTheme.gray100,
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(color: MinimalTheme.borderLight),
      );
    }

    if (context.isWarmNightTheme) {
      return BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3D2C0E), Color(0xFF5C3D0A)],
        ),
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(
          color: WarmNightTheme.primaryColor.withOpacity(0.5),
        ),
      );
    }

    if (context.isGirlishTheme) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            GirlishTheme.primaryColor.withOpacity(0.15),
            GirlishTheme.secondaryColor.withOpacity(0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(color: GirlishTheme.borderMedium),
      );
    }

    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accent.withOpacity(0.92),
          context.accentColor.withOpacity(0.85),
        ],
      ),
      borderRadius: BorderRadius.circular(context.radiusLarge),
    );
  }

  Gradient? _selectedGradient(BuildContext context) {
    if (context.isGlassTheme) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          GlassTheme.glassWhite20,
          GlassTheme.glassWhite10,
        ],
      );
    }

    return null;
  }

  Widget _buildMonthControl(
    BuildContext context, {
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: onTap == null
            ? context.borderColor.withOpacity(0.18)
            : context.primaryColor.withOpacity(context.isMinimalTheme ? 0.06 : 0.12),
        borderRadius: BorderRadius.circular(context.radiusMedium),
      ),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(
          icon,
          color: onTap == null ? context.tertiaryTextColor : context.primaryColor,
        ),
      ),
    );
  }

  bool _canMoveMonth(int delta) {
    final target = DateTime(_displayedMonth.year, _displayedMonth.month + delta);
    final targetStart = DateTime(target.year, target.month);
    final targetEnd = DateTime(target.year, target.month + 1, 0);

    if (targetEnd.isBefore(DateUtils.dateOnly(widget.firstDate))) {
      return false;
    }
    if (targetStart.isAfter(DateUtils.dateOnly(widget.lastDate))) {
      return false;
    }
    return true;
  }

  void _moveMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + delta);
      if (_selectedDate.year != _displayedMonth.year ||
          _selectedDate.month != _displayedMonth.month) {
        final fallbackDay = _selectedDate.day.clamp(
          1,
          DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month),
        );
        final moved = DateTime(
          _displayedMonth.year,
          _displayedMonth.month,
          fallbackDay,
        );
        if (!moved.isBefore(widget.firstDate) && !moved.isAfter(widget.lastDate)) {
          _selectedDate = DateUtils.dateOnly(moved);
        }
      }
    });
  }

  String _formatMonth(DateTime date) => '${date.year}年${date.month}月';

  String _formatSelectedDate(DateTime date) {
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return '${date.month}月${date.day}日 ${weekdays[date.weekday - 1]}';
  }
}
