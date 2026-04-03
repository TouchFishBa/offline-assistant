import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/theme_extension.dart';
import '../../theme/glass_theme.dart';
import '../../theme/app_theme.dart';
import '../../theme/minimal_theme.dart';
import '../../theme/warm_night_theme.dart';
import '../../theme/girlish_theme.dart';
import '../../services/database_service.dart';
import '../../providers/app_provider.dart';
import '../../models/transaction.dart';
import '../../models/category.dart';
import '../../widgets/themed_date_picker_dialog.dart';

enum LedgerEntryFilterType { all, income, expense }

class LedgerSummary {
  final double income;
  final double expense;
  final double balance;
  final double todayExpense;

  const LedgerSummary({
    required this.income,
    required this.expense,
    required this.balance,
    required this.todayExpense,
  });
}

class LedgerSummaryLabels {
  final String primaryIncome;
  final String primaryExpense;
  final String balance;
  final String todayExpense;

  const LedgerSummaryLabels({
    required this.primaryIncome,
    required this.primaryExpense,
    required this.balance,
    required this.todayExpense,
  });
}

class LedgerFilterState {
  final LedgerEntryFilterType type;
  final Set<String> categoryIds;
  final DateTime? startDate;
  final DateTime? endDate;

  const LedgerFilterState({
    this.type = LedgerEntryFilterType.all,
    this.categoryIds = const {},
    this.startDate,
    this.endDate,
  });

  bool get hasCustomDateRange => startDate != null && endDate != null;

  bool get hasActiveFilters =>
      type != LedgerEntryFilterType.all ||
      categoryIds.isNotEmpty ||
      hasCustomDateRange;
}

List<Transaction> applyLedgerFilters(
  List<Transaction> transactions,
  LedgerFilterState filter,
) {
  return transactions.where((transaction) {
    if (filter.type == LedgerEntryFilterType.income && transaction.amount <= 0) {
      return false;
    }
    if (filter.type == LedgerEntryFilterType.expense &&
        transaction.amount >= 0) {
      return false;
    }
    if (filter.categoryIds.isNotEmpty &&
        !filter.categoryIds.contains(transaction.categoryId)) {
      return false;
    }
    if (filter.hasCustomDateRange) {
      final start = DateTime(
        filter.startDate!.year,
        filter.startDate!.month,
        filter.startDate!.day,
      );
      final end = DateTime(
        filter.endDate!.year,
        filter.endDate!.month,
        filter.endDate!.day,
        23,
        59,
        59,
        999,
      );
      if (transaction.createdAt.isBefore(start) ||
          transaction.createdAt.isAfter(end)) {
        return false;
      }
    }
    return true;
  }).toList();
}

