import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../providers/app_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/database_service.dart';
import '../../theme/glass_theme.dart';
import '../../theme/theme_extension.dart';

@visibleForTesting
double resolveBarValueLabelTop({
  required double amount,
  required double maxY,
  required double chartHeight,
  required double topPadding,
  double labelGap = 26,
}) {
  final safeMaxY = maxY <= 0 ? 1.0 : maxY;
  final normalized = (amount / safeMaxY).clamp(0.0, 1.0);
  final barTop = topPadding + (chartHeight * (1 - normalized));
  final labelTop = barTop - labelGap;
  return labelTop < 0 ? 0 : labelTop;
}

class DataScreen extends StatefulWidget {
  const DataScreen({super.key});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  final DatabaseService _dbService = DatabaseService();
  final ScrollController _scrollController = ScrollController();

  AppProvider? _appProvider;

  final List<String> _timeFilters = const ['每日', '本月', '本年'];
  int _selectedFilterIndex = 1;

  double _totalIncome = 0;
  double _totalExpense = 0;
  double _balance = 0;
  List<BreakdownCategory> _expenseCategories = [];
  List<BreakdownCategory> _incomeCategories = [];
  List<ChartBucket> _chartBuckets = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _appProvider = Provider.of<AppProvider>(context, listen: false);
      _appProvider?.addListener(_onDataRefresh);
    });
  }

  @override
  void dispose() {
    _appProvider?.removeListener(_onDataRefresh);
    _scrollController.dispose();
    super.dispose();
  }

  void _onDataRefresh() {
    if (mounted) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() => _isLoading = true);
    // 在第一个 await 前捕获主题类型，避免 async gap 后 context 失效
    final themeType = context.read<ThemeProvider>().currentTheme;

    try {
      final transactionMaps = await _dbService.queryTransactions(limit: 1000);
      final categoryMaps = await _dbService.getAllCategories();

      final transactions = transactionMaps
          .map(
            (map) => Transaction(
              id: map['id'] as String,
              amount: (map['amount'] as num).toDouble(),
              categoryId: map['category_id'] as String,
              note: map['note'] as String?,
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                map['created_at'] as int,
              ),
            ),
          )
          .toList();
      final categories = {
        for (final category in categoryMaps.map(Category.fromMap))
          category.id: category,
      };

      final now = DateTime.now();
      final range = _resolveRange(now);
      final visibleTransactions = transactions
          .where(
            (transaction) =>
                !transaction.createdAt.isBefore(range.start) &&
                !transaction.createdAt.isAfter(range.end),
          )
          .toList();

      final summary = _buildSummary(visibleTransactions);
      final expenseCategories = _buildCategoryBreakdown(
        visibleTransactions,
        categories,
        TransactionType.expense,
        themeType,
      );
      final incomeCategories = _buildCategoryBreakdown(
        visibleTransactions,
        categories,
        TransactionType.income,
        themeType,
      );
      final chartBuckets = _buildChartBuckets(transactions, now);

      if (!mounted) return;
      setState(() {
        _totalIncome = summary.income;
        _totalExpense = summary.expense;
        _balance = summary.balance;
        _expenseCategories = expenseCategories;
        _incomeCategories = incomeCategories;
        _chartBuckets = chartBuckets;
        _isLoading = false;
      });

      _scrollToCurrentDate();
    } catch (e) {
      debugPrint('加载数据失败: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  DateRange _resolveRange(DateTime now) {
    switch (_selectedFilterIndex) {
      case 0:
        return DateRange(
          start: DateTime(now.year, now.month, now.day),
          end: DateTime(now.year, now.month, now.day, 23, 59, 59, 999),
        );
      case 1:
        return DateRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999),
        );
      case 2:
        return DateRange(
          start: DateTime(now.year, 1, 1),
          end: DateTime(now.year, 12, 31, 23, 59, 59, 999),
        );
      default:
        return DateRange(
          start: DateTime(2020, 1, 1),
          end: DateTime(now.year + 5, 12, 31, 23, 59, 59, 999),
        );
    }
  }

  FinancialSummary _buildSummary(List<Transaction> transactions) {
    double income = 0;
    double expense = 0;

    for (final transaction in transactions) {
      if (transaction.amount > 0) {
        income += transaction.amount;
      } else if (transaction.amount < 0) {
        expense += transaction.amount.abs();
      }
    }

    return FinancialSummary(
      income: income,
      expense: expense,
      balance: income - expense,
    );
  }

  List<BreakdownCategory> _buildCategoryBreakdown(
    List<Transaction> transactions,
    Map<String, Category> categories,
    TransactionType type,
    AppThemeType themeType,
  ) {
    final palette = getThemePiePalette(themeType, isIncome: type == TransactionType.income);

    final grouped = <String, double>{};

    for (final transaction in transactions) {
      if (transaction.amount == 0) continue;

      final direction = transaction.amount > 0
          ? TransactionType.income
          : TransactionType.expense;
      if (direction != type) continue;

      final category = categories[transaction.categoryId];
      final label = category == null
          ? '其他'
          : (category.type == direction ? category.name : '其他');

      grouped[label] = (grouped[label] ?? 0) + transaction.amount.abs();
    }

    final entries = <BreakdownCategory>[];
    var colorIndex = 0;
    for (final entry in grouped.entries) {
      entries.add(
        BreakdownCategory(
          entry.key,
          entry.value,
          palette[colorIndex % palette.length],
        ),
      );
      colorIndex++;
    }

    entries.sort((a, b) => b.amount.compareTo(a.amount));
    return entries.length > 5 ? entries.sublist(0, 5) : entries;
  }

  List<ChartBucket> _buildChartBuckets(
    List<Transaction> transactions,
    DateTime now,
  ) {
    switch (_selectedFilterIndex) {
      case 0:
        final buckets = List.generate(
          24,
          (index) => ChartBucket(label: '$index', income: 0, expense: 0),
        );

        for (final transaction in transactions) {
          if (transaction.amount == 0) continue;
          final date = transaction.createdAt;
          if (date.year != now.year ||
              date.month != now.month ||
              date.day != now.day) {
            continue;
          }

          final bucket = buckets[date.hour];
          buckets[date.hour] = transaction.amount > 0
              ? bucket.copyWith(income: bucket.income + transaction.amount)
              : bucket.copyWith(
                  expense: bucket.expense + transaction.amount.abs(),
                );
        }
        return buckets;
      case 1:
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        final buckets = List.generate(
          daysInMonth,
          (index) => ChartBucket(label: '${index + 1}', income: 0, expense: 0),
        );

        for (final transaction in transactions) {
          if (transaction.amount == 0) continue;
          final date = transaction.createdAt;
          if (date.year != now.year || date.month != now.month) continue;

          final bucket = buckets[date.day - 1];
          buckets[date.day - 1] = transaction.amount > 0
              ? bucket.copyWith(income: bucket.income + transaction.amount)
              : bucket.copyWith(
                  expense: bucket.expense + transaction.amount.abs(),
                );
        }
        return buckets;
      case 2:
        final buckets = List.generate(
          12,
          (index) => ChartBucket(label: '${index + 1}月', income: 0, expense: 0),
        );

        for (final transaction in transactions) {
          if (transaction.amount == 0) continue;
          final date = transaction.createdAt;
          if (date.year != now.year) continue;

          final bucket = buckets[date.month - 1];
          buckets[date.month - 1] = transaction.amount > 0
              ? bucket.copyWith(income: bucket.income + transaction.amount)
              : bucket.copyWith(
                  expense: bucket.expense + transaction.amount.abs(),
                );
        }
        return buckets;
      default:
        final grouped = <int, ChartBucket>{};
        for (final transaction in transactions) {
          if (transaction.amount == 0) continue;
          final year = transaction.createdAt.year;
          final current = grouped[year] ??
              ChartBucket(label: '$year', income: 0, expense: 0);

          grouped[year] = transaction.amount > 0
              ? current.copyWith(income: current.income + transaction.amount)
              : current.copyWith(
                  expense: current.expense + transaction.amount.abs(),
                );
        }

        final years = grouped.keys.toList()..sort();
        if (years.isEmpty) {
          return [ChartBucket(label: '${now.year}', income: 0, expense: 0)];
        }
        return years.map((year) => grouped[year]!).toList();
    }
  }

  void _scrollToCurrentDate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients || _chartBuckets.isEmpty) return;

      final now = DateTime.now();
      final index = switch (_selectedFilterIndex) {
        0 => now.hour.clamp(0, _chartBuckets.length - 1),
        1 => (now.day - 1).clamp(0, _chartBuckets.length - 1),
        2 => (now.month - 1).clamp(0, _chartBuckets.length - 1),
        _ => _chartBuckets.length - 1,
      };

      final totalWidth = _getBarChartWidth();
      final screenWidth = MediaQuery.of(context).size.width;
      final slotWidth = totalWidth / _chartBuckets.length;
      final barCenter = (index + 0.5) * slotWidth;
      final targetOffset = barCenter - (screenWidth / 2) + 40.0;

      _scrollController.animateTo(
        targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget content = Scaffold(
      backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
          ? Colors.transparent
          : context.backgroundColor,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader()),
                  SliverToBoxAdapter(child: _buildTimeFilter()),
                  SliverToBoxAdapter(child: _buildSummaryCards()),
                  SliverToBoxAdapter(child: _buildBarChartSection()),
                  SliverToBoxAdapter(
                    child: _buildCategorySection(
                      title: '支出分类占比',
                      categories: _expenseCategories,
                      icon: Icons.pie_chart_outline_rounded,
                      accentColor: context.expenseColor,
                      emptyText: '当前范围暂无支出数据',
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _buildCategorySection(
                      title: '收入分类占比',
                      categories: _incomeCategories,
                      icon: Icons.donut_small_rounded,
                      accentColor: context.incomeColor,
                      emptyText: '当前范围暂无收入数据',
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
      ),
    );

    if (context.isGlassTheme) {
      content = Container(
        decoration: const BoxDecoration(gradient: GlassTheme.backgroundGradient),
        child: content,
      );
    }

    return content;
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: context.getIconContainerDecoration(),
            child: Icon(
              Icons.bar_chart_rounded,
              color: context.primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '数据总览',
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

  Widget _buildTimeFilter() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      padding: const EdgeInsets.all(6),
      decoration: context.getCardDecoration(),
      child: Row(
        children: List.generate(_timeFilters.length, (index) {
          final isSelected = index == _selectedFilterIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedFilterIndex = index);
                _loadData();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: isSelected
                    ? BoxDecoration(
                        gradient: context.isGlassTheme
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  GlassTheme.primaryColor.withAlpha(80),
                                  GlassTheme.secondaryColor.withAlpha(60),
                                ],
                              )
                            : null,
                        color: !context.isGlassTheme ? context.primaryColor : null,
                        borderRadius:
                            BorderRadius.circular(context.radiusMedium),
                      )
                    : null,
                child: Text(
                  _timeFilters[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color:
                        isSelected ? Colors.white : context.secondaryTextColor,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: [
          _buildHeroStatCard(
            title: '结余',
            subtitle: _resolveSummarySubtitle(),
            amount: '¥${_balance.toStringAsFixed(2)}',
            icon: Icons.account_balance_wallet_rounded,
            accentColor:
                _balance >= 0 ? context.incomeColor : context.expenseColor,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildMiniStatCard(
                  title: '总收入',
                  amount: '¥${_totalIncome.toStringAsFixed(2)}',
                  icon: Icons.south_west_rounded,
                  accentColor: context.incomeColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMiniStatCard(
                  title: '总支出',
                  amount: '¥${_totalExpense.toStringAsFixed(2)}',
                  icon: Icons.north_east_rounded,
                  accentColor: context.expenseColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _resolveSummarySubtitle() {
    switch (_selectedFilterIndex) {
      case 0:
        return '当日收支结余';
      case 1:
        return '本月收支结余';
      case 2:
        return '本年收支结余';
      default:
        return '累计收支结余';
    }
  }

  Widget _buildHeroStatCard({
    required String title,
    required String subtitle,
    required String amount,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withOpacity(0.15),
            accentColor.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withOpacity(0.3), width: 1.5),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -20,
            child: Icon(icon, size: 100, color: accentColor.withOpacity(0.1)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: accentColor, size: 16),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: context.primaryTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: context.secondaryTextColor,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  amount,
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    color: context.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: context.getCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: context.getIconContainerDecoration(color: accentColor),
                child: Icon(icon, color: accentColor, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            amount,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      padding: const EdgeInsets.all(20),
      decoration: context.getCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: context.getIconContainerDecoration(
                  color: context.secondaryColor,
                ),
                child: Icon(
                  Icons.bar_chart_rounded,
                  color: context.secondaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '收支趋势对比',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _resolveTrendHint(),
            style: TextStyle(
              fontSize: 12,
              color: context.secondaryTextColor,
            ),
          ),
          const SizedBox(height: 16),
          if (_chartBuckets.isEmpty)
            _buildEmptySection('当前范围暂无可展示的趋势数据')
          else
            SizedBox(
              height: 260,
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: SizedBox(
                  width: _getBarChartWidth(),
                  child: Stack(
                    children: [
                      BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: _getMaxY(),
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => context.cardColor,
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                final bucket = _chartBuckets[groupIndex];
                                final isIncome = rodIndex == 0;
                                final amount =
                                    isIncome ? bucket.income : bucket.expense;
                                final label = isIncome ? '收入' : '支出';
                                return BarTooltipItem(
                                  '${bucket.label}\n$label ¥${amount.toStringAsFixed(2)}',
                                  TextStyle(
                                    color: isIncome
                                        ? context.incomeColor
                                        : context.expenseColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  if (value < 0 ||
                                      value.toInt() >= _chartBuckets.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      _chartBuckets[value.toInt()].label,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: context.secondaryTextColor,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 44,
                                getTitlesWidget: (value, meta) {
                                  if (value == 0) {
                                    return const SizedBox.shrink();
                                  }
                                  return Text(
                                    value.toInt().toString(),
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: context.tertiaryTextColor,
                                    ),
                                  );
                                },
                              ),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: _buildBarGroups(),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: _getMaxY() / 4,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: context.tertiaryTextColor.withOpacity(0.1),
                              strokeWidth: 1,
                            ),
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: _buildBarValueOverlay(
                          width: _getBarChartWidth(),
                          height: 260,
                          maxY: _getMaxY(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _resolveTrendHint() {
    switch (_selectedFilterIndex) {
      case 0:
        return '按小时查看今日收入与支出走势';
      case 1:
        return '按天查看本月收入与支出走势';
      case 2:
        return '按月查看本年收入与支出走势';
      default:
        return '按年查看累计收入与支出走势';
    }
  }

  Widget _buildCategorySection({
    required String title,
    required List<BreakdownCategory> categories,
    required IconData icon,
    required Color accentColor,
    required String emptyText,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      padding: const EdgeInsets.all(20),
      decoration: context.getCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: context.getIconContainerDecoration(color: accentColor),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (categories.isEmpty)
            _buildEmptySection(emptyText)
          else ...[
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 40,
                  sections: _buildPieSections(categories),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: categories
                  .map(
                    (category) => _buildLegendItem(
                      category.name,
                      category.color,
                      '¥${category.amount.toStringAsFixed(0)}',
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptySection(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: context.isGlassTheme ? GlassTheme.glassWhite10 : context.cardColor,
        borderRadius: BorderRadius.circular(context.radiusMedium),
        border: Border.all(color: context.borderColor.withOpacity(0.5)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.secondaryTextColor),
      ),
    );
  }

  List<PieChartSectionData> _buildPieSections(List<BreakdownCategory> categories) {
    final total = categories.fold<double>(0, (sum, item) => sum + item.amount);
    return categories.map((category) {
      final percentage = total == 0 ? 0 : (category.amount / total) * 100;
      return PieChartSectionData(
        color: category.color,
        value: category.amount,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildLegendItem(String label, Color color, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: context.secondaryTextColor),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: context.primaryTextColor,
          ),
        ),
      ],
    );
  }

  Widget _buildBarValueOverlay({
    required double width,
    required double height,
    required double maxY,
  }) {
    const leftReserved = 44.0;
    const bottomReserved = 28.0;
    const topPadding = 16.0;
    const rodWidth = 14.0;
    const rodsGap = 6.0;
    const labelWidth = 60.0;

    final chartHeight = height - bottomReserved - topPadding;
    final usableWidth = width - leftReserved;
    final slotWidth = _chartBuckets.isEmpty ? 0.0 : usableWidth / _chartBuckets.length;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: List.generate(_chartBuckets.length, (index) {
          final bucket = _chartBuckets[index];
          if (bucket.income == 0 && bucket.expense == 0) {
            return const SizedBox.shrink();
          }

          final groupCenterX = leftReserved + (slotWidth * index) + (slotWidth / 2);
          final incomeLeft = groupCenterX - rodsGap / 2 - rodWidth - (labelWidth / 2) + rodWidth / 2;
          final expenseLeft = groupCenterX + rodsGap / 2 - (labelWidth / 2) + rodWidth / 2;

          return Stack(
            children: [
              if (bucket.income > 0)
                Positioned(
                  left: incomeLeft,
                  top: _resolveBarLabelTop(
                    amount: bucket.income,
                    maxY: maxY,
                    chartHeight: chartHeight,
                    topPadding: topPadding,
                  ),
                  width: labelWidth,
                  child: Text(
                    '¥${bucket.income.toStringAsFixed(0)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: context.incomeColor,
                    ),
                  ),
                ),
              if (bucket.expense > 0)
                Positioned(
                  left: expenseLeft,
                  top: _resolveBarLabelTop(
                    amount: bucket.expense,
                    maxY: maxY,
                    chartHeight: chartHeight,
                    topPadding: topPadding,
                  ),
                  width: labelWidth,
                  child: Text(
                    '¥${bucket.expense.toStringAsFixed(0)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: context.expenseColor,
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  double _resolveBarLabelTop({
    required double amount,
    required double maxY,
    required double chartHeight,
    required double topPadding,
  }) {
    return resolveBarValueLabelTop(
      amount: amount,
      maxY: maxY,
      chartHeight: chartHeight,
      topPadding: topPadding,
    );
  }

  double _getMaxY() {
    double maxValue = 1000;
    for (final bucket in _chartBuckets) {
      if (bucket.income > maxValue) maxValue = bucket.income;
      if (bucket.expense > maxValue) maxValue = bucket.expense;
    }
    return maxValue * 1.2;
  }

  List<BarChartGroupData> _buildBarGroups() {
    return List.generate(_chartBuckets.length, (index) {
      final bucket = _chartBuckets[index];
      return BarChartGroupData(
        x: index,
        barsSpace: 6,
        barRods: [
          BarChartRodData(
            toY: bucket.income,
            color: context.barIncomeColor,
            width: 14,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
          BarChartRodData(
            toY: bucket.expense,
            color: context.barExpenseColor,
            width: 14,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
    });
  }

  double _getBarChartWidth() {
    return (_chartBuckets.length * 56).toDouble() + 60;
  }
}

class DateRange {
  final DateTime start;
  final DateTime end;

  const DateRange({required this.start, required this.end});
}

class FinancialSummary {
  final double income;
  final double expense;
  final double balance;

  const FinancialSummary({
    required this.income,
    required this.expense,
    required this.balance,
  });
}

class BreakdownCategory {
  final String name;
  final double amount;
  final Color color;

  const BreakdownCategory(this.name, this.amount, this.color);
}

class ChartBucket {
  final String label;
  final double income;
  final double expense;

  const ChartBucket({
    required this.label,
    required this.income,
    required this.expense,
  });

  ChartBucket copyWith({
    String? label,
    double? income,
    double? expense,
  }) {
    return ChartBucket(
      label: label ?? this.label,
      income: income ?? this.income,
      expense: expense ?? this.expense,
    );
  }
}
