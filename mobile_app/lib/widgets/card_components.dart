import 'package:flutter/material.dart';
import '../models/record.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../theme/theme_extension.dart';
import '../theme/app_theme.dart';
import '../theme/glass_theme.dart';
import '../theme/minimal_theme.dart';
import '../theme/warm_night_theme.dart';
import '../theme/girlish_theme.dart';

/// 通用卡片组件 - 支持所有主题
class AppCard extends StatelessWidget {
  final String? title;
  final Widget content;
  final DateTime? timestamp;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final double elevation;

  const AppCard({
    super.key,
    this.title,
    required this.content,
    this.timestamp,
    this.actions,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 20.0,
    this.padding = const EdgeInsets.all(16.0),
    this.margin = const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    this.onTap,
    this.elevation = 4.0,
  });

  @override
  Widget build(BuildContext context) {
    // 使用主题扩展获取装饰
    final decoration = context.getCardDecoration();

    return Container(
      margin: margin,
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // 标题区域
                if (title != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Text(
                      title!,
                      style: TextStyle(
                        fontWeight: context.isMinimalTheme ? FontWeight.w600 : FontWeight.bold,
                        color: context.primaryTextColor,
                        fontSize: 16,
                      ),
                    ),
                  ),
                // 内容区域
                content,
                // 时间戳和操作按钮
                if (timestamp != null || actions != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (timestamp != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 14,
                                color: context.tertiaryTextColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _formatTimestamp(timestamp!),
                                style: TextStyle(
                                  color: context.tertiaryTextColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          )
                        else
                          const SizedBox.shrink(),
                        if (actions != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: actions!,
                          )
                        else
                          const SizedBox.shrink(),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    // 统一使用完整时间格式：月-日 时:分
    final month = timestamp.month.toString().padLeft(2, '0');
    final day = timestamp.day.toString().padLeft(2, '0');
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$month-$day $hour:$minute';
  }
}

/// 笔记卡片组件 - 支持所有主题
class NoteCard extends StatelessWidget {
  final Record record;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const NoteCard({
    super.key,
    required this.record,
    this.onTap,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final tagColor = _getTagColor(record.rootTypeId, context);

    // 根据主题获取卡片背景色
    Color cardBgColor;
    if (context.isGlassTheme) {
      cardBgColor = Colors.transparent;
    } else if (context.isMinimalTheme) {
      cardBgColor = MinimalTheme.card;
    } else if (context.isWarmNightTheme) {
      cardBgColor = WarmNightTheme.card;
    } else if (context.isGirlishTheme) {
      cardBgColor = GirlishTheme.card;
    } else {
      // 卡通主题使用温暖的奶油色
      cardBgColor = const Color(0xFFFFF9E6);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: context.getCardDecoration(),
      child: Material(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(context.radiusMedium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(context.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 类型标签和计划时间 - 同一行显示
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 类型标签
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: tagColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: tagColor.withOpacity(0.4),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        record.rootTypeName,
                        style: TextStyle(
                          color: tagColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    // 显示计划时间 - 与 TODO 标签同一行，使用对比色
                    if (record.scheduledTime != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _getScheduledTimeColor(context).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _getScheduledTimeColor(context).withOpacity(0.6),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 12,
                              color: _getScheduledTimeColor(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatScheduledTime(record.scheduledTime!),
                              style: TextStyle(
                                fontSize: 11,
                                color: _getScheduledTimeColor(context),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                // 内容
                Text(
                  record.content,
                  style: TextStyle(
                    color: context.primaryTextColor,
                    height: 1.5,
                    fontSize: 14,
                  ),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                ),
                // 时间和操作按钮
                if (record.createdAt != null || onEdit != null || onDelete != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (record.createdAt != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 14,
                                color: context.tertiaryTextColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _formatTimestamp(record.createdAt!),
                                style: TextStyle(
                                  color: context.tertiaryTextColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          )
                        else
                          const SizedBox.shrink(),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (onEdit != null)
                              _buildActionButton(
                                icon: Icons.edit,
                                color: context.primaryColor,
                                onTap: onEdit,
                              ),
                            if (onDelete != null)
                              _buildActionButton(
                                icon: Icons.delete_outline,
                                color: context.expenseColor,
                                onTap: onDelete,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6.0),
          child: Icon(
            icon,
            size: 20,
            color: color,
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    // 统一使用完整时间格式：月-日 时:分
    final month = timestamp.month.toString().padLeft(2, '0');
    final day = timestamp.day.toString().padLeft(2, '0');
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$month-$day $hour:$minute';
  }

  String _formatScheduledTime(DateTime scheduled) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scheduledDate = DateTime(scheduled.year, scheduled.month, scheduled.day);
    final diffDays = scheduledDate.difference(today).inDays;
    
    final hour = scheduled.hour;
    final minute = scheduled.minute.toString().padLeft(2, '0');
    String timeStr;
    
    if (hour == 0) {
      timeStr = '凌晨 12:$minute';
    } else if (hour < 6) {
      timeStr = '凌晨$hour:$minute';
    } else if (hour < 12) {
      timeStr = '上午$hour:$minute';
    } else if (hour == 12) {
      timeStr = '中午 12:$minute';
    } else if (hour < 18) {
      timeStr = '下午${hour - 12}:$minute';
    } else {
      timeStr = '晚上${hour > 18 ? hour - 12 : hour}:$minute';
    }
    
    if (diffDays == 0) {
      return '今天$timeStr';
    } else if (diffDays == 1) {
      return '明天$timeStr';
    } else if (diffDays == 2) {
      return '后天$timeStr';
    } else if (diffDays > 2 && diffDays < 7) {
      final weekdays = ['一', '二', '三', '四', '五', '六', '日'];
      return '星期${weekdays[scheduled.weekday - 1]}$timeStr';
    } else {
      return '${scheduled.month}月${scheduled.day}日$timeStr';
    }
  }

  /// 获取计划时间的主题颜色 - 与 TODO 标签形成对比
  Color _getScheduledTimeColor(BuildContext context) {
    // 根据当前主题返回不同的颜色
    if (context.isGlassTheme) {
      return const Color(0xFFA78BFA);
    } else if (context.isMinimalTheme) {
      return const Color(0xFF525252);
    } else if (context.isWarmNightTheme) {
      return WarmNightTheme.secondaryLight; // amber-300
    } else if (context.isGirlishTheme) {
      return GirlishTheme.secondaryColor; // violet-400
    } else {
      return const Color(0xFF4A90E2);
    }
  }

  Color _getTagColor(String rootTypeId, [BuildContext? context]) {
    // 极简主题使用黑白灰配色
    if (context != null && context.isMinimalTheme) {
      switch (rootTypeId) {
        case '0': return const Color(0xFF262626);
        case '1': return const Color(0xFF000000);
        case '2': return const Color(0xFF404040);
        default:  return const Color(0xFF525252);
      }
    }

    // 暖夜主题使用金/绿/蓝暖色系
    if (context != null && context.isWarmNightTheme) {
      switch (rootTypeId) {
        case '0': return WarmNightTheme.expenseColor;  // 柔红
        case '1': return WarmNightTheme.incomeColor;   // 翠绿
        case '2': return const Color(0xFF60A5FA);      // 蓝-400
        default:  return WarmNightTheme.primaryColor;  // 琥珀
      }
    }

    // 少女粉主题使用粉/紫/绿柔和配色
    if (context != null && context.isGirlishTheme) {
      switch (rootTypeId) {
        case '0': return GirlishTheme.expenseColor;    // 玫瑰红
        case '1': return GirlishTheme.incomeColor;     // 翠绿
        case '2': return GirlishTheme.secondaryColor;  // 紫-400
        default:  return GirlishTheme.primaryColor;    // 粉
      }
    }

    // 其他主题（卡通、玻璃）使用彩色配色
    switch (rootTypeId) {
      case '0': return const Color(0xFFFF6B6B);
      case '1': return const Color(0xFF4ECDC4);
      case '2': return const Color(0xFF45B7D1);
      default:  return const Color(0xFF96CEB4);
    }
  }
}

/// 交易卡片组件 - 支持所有主题
class TransactionCard extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const TransactionCard({
    super.key,
    required this.transaction,
    this.category,
    this.onTap,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.amount >= 0;
    final amountColor = isIncome ? context.incomeColor : context.expenseColor;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: context.getCardDecoration(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(context.radiusMedium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(context.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // 分类图标
                Container(
                  width: 48,
                  height: 48,
                  decoration: context.getIconContainerDecoration(
                    color: category != null ? _hexToColor(category!.color) : amountColor,
                  ),
                  child: Center(
                    child: Icon(
                      _getCategoryIcon(category?.icon),
                      color: category != null ? _hexToColor(category!.color) : amountColor,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // 分类名称和备注
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category?.name ?? '未分类',
                        style: TextStyle(
                          fontWeight: context.isMinimalTheme ? FontWeight.w600 : FontWeight.bold,
                          color: context.primaryTextColor,
                          fontSize: 15,
                        ),
                      ),
                      if (transaction.note != null && transaction.note!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            transaction.note!,
                            style: TextStyle(
                              color: context.secondaryTextColor,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
                // 金额
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: amountColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: amountColor.withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    '${isIncome ? '+' : '-'}¥${transaction.amount.abs().toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: amountColor,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String? iconName) {
    switch (iconName) {
      case 'restaurant':
        return Icons.restaurant;
      case 'directions_car':
        return Icons.directions_car;
      case 'shopping_cart':
        return Icons.shopping_cart;
      case 'movie':
        return Icons.movie;
      case 'home':
        return Icons.home;
      case 'work':
        return Icons.work;
      case 'card_giftcard':
        return Icons.card_giftcard;
      default:
        return Icons.category;
    }
  }

  Color _hexToColor(String hex) {
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }
}