LedgerSummary calculateLedgerSummary(
  List<Transaction> transactions, {
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final today = DateTime(reference.year, reference.month, reference.day);

  double income = 0;
  double expense = 0;
  double todayExpense = 0;

  for (final transaction in transactions) {
    if (transaction.amount > 0) {
      income += transaction.amount;
      continue;
    }

    if (transaction.amount < 0) {
      final expenseValue = transaction.amount.abs();
      expense += expenseValue;

      final transactionDate = DateTime(
        transaction.createdAt.year,
        transaction.createdAt.month,
        transaction.createdAt.day,
      );
      if (transactionDate == today) {
        todayExpense += expenseValue;
      }
    }
  }

  return LedgerSummary(
    income: income,
    expense: expense,
    balance: income - expense,
    todayExpense: todayExpense,
  );
}

LedgerSummaryLabels resolveLedgerSummaryLabels(LedgerFilterState filter) {
  if (filter.hasCustomDateRange) {
    return const LedgerSummaryLabels(
      primaryIncome: '区间收入',
      primaryExpense: '区间支出',
      balance: '区间结余',
      todayExpense: '今日支出',
    );
  }

  return const LedgerSummaryLabels(
    primaryIncome: '本月收入',
    primaryExpense: '本月支出',
    balance: '本月结余',
    todayExpense: '今日支出',
  );
}

String buildLedgerHeaderText(
  DateTime currentMonth,
  LedgerFilterState filter,
) {
  if (filter.hasCustomDateRange) {
    String formatDate(DateTime date) =>
        '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
    return '${formatDate(filter.startDate!)} - ${formatDate(filter.endDate!)}';
  }
  return '${currentMonth.year}年${currentMonth.month}月';
}

/// 账本页面 - 显示交易记录列表和月度汇总
class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<Transaction> _transactions = [];
  List<Transaction> _visibleTransactions = [];
  List<Category> _categories = [];
  bool _isLoading = true;
  DateTime _currentMonth = DateTime.now();
  LedgerFilterState _filterState = const LedgerFilterState();
  AppProvider? _appProvider;

  @override
  void initState() {
    super.initState();
    _loadData();

    // 监听数据刷新
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _appProvider = Provider.of<AppProvider>(context, listen: false);
      _appProvider?.addListener(_onDataRefresh);
    });
  }

  @override
  void dispose() {
    // 保存 provider 引用，避免在 dispose 中使用 context
    _appProvider?.removeListener(_onDataRefresh);
    super.dispose();
  }

  void _onDataRefresh() {
    if (mounted) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      // 从数据库读取记账记录
      final db = DatabaseService();
      // 根据当前选择的月份或筛选范围查询数据
      final List<Map<String, dynamic>> dbTransactions =
          _filterState.hasCustomDateRange
              ? await db.queryTransactions(limit: 1000)
              : await db.queryTransactions(
                  year: _currentMonth.year,
                  month: _currentMonth.month,
                  limit: 100,
                );

      // 从数据库读取分类
      final List<Map<String, dynamic>> dbCategories = await db.getAllCategories();

      // 转换为模型
      final transactions = dbTransactions.map((t) => Transaction.fromMap(t)).toList();
      final categories = dbCategories.map((c) => Category.fromMap(c)).toList();
      final visibleTransactions = applyLedgerFilters(transactions, _filterState);

      if (mounted) {
        setState(() {
          _transactions = transactions;
          _visibleTransactions = visibleTransactions;
          _categories = categories;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('加载数据失败: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// 计算顶部汇总
  LedgerSummary _calculateMonthlySummary() {
    return calculateLedgerSummary(_visibleTransactions);
  }

  /// 获取分类信息
  Category? _getCategory(String categoryId) {
    try {
      return _categories.firstWhere((c) => c.id == categoryId);
    } catch (e) {
      return null;
    }
  }

  /// 切换月份
  void _changeMonth(int delta) {
    if (_filterState.hasCustomDateRange) return;
    setState(() {
      _currentMonth = DateTime(
        _currentMonth.year,
        _currentMonth.month + delta,
        1,
      );
    });
    _loadData();
  }

  void _applyCurrentFilters() {
    if (!mounted) return;
    setState(() {
      _visibleTransactions = applyLedgerFilters(_transactions, _filterState);
    });
  }

  Future<void> _applyFilterState(LedgerFilterState nextState) async {
    setState(() {
      _filterState = nextState;
    });

    await _loadData();
    if (mounted && !nextState.hasCustomDateRange) {
      _applyCurrentFilters();
    }
  }

  Future<void> _resetFilters() async {
    await _applyFilterState(const LedgerFilterState());
  }

  /// 显示错误提示
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: context.expenseColor,
      ),
    );
  }

  /// 显示成功提示
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: context.incomeColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _calculateMonthlySummary();

    Widget content = Scaffold(
      backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme) ? Colors.transparent : context.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // 顶部标题栏
            _buildHeader(),

            // 月度汇总卡片
            _buildMonthlySummary(summary),

            // 交易记录列表
            Expanded(
              child: _isLoading
                  ? _buildLoadingState()
                  : _visibleTransactions.isEmpty
                      ? _buildEmptyState()
                      : _buildTransactionList(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showCreateTransactionDialog();
        },
        backgroundColor: context.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );

    if (context.isGlassTheme) {
      content = Container(
        decoration: const BoxDecoration(
          gradient: GlassTheme.backgroundGradient,
        ),
        child: content,
      );
    }

    return content;
  }

  /// 构建顶部标题栏
  Widget _buildHeader() {
    final isCustomDateRange = _filterState.hasCustomDateRange;
    final headerText = buildLedgerHeaderText(_currentMonth, _filterState);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 月份选择器
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: context.getCardDecoration(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isCustomDateRange) ...[
                  InkWell(
                    onTap: () => _changeMonth(-1),
                    borderRadius: BorderRadius.circular(12),
                    child: Icon(
                      Icons.chevron_left,
                      color: context.secondaryTextColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Text(
                  headerText,
                  style: TextStyle(
                    fontWeight: context.isMinimalTheme ? FontWeight.w600 : FontWeight.bold,
                    color: context.primaryTextColor,
                    fontSize: 16,
                  ),
                ),
                if (!isCustomDateRange) ...[
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: () => _changeMonth(1),
                    borderRadius: BorderRadius.circular(12),
                    child: Icon(
                      Icons.chevron_right,
                      color: context.secondaryTextColor,
                      size: 24,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 筛选按钮
          Container(
            decoration: context.getIconContainerDecoration(
              color: _filterState.hasActiveFilters
                  ? context.primaryColor
                  : context.secondaryColor,
            ),
            child: IconButton(
              onPressed: _showFilterSheet,
              icon: Icon(
                Icons.filter_list,
                color: _filterState.hasActiveFilters
                    ? context.primaryColor
                    : context.secondaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建月度汇总卡片
  Widget _buildMonthlySummary(LedgerSummary summary) {
    final labels = resolveLedgerSummaryLabels(_filterState);
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: context.isGlassTheme
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [GlassTheme.primaryColor.withAlpha(80), GlassTheme.secondaryColor.withAlpha(60)],
              )
            : context.isWarmNightTheme
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2C2620), Color(0xFF241E18)],
                  )
                : context.isGirlishTheme
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFFFFFF), Color(0xFFFFF5F8)],
                      )
                    : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [context.primaryColor, context.primaryColor.withOpacity(0.8)],
                  ),
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: context.isGlassTheme
            ? Border.all(color: GlassTheme.primaryLight.withAlpha(100))
            : context.isWarmNightTheme
                ? Border.all(color: WarmNightTheme.primaryColor.withOpacity(0.45), width: 1.5)
                : context.isGirlishTheme
                    ? Border.all(color: GirlishTheme.borderMedium)
                    : null,
        boxShadow: context.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildSummaryItem(
                  icon: Icons.south_west_rounded,
                  label: labels.primaryIncome,
                  amount: summary.income,
                  color: context.incomeColor,
                ),
              ),
              _buildSummaryDivider(),
              Expanded(
                child: _buildSummaryItem(
                  icon: Icons.north_east_rounded,
                  label: labels.primaryExpense,
                  amount: summary.expense,
                  color: context.expenseColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildSummaryItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: labels.balance,
                  amount: summary.balance,
                  color: summary.balance >= 0
                      ? context.incomeColor
                      : context.expenseColor,
                ),
              ),
              _buildSummaryDivider(),
              Expanded(
                child: _buildSummaryItem(
                  icon: Icons.today,
                  label: labels.todayExpense,
                  amount: summary.todayExpense,
                  color: context.expenseColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryDivider() {
    return Container(
      width: 1,
      height: 48,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.isWarmNightTheme
            ? WarmNightTheme.primaryColor.withOpacity(0.25)
            : context.isGirlishTheme
                ? GirlishTheme.primaryColor.withOpacity(0.3)
                : context.isGlassTheme
                    ? Colors.white.withOpacity(0.3)
                    : Colors.white.withOpacity(0.5),
      ),
    );
  }

  /// 构建汇总项
  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required double amount,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: context.isGlassTheme
                    ? GlassTheme.textSecondary
                    : context.isGirlishTheme
                        ? GirlishTheme.textSecondary
                        : Colors.white.withOpacity(0.9),
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '¥${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 18,
          ),
        ),
      ],
    );
  }

  /// 构建交易记录列表 - 按日期分组显示
  Widget _buildTransactionList() {
    // 按日期分组
    final Map<String, List<Transaction>> groupedTransactions = {};
    
    for (var transaction in _visibleTransactions) {
      final dateKey = '${transaction.createdAt.month}-${transaction.createdAt.day}';
      if (!groupedTransactions.containsKey(dateKey)) {
        groupedTransactions[dateKey] = [];
      }
      groupedTransactions[dateKey]!.add(transaction);
    }
    
    // 按日期排序（从晚到早，最新的在上方）
    final sortedDates = groupedTransactions.keys.toList()
      ..sort((a, b) {
        final partsA = a.split('-');
        final partsB = b.split('-');
        final dayA = int.parse(partsA[1]);
        final dayB = int.parse(partsB[1]);
        return dayB.compareTo(dayA); // 降序排序
      });

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        final dateKey = sortedDates[index];
        final dateTransactions = groupedTransactions[dateKey]!;
        final day = int.parse(dateKey.split('-')[1]);
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 日期标签
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Text(
                '$day 日',
                style: TextStyle(
                  color: context.primaryTextColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            // 该日期的所有交易
            ...dateTransactions.map((transaction) {
              final category = _getCategory(transaction.categoryId);
              if (context.isGlassTheme) {
                return _buildGlassTransactionCard(transaction, category);
              }
              return _buildTransactionCard(transaction, category);
            }),
          ],
        );
      },
    );
  }

  /// 构建交易卡片（普通主题）
  Widget _buildTransactionCard(Transaction transaction, Category? category) {
    final isIncome = transaction.amount > 0;
    final amountColor = isIncome ? context.incomeColor : context.expenseColor;
    final categoryIcon = _getCategoryIcon(category?.icon);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: context.getCardDecoration(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(context.radiusMedium),
        child: InkWell(
          onTap: () {},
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
                    color: amountColor,
                  ),
                  child: Center(
                    child: Icon(
                      categoryIcon,
                      color: amountColor,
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
                      // 显示时间 - 统一格式：MM-DD HH:mm
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 12,
                              color: context.secondaryTextColor.withOpacity(0.6),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatTransactionTime(transaction.createdAt),
                              style: TextStyle(
                                color: context.secondaryTextColor.withOpacity(0.8),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // 金额和操作按钮
                Row(
                  children: [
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
                        '¥${transaction.amount.abs().toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: amountColor,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 编辑按钮
                    IconButton(
                      icon: Icon(
                        Icons.edit_outlined,
                        color: context.primaryColor,
                        size: 20,
                      ),
                      onPressed: () => _showEditTransactionDialog(transaction, category),
                    ),
                    // 删除按钮
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: context.expenseColor,
                        size: 20,
                      ),
                      onPressed: () => _showDeleteConfirmation(transaction),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 构建玻璃主题交易卡片
  Widget _buildGlassTransactionCard(Transaction transaction, Category? category) {
    final isIncome = transaction.amount > 0;
    final color = isIncome ? context.incomeColor : context.expenseColor;
    final categoryIcon = _getCategoryIcon(category?.icon);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [GlassTheme.glassWhite20, GlassTheme.glassWhite10],
        ),
        borderRadius: BorderRadius.circular(GlassTheme.radiusLarge),
        border: Border.all(color: GlassTheme.borderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(20),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(GlassTheme.radiusLarge),
        child: InkWell(
          onTap: () {},
          borderRadius: BorderRadius.circular(GlassTheme.radiusLarge),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // 分类图标
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [color.withAlpha(60), color.withAlpha(30)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withAlpha(80)),
                  ),
                  child: Icon(
                    categoryIcon,
                    color: color,
                  ),
                ),
                const SizedBox(width: 16),
                // 内容
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category?.name ?? '未知分类',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (transaction.note?.isNotEmpty == true)
                        Text(
                          transaction.note!,
                          style: TextStyle(
                            color: GlassTheme.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      // 显示时间 - 统一格式：MM-DD HH:mm
                      Text(
                        _formatTransactionTime(transaction.createdAt),
                        style: TextStyle(
                          color: GlassTheme.textTertiary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                // 金额和操作按钮
                Row(
                  children: [
                    Text(
                      '¥${transaction.amount.abs().toStringAsFixed(2)}',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 编辑按钮
                    IconButton(
                      icon: Icon(
                        Icons.edit_outlined,
                        color: context.isGlassTheme || context.isWarmNightTheme
                            ? Colors.white70
                            : context.secondaryTextColor,
                        size: 20,
                      ),
                      onPressed: () => _showEditTransactionDialog(transaction, category),
                    ),
                    // 删除按钮
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: context.expenseColor,
                        size: 20,
                      ),
                      onPressed: () => _showDeleteConfirmation(transaction),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 获取分类图标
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

  /// 颜色转换
  Color _hexToColor(String hex) {
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  /// 格式化交易时间 - 只显示时间：HH:mm
  String _formatTransactionTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatDateLabel(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year.$month.$day';
  }

  Future<DateTime?> _pickFilterDate({
    required DateTime? initialDate,
  }) async {
    final now = DateTime.now();
    return showThemedDatePicker(
      context: context,
      title: '选择筛选日期',
      initialDate: initialDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
  }

  Future<void> _showFilterSheet() async {
    LedgerEntryFilterType tempType = _filterState.type;
    final tempCategoryIds = <String>{..._filterState.categoryIds};
    DateTime? tempStartDate = _filterState.startDate;
    DateTime? tempEndDate = _filterState.endDate;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            Future<void> pickDate({required bool isStart}) async {
              final selected = await _pickFilterDate(
                initialDate: isStart ? tempStartDate : tempEndDate,
              );
              if (selected == null) return;
              setSheetState(() {
                if (isStart) {
                  tempStartDate = selected;
                } else {
                  tempEndDate = selected;
                }
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
                top: 32,
              ),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: context.isGlassTheme
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              GlassTheme.backgroundMid,
                              GlassTheme.backgroundStart,
                            ],
                          )
                        : null,
                    color: context.isGlassTheme ? null : context.backgroundColor,
                    borderRadius: BorderRadius.circular(context.radiusLarge),
                    border: context.isGlassTheme
                        ? Border.all(color: GlassTheme.borderLight)
                        : null,
                    boxShadow: context.cardShadow,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '筛选账本',
                          style: TextStyle(
                            color: context.primaryTextColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          '收支类型',
                          style: TextStyle(
                            color: context.primaryTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _buildFilterChip(
                              label: '全部',
                              selected: tempType == LedgerEntryFilterType.all,
                              color: context.primaryColor,
                              onTap: () => setSheetState(() {
                                tempType = LedgerEntryFilterType.all;
                              }),
                            ),
                            _buildFilterChip(
                              label: '收入',
                              selected:
                                  tempType == LedgerEntryFilterType.income,
                              color: context.incomeColor,
                              onTap: () => setSheetState(() {
                                tempType = LedgerEntryFilterType.income;
                              }),
                            ),
                            _buildFilterChip(
                              label: '支出',
                              selected:
                                  tempType == LedgerEntryFilterType.expense,
                              color: context.expenseColor,
                              onTap: () => setSheetState(() {
                                tempType = LedgerEntryFilterType.expense;
                              }),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          '分类',
                          style: TextStyle(
                            color: context.primaryTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: _categories.map((category) {
                            final selected =
                                tempCategoryIds.contains(category.id);
                            final color = _hexToColor(category.color);
                            return _buildFilterChip(
                              label: category.name,
                              selected: selected,
                              color: color,
                              onTap: () => setSheetState(() {
                                if (selected) {
                                  tempCategoryIds.remove(category.id);
                                } else {
                                  tempCategoryIds.add(category.id);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          '时间范围',
                          style: TextStyle(
                            color: context.primaryTextColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDateButton(
                                label: tempStartDate == null
                                    ? '开始日期'
                                    : _formatDateLabel(tempStartDate!),
                                onTap: () => pickDate(isStart: true),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildDateButton(
                                label: tempEndDate == null
                                    ? '结束日期'
                                    : _formatDateLabel(tempEndDate!),
                                onTap: () => pickDate(isStart: false),
                              ),
                            ),
                          ],
                        ),
                        if (tempStartDate != null || tempEndDate != null) ...[
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () => setSheetState(() {
                              tempStartDate = null;
                              tempEndDate = null;
                            }),
                            child: const Text('清空日期'),
                          ),
                        ],
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.of(sheetContext).pop();
                                  _resetFilters();
                                },
                                child: const Text('重置'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  if ((tempStartDate == null) !=
                                      (tempEndDate == null)) {
                                    _showErrorSnackBar(
                                      '开始日期和结束日期需要同时选择',
                                    );
                                    return;
                                  }
                                  if (tempStartDate != null &&
                                      tempEndDate != null &&
                                      tempStartDate!.isAfter(tempEndDate!)) {
                                    _showErrorSnackBar(
                                      '开始日期不能晚于结束日期',
                                    );
                                    return;
                                  }

                                  Navigator.of(sheetContext).pop();
                                  _applyFilterState(
                                    LedgerFilterState(
                                      type: tempType,
                                      categoryIds: tempCategoryIds,
                                      startDate: tempStartDate,
                                      endDate: tempEndDate,
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: context.primaryColor,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('应用筛选'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDateButton({
    required String label,
    required VoidCallback onTap,
  }) {
    final accent = context.isGlassTheme
        ? GlassTheme.secondaryColor
        : context.primaryColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.radiusLarge),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            gradient: context.isGlassTheme
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      GlassTheme.glassWhite20,
                      GlassTheme.glassWhite10,
                    ],
                  )
                : null,
            color: context.isGlassTheme
                ? null
                : (context.isMinimalTheme
                    ? MinimalTheme.gray50
                    : Colors.white),
            borderRadius: BorderRadius.circular(context.radiusLarge),
            border: Border.all(
              color: accent.withOpacity(context.isMinimalTheme ? 0.28 : 0.2),
            ),
            boxShadow: context.isGlassTheme ? null : context.smallShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withOpacity(context.isMinimalTheme ? 0.08 : 0.14),
                  borderRadius: BorderRadius.circular(context.radiusMedium),
                ),
                child: Icon(
                  Icons.event_rounded,
                  size: 18,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.tertiaryTextColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.15) : context.backgroundColor,
          borderRadius: BorderRadius.circular(context.radiusMedium),
          border: Border.all(
            color: selected ? color : context.borderColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : context.primaryTextColor,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  /// 显示编辑交易对话框
  void _showEditTransactionDialog(Transaction transaction, Category? currentCategory) {
    showDialog(
      context: context,
      builder: (context) => EditTransactionDialog(
        transaction: transaction,
        categories: _categories,
        currentCategory: currentCategory,
        onSuccess: () {
          _showSuccessSnackBar('交易记录已更新');
          _loadData();
          // 通知其他模块数据已更新（跨模块同步）
          _appProvider?.notifyDataChanged();
        },
        onError: (message) => _showErrorSnackBar(message),
      ),
    );
  }

  /// 显示新建交易对话框
  void _showCreateTransactionDialog() {
    showDialog(
      context: context,
      builder: (context) => EditTransactionDialog(
        categories: _categories,
        onSuccess: () {
          _showSuccessSnackBar('交易记录已添加');
          _loadData();
          _appProvider?.notifyDataChanged();
        },
        onError: (message) => _showErrorSnackBar(message),
      ),
    );
  }

  /// 显示删除确认对话框
  void _showDeleteConfirmation(Transaction transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.isGlassTheme ? GlassTheme.backgroundMid : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.radiusLarge),
          side: context.isGlassTheme ? const BorderSide(color: GlassTheme.borderLight) : BorderSide.none,
        ),
        title: Text(
          '确认删除',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: context.isGlassTheme ? Colors.white : null,
          ),
        ),
        content: Text(
          '确定要删除这条交易记录吗？\n\n金额: ¥${transaction.amount.abs().toStringAsFixed(2)}',
          style: TextStyle(color: context.isGlassTheme ? GlassTheme.textSecondary : null),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              '取消',
              style: TextStyle(color: context.secondaryTextColor),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deleteTransaction(transaction);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: context.expenseColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  /// 删除交易记录
  Future<void> _deleteTransaction(Transaction transaction) async {
    try {
      final result = await _dbService.deleteTransaction(transaction.id);

      if (result > 0) {
        _showSuccessSnackBar('交易记录已删除');
        _loadData();
        // 通知其他模块数据已更新（跨模块同步）
        final appProvider = Provider.of<AppProvider>(context, listen: false);
        appProvider.notifyDataChanged();
      } else {
        _showErrorSnackBar('删除失败，请重试');
      }
    } catch (e) {
      debugPrint('删除交易失败: $e');
      _showErrorSnackBar('删除失败: $e');
    }
  }

  /// 构建加载状态
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: context.getIconContainerDecoration(),
            child: Center(
              child: SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(context.primaryColor),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '加载中...',
            style: TextStyle(
              color: context.secondaryTextColor,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建空状态
  Widget _buildEmptyState() {
    final isFilteredEmpty =
        _filterState.hasActiveFilters && _transactions.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 140,
            height: 140,
            decoration: context.getIconContainerDecoration(),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              size: 64,
              color: context.primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            isFilteredEmpty ? '暂无符合筛选条件的记录' : '还没有记账记录哦~',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isFilteredEmpty ? '试试调整筛选条件或点击重置' : '点击右下角按钮开始记账吧',
            style: TextStyle(
              color: context.secondaryTextColor,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildDecorativeDot(context.accentColor),
              const SizedBox(width: 8),
              _buildDecorativeDot(context.secondaryColor),
              const SizedBox(width: 8),
              _buildDecorativeDot(context.primaryColor),
            ],
          ),
        ],
      ),
    );
  }

  /// 构建装饰性圆点
  Widget _buildDecorativeDot(Color color) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
        boxShadow: context.isGlassTheme ? [
          BoxShadow(
            color: color.withAlpha(80),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ] : null,
      ),
    );
  }

}

/// 编辑交易对话框
class EditTransactionDialog extends StatefulWidget {
  final Transaction? transaction;
  final List<Category> categories;
  final Category? currentCategory;
  final VoidCallback onSuccess;
  final Function(String) onError;

  const EditTransactionDialog({
    super.key,
    this.transaction,
    required this.categories,
    this.currentCategory,
    required this.onSuccess,
    required this.onError,
  });

  @override
  State<EditTransactionDialog> createState() => _EditTransactionDialogState();
}

class _EditTransactionDialogState extends State<EditTransactionDialog> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String? _selectedCategoryId;
  TransactionType _selectedType = TransactionType.expense;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    if (transaction != null) {
      _amountController.text = transaction.amount.abs().toStringAsFixed(2);
      _noteController.text = transaction.note ?? '';
      _selectedCategoryId = transaction.categoryId;
      _selectedType = transaction.amount > 0
          ? TransactionType.income
          : TransactionType.expense;
    }

    if (_selectedCategoryId != null &&
        !_filteredCategories.any((category) => category.id == _selectedCategoryId)) {
      _selectedCategoryId = null;
    }
  }

  List<Category> get _filteredCategories => widget.categories
      .where((category) => category.type == _selectedType)
      .toList();

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCreateMode = widget.transaction == null;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
        decoration: BoxDecoration(
          gradient: context.isGlassTheme
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [GlassTheme.backgroundMid, GlassTheme.backgroundStart],
                )
              : null,
          color: context.isGlassTheme ? null : context.backgroundColor,
          borderRadius: BorderRadius.circular(context.radiusLarge),
          border: context.isGlassTheme
              ? Border.all(color: GlassTheme.borderLight)
              : null,
          boxShadow: context.isGlassTheme
              ? [
                  BoxShadow(
                    color: GlassTheme.primaryColor.withAlpha(40),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: Colors.black.withAlpha(50),
                    blurRadius: 10,
                  ),
                ]
              : AppTheme.shadowLarge,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 标题
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                gradient: context.isGlassTheme
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [GlassTheme.primaryColor.withAlpha(80), GlassTheme.secondaryColor.withAlpha(60)],
                      )
                    : AppTheme.primaryGradient,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(context.radiusLarge),
                  topRight: Radius.circular(context.radiusLarge),
                ),
                border: context.isGlassTheme
                    ? Border(bottom: BorderSide(color: GlassTheme.borderLight))
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: context.isGlassTheme ? GlassTheme.glassWhite30 : Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: context.isGlassTheme
                          ? Border.all(color: GlassTheme.borderLight)
                          : null,
                    ),
                    child: Icon(
                      isCreateMode ? Icons.add_circle_outline : Icons.edit_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Text(
                    isCreateMode ? '新建交易记录' : '编辑交易记录',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ),
            // 内容
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 金额输入
                    Text(
                      '金额',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    TextField(
                      controller: _amountController,
                      style: TextStyle(color: context.primaryTextColor),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        hintText: '请输入金额',
                        hintStyle: TextStyle(color: context.tertiaryTextColor),
                        prefixIcon: Icon(
                          Icons.attach_money,
                          color: context.expenseColor,
                        ),
                        prefixText: '¥ ',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(context.radiusMedium),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(context.radiusMedium),
                          borderSide: BorderSide(color: context.borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(context.radiusMedium),
                          borderSide: BorderSide(color: context.primaryColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingMedium),
                    // 账本类型
                    Text(
                      '账本类型',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    _buildLedgerTypeSelector(),
                    const SizedBox(height: AppTheme.spacingMedium),
                    // 分类选择
                    Text(
                      '分类',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    _buildCategorySelector(_filteredCategories),
                    const SizedBox(height: AppTheme.spacingMedium),
                    // 备注输入
                    Text(
                      '备注',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    TextField(
                      controller: _noteController,
                      style: TextStyle(color: context.primaryTextColor),
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: '请输入备注（可选）',
                        hintStyle: TextStyle(color: context.tertiaryTextColor),
                        prefixIcon: Icon(
                          Icons.note_outlined,
                          color: context.secondaryColor,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(context.radiusMedium),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(context.radiusMedium),
                          borderSide: BorderSide(color: context.borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(context.radiusMedium),
                          borderSide: BorderSide(color: context.secondaryColor),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 按钮
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: context.borderColor),
                        foregroundColor: context.secondaryTextColor,
                      ),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMedium),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: context.isGlassTheme
                            ? GlassTheme.primaryColor
                            : (context.isMinimalTheme ? MinimalTheme.textPrimary : AppTheme.primaryColor),
                        foregroundColor: Colors.white,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('保存'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLedgerTypeSelector() {
    return Wrap(
      spacing: AppTheme.spacingSmall,
      runSpacing: AppTheme.spacingSmall,
      children: [
        _buildTypeChip(
          type: TransactionType.expense,
          label: '支出',
          icon: Icons.north_east_rounded,
          color: context.expenseColor,
        ),
        _buildTypeChip(
          type: TransactionType.income,
          label: '收入',
          icon: Icons.south_west_rounded,
          color: context.incomeColor,
        ),
      ],
    );
  }

  Widget _buildTypeChip({
    required TransactionType type,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedType = type;
          if (_selectedCategoryId != null &&
              !_filteredCategories.any((category) => category.id == _selectedCategoryId)) {
            _selectedCategoryId = null;
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected && context.isGlassTheme
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.withAlpha(60), color.withAlpha(30)],
                )
              : null,
          color: isSelected && !context.isGlassTheme
              ? color.withOpacity(0.15)
              : context.isGlassTheme
                  ? GlassTheme.glassWhite10
                  : context.backgroundColor,
          borderRadius: BorderRadius.circular(context.radiusMedium),
          border: Border.all(
            color: isSelected
                ? color
                : (context.isGlassTheme ? GlassTheme.borderLight : context.borderColor),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: context.primaryTextColor,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建设分类选择器
  Widget _buildCategorySelector(List<Category> categories) {
    if (categories.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.isGlassTheme ? GlassTheme.glassWhite10 : context.backgroundColor,
          borderRadius: BorderRadius.circular(context.radiusMedium),
          border: Border.all(color: context.borderColor),
        ),
        child: Text(
          '暂无分类',
          style: TextStyle(color: context.secondaryTextColor),
        ),
      );
    }

    return Wrap(
      spacing: AppTheme.spacingSmall,
      runSpacing: AppTheme.spacingSmall,
      children: categories.map((category) {
        final isSelected = _selectedCategoryId == category.id;
        final color = _hexToColor(category.color);

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedCategoryId = category.id;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: isSelected && context.isGlassTheme
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [color.withAlpha(60), color.withAlpha(30)],
                    )
                  : null,
              color: isSelected && !context.isGlassTheme
                  ? color.withOpacity(0.15)
                  : context.isGlassTheme
                      ? GlassTheme.glassWhite10
                      : context.backgroundColor,
              borderRadius: BorderRadius.circular(context.radiusMedium),
              border: Border.all(
                color: isSelected
                    ? color
                    : (context.isGlassTheme ? GlassTheme.borderLight : context.borderColor),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _getCategoryIcon(category.icon),
                  color: color,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  category.name,
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// 获取分类图标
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

  /// 颜色转换
  Color _hexToColor(String hex) {
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  /// 提交表单
  Future<void> _submit() async {
    // 表单验证
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      widget.onError('请输入金额');
      return;
    }

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      widget.onError('请输入有效的金额');
      return;
    }

    if (_selectedCategoryId == null) {
      widget.onError('请选择分类');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final transaction = widget.transaction;
      final note = _noteController.text.trim();
      final selectedCategory = widget.categories.cast<Category?>().firstWhere(
        (category) => category?.id == _selectedCategoryId,
        orElse: () => null,
      );

      if (selectedCategory == null) {
        widget.onError('请选择有效分类');
        return;
      }

      final normalizedAmount = selectedCategory.type == TransactionType.income
          ? amount
          : -amount;

      if (transaction == null) {
        await _dbService.addTransaction(
          amount: normalizedAmount,
          categoryId: _selectedCategoryId!,
          note: note,
        );
      } else {
        await _dbService.updateTransaction(
          id: transaction.id,
          amount: normalizedAmount,
          categoryId: _selectedCategoryId!,
          note: note,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
      widget.onSuccess();
    } catch (e) {
      debugPrint('${widget.transaction == null ? '新增' : '更新'}交易失败: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        widget.onError('${widget.transaction == null ? '新增' : '更新'}失败: $e');
      }
    }
  }
}
