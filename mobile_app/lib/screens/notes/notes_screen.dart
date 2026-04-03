import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/card_components.dart';
import '../../widgets/theme_wrapper.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass_theme.dart';
import '../../theme/minimal_theme.dart';
import '../../theme/theme_extension.dart';
import '../../providers/theme_provider.dart';
import '../../providers/app_provider.dart';
import '../../services/database_service.dart';
import '../../models/record.dart';
import '../../models/record_type.dart';
import '../../utils/todo_time_parser.dart';

class SubTypeCardItem {
  final String id;
  final String typeName;
  final List<String> keywords;

  const SubTypeCardItem({
    required this.id,
    required this.typeName,
    required this.keywords,
  });
}

class SubTypeSection {
  final String rootTypeId;
  final List<SubTypeCardItem> items;

  const SubTypeSection({
    required this.rootTypeId,
    required this.items,
  });
}

List<SubTypeSection> buildSubTypeSections({
  required List<Map<String, dynamic>> typeRows,
  required List<Map<String, dynamic>> keywordRows,
  required List<String> parentRootTypeIds,
}) {
  final childTypeRows = typeRows
      .where((row) => row['parent_id'] != null && parentRootTypeIds.contains(row['parent_id']))
      .toList();

  final keywordsByTypeId = <String, List<String>>{};
  for (final row in keywordRows) {
    final typeId = row['type_id'] as String?;
    final keyword = row['keyword'] as String?;
    if (typeId == null || keyword == null) continue;
    keywordsByTypeId.putIfAbsent(typeId, () => []).add(keyword);
  }

  final itemsByRoot = <String, List<SubTypeCardItem>>{};
  for (final child in childTypeRows) {
    final typeId = child['id'] as String?;
    final typeName = child['name'] as String?;
    final rootTypeId = child['parent_id'] as String?;
    if (typeId == null || typeName == null || rootTypeId == null) continue;

    final item = SubTypeCardItem(
      id: typeId,
      typeName: typeName,
      keywords: keywordsByTypeId[typeId] ?? const [],
    );
    itemsByRoot.putIfAbsent(rootTypeId, () => []).add(item);
  }

  final sections = <SubTypeSection>[];
  for (final rootTypeId in parentRootTypeIds) {
    final items = itemsByRoot[rootTypeId];
    if (items == null || items.isEmpty) continue;
    sections.add(SubTypeSection(rootTypeId: rootTypeId, items: items));
  }
  return sections;
}

List<Record> buildSubTypeDisplayRecords({
  required String rootTypeId,
  required List<SubTypeSection> sections,
  DateTime? now,
}) {
  final fixedNow = now ?? DateTime.now();
  SubTypeSection? matchedSection;
  for (final section in sections) {
    if (section.rootTypeId == rootTypeId) {
      matchedSection = section;
      break;
    }
  }
  if (matchedSection == null) return const [];

  return matchedSection.items.map((item) {
    final keywordsText = item.keywords.isEmpty ? '暂无关键词' : item.keywords.join('、');
    return Record(
      typeId: item.id,
      rootTypeId: rootTypeId,
      content: '子类：${item.typeName}\n关键词：$keywordsText',
      createdAt: fixedNow,
    );
  }).toList();
}

/// 笔记页面
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<Record> _records = [];
  List<Record> _filteredRecords = [];
  List<SubTypeSection> _subTypeSections = [];
  bool _isLoading = true;
  AppProvider? _appProvider;
  int _lastDataVersion = -1;
  
  // 年份筛选
  int _selectedYear = DateTime.now().year;
  List<int> _availableYears = [];
  bool _isYearPickerExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadRecords();
    
    // 监听数据刷新
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _appProvider = Provider.of<AppProvider>(context, listen: false);
      _lastDataVersion = _appProvider?.dataVersion ?? -1;
      _appProvider?.addListener(_onDataRefresh);
    });
  }

  @override
  void dispose() {
    _appProvider?.removeListener(_onDataRefresh);
    super.dispose();
  }

  void _onDataRefresh() {
    if (!mounted) return;
    final currentVersion = _appProvider?.dataVersion ?? -1;
    if (currentVersion != _lastDataVersion) {
      _lastDataVersion = currentVersion;
      _loadRecords();
    }
  }

  Future<void> _loadRecords() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      // 从数据库读取非账本类型的记录（MEDIA=0, TODO=1, NOTE=2）
      final List<Map<String, dynamic>> dbRecords = await _dbService.queryRecords(
        rootTypeId: '0',
        limit: 1000,
      );
      final todoRecords = await _dbService.queryRecords(rootTypeId: '1', limit: 1000);
      final noteRecords = await _dbService.queryRecords(rootTypeId: '2', limit: 1000);
      
      // 合并所有非账本类型记录
      final allRecords = [...dbRecords, ...todoRecords, ...noteRecords];
      final allTypes = await _dbService.getAllTypes();
      final allKeywords = await _dbService.getAllKeywords();
      final subTypeSections = buildSubTypeSections(
        typeRows: allTypes,
        keywordRows: allKeywords,
        parentRootTypeIds: const ['0', '1', '2'],
      );
      
      // 转换为模型
      final records = allRecords.map((r) {
        debugPrint('[NotesScreen] 加载记录: id=${r['id']}, scheduled_time=${r['scheduled_time']}');
        return Record.fromMap(r);
      }).toList();
      
      // 按创建时间排序（最新的在前）
      records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      // 提取所有可用的年份
      final years = records.map((r) => r.createdAt.year).toSet().toList();
      years.sort((a, b) => b.compareTo(a)); // 降序排列
      
      if (years.isEmpty) {
        years.add(DateTime.now().year);
      }
      
      if (mounted) {
        setState(() {
          _records = records;
          _availableYears = years;
          // 确保选中的年份在可用年份列表中
          if (!_availableYears.contains(_selectedYear)) {
            _selectedYear = _availableYears.first;
          }
          _subTypeSections = subTypeSections;
          _filterRecordsByYear();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('加载记录失败: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// 按年份筛选记录
  void _filterRecordsByYear() {
    setState(() {
      _filteredRecords = _records.where((record) {
        return record.createdAt.year == _selectedYear;
      }).toList();
    });
  }

  /// 按类型分组记录
  Map<String, List<Record>> _groupRecordsByType() {
    final Map<String, List<Record>> grouped = {};
    
    for (final record in _filteredRecords) {
      final typeKey = record.rootTypeId;
      if (!grouped.containsKey(typeKey)) {
        grouped[typeKey] = [];
      }
      grouped[typeKey]!.add(record);
    }
    
    final sortedKeys = ['0', '1', '2'];
    final Map<String, List<Record>> sorted = {};
    for (final key in sortedKeys) {
      if (grouped.containsKey(key)) {
        sorted[key] = grouped[key]!;
      }
    }
    
    return sorted;
  }

  /// 获取类型标题
  String _getTypeTitle(String rootTypeId) {
    switch (rootTypeId) {
      case '0':
        return '媒体记录';
      case '1':
        return '待办事项';
      case '2':
        return '笔记备忘';
      default:
        return '其他';
    }
  }

  /// 获取类型图标
  IconData _getTypeIcon(String rootTypeId) {
    switch (rootTypeId) {
      case '0':
        return Icons.movie;
      case '1':
        return Icons.check_circle;
      case '2':
        return Icons.note;
      default:
        return Icons.category;
    }
  }

  /// 获取类型颜色
  Color _getTypeColor(String rootTypeId) {
    if (context.isGlassTheme) {
      switch (rootTypeId) {
        case '0':
          return GlassTheme.accentColor;
        case '1':
          return GlassTheme.secondaryColor;
        case '2':
          return GlassTheme.primaryColor;
        default:
          return GlassTheme.primaryLight;
      }
    }
    if (context.isMinimalTheme) {
      switch (rootTypeId) {
        case '0':
          return MinimalTheme.gray800;
        case '1':
          return MinimalTheme.gray600;
        case '2':
          return MinimalTheme.gray700;
        default:
          return MinimalTheme.textPrimary;
      }
    }
    switch (rootTypeId) {
      case '0':
        return const Color(0xFFFF6B6B);
      case '1':
        return const Color(0xFF4ECDC4);
      case '2':
        return const Color(0xFF45B7D1);
      default:
        return const Color(0xFF96CEB4);
    }
  }

  void _onRecordTap(Record record) {
    // TODO: 查看或编辑记录详情
  }

  void _onRecordEdit(Record record) {
    final currentContext = context;
    showDialog(
      context: context,
      builder: (context) => EditRecordDialog(
        record: record,
        onSuccess: () {
          _showSuccessSnackBar('记录已更新');
          _loadRecords();
          if (mounted) {
            final appProvider = Provider.of<AppProvider>(currentContext, listen: false);
            appProvider.notifyDataChanged();
          }
        },
        onError: (message) => _showErrorSnackBar(message),
      ),
    );
  }

  void _onRecordCreate() {
    final currentContext = context;
    showDialog(
      context: context,
      builder: (context) => EditRecordDialog(
        onSuccess: () {
          _showSuccessSnackBar('记录已添加');
          _loadRecords();
          if (mounted) {
            final appProvider = Provider.of<AppProvider>(currentContext, listen: false);
            appProvider.notifyDataChanged();
          }
        },
        onError: (message) => _showErrorSnackBar(message),
      ),
    );
  }

  void _onRecordDelete(Record record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.isGlassTheme ? GlassTheme.backgroundMid : (context.isMinimalTheme ? MinimalTheme.surface : null),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.isGlassTheme ? 24 : (context.isMinimalTheme ? context.radiusLarge : 12)),
          side: context.isGlassTheme 
              ? const BorderSide(color: GlassTheme.borderLight) 
              : (context.isMinimalTheme ? BorderSide(color: context.borderColor) : BorderSide.none),
        ),
        title: Text(
          '删除记录',
          style: TextStyle(color: context.primaryTextColor),
        ),
        content: Text(
          '确定要删除这条记录吗？',
          style: TextStyle(color: context.secondaryTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '取消',
              style: TextStyle(color: context.secondaryTextColor),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteRecord(record);
            },
            child: Text('删除', style: TextStyle(color: context.expenseColor)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteRecord(Record record) async {
    int result = 0;
    try {
      result = await _dbService.deleteRecord(record.id);
    } catch (e) {
      debugPrint('删除记录失败: $e');
      _showErrorSnackBar('删除失败: $e');
      return;
    }

    if (result <= 0) {
      _showErrorSnackBar('删除失败，请重试');
      return;
    }

    if (!mounted) return;
    setState(() {
      _records = _records.where((r) => r.id != record.id).toList();
      final years = _records.map((r) => r.createdAt.year).toSet().toList();
      years.sort((a, b) => b.compareTo(a));
      if (years.isEmpty) {
        years.add(DateTime.now().year);
      }
      _availableYears = years;
      if (!_availableYears.contains(_selectedYear)) {
        _selectedYear = _availableYears.first;
      }
      _filteredRecords = _records.where((r) => r.createdAt.year == _selectedYear).toList();
    });
    _showSuccessSnackBar('记录已删除');
    _loadRecords();
    _appProvider?.notifyDataChanged();
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    try {
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger == null) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      debugPrint('显示成功提示失败: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    try {
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger == null) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } catch (e) {
      debugPrint('显示错误提示失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appProvider = context.watch<AppProvider>();
    final showSubType = appProvider.showSubType;

    Widget content = Scaffold(
      backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme) ? Colors.transparent : theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('笔记'),
        backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme) ? Colors.transparent : null,
        actions: [
          Row(
            children: [
              Text(
                '子类型',
                style: TextStyle(
                  color: context.primaryTextColor,
                  fontSize: 12,
                ),
              ),
              Switch(
                value: showSubType,
                onChanged: (_) {
                  appProvider.toggleShowSubType();
                },
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredRecords.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: [
                    // 年份筛选器
                    _buildYearSelector(),
                    // 记录列表
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _loadRecords,
                        child: showSubType 
                            ? _buildSubTypeGroupedView(appProvider.subTypeGroupedData)
                            : _buildNormalGroupedView(),
                      ),
                    ),
                  ],
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onRecordCreate,
        backgroundColor: context.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );

    // 玻璃主题需要渐变背景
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

  /// 构建年份筛选器 - 单一容器统一样式
  Widget _buildYearSelector() {
    final themeColor = context.isGlassTheme 
        ? GlassTheme.primaryColor
        : (context.isMinimalTheme 
            ? MinimalTheme.gray800  // 极简主题使用深灰色
            : const Color(0xFF4ECDC4)); // 卡通主题使用青绿色
    
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 100),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: themeColor.withAlpha(20),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: themeColor.withAlpha(40),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 年份按钮
              GestureDetector(
                onTap: () {
                  setState(() {
                    _isYearPickerExpanded = !_isYearPickerExpanded;
                  });
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: themeColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$_selectedYear 年',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: themeColor,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      _isYearPickerExpanded 
                          ? Icons.keyboard_arrow_up 
                          : Icons.keyboard_arrow_down,
                      size: 14,
                      color: themeColor,
                    ),
                  ],
                ),
              ),
              // 展开的年份列表
              if (_isYearPickerExpanded) ...[
                const SizedBox(height: 4),
                const Divider(height: 1),
                const SizedBox(height: 4),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: _availableYears.length > 2 ? 100.0 : double.infinity,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: _availableYears.map((year) {
                        final isSelected = year == _selectedYear;
                        return GestureDetector(
                          onTap: () {
                            if (year != _selectedYear) {
                              setState(() {
                                _selectedYear = year;
                                _isYearPickerExpanded = false;
                                _filterRecordsByYear();
                              });
                            } else {
                              setState(() {
                                _isYearPickerExpanded = false;
                              });
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isSelected)
                                  Icon(
                                    Icons.check,
                                    size: 12,
                                    color: themeColor,
                                  )
                                else
                                  const SizedBox(width: 12),
                                const SizedBox(width: 4),
                                Text(
                                  '$year 年',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isSelected ? themeColor : context.primaryTextColor,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSubTypeCards(String rootTypeId, Color typeColor) {
    final subTypeRecords = buildSubTypeDisplayRecords(
      rootTypeId: rootTypeId,
      sections: _subTypeSections,
    );
    if (subTypeRecords.isEmpty) return const [];

    return subTypeRecords.map((record) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: context.isGlassTheme
            ? _buildNoteCard(
                record,
                typeColor,
                isGlass: true,
                onTap: () {},
                onEdit: () {},
                onDelete: () {},
              )
            : (context.isMinimalTheme
                ? _buildNoteCard(
                    record,
                    typeColor,
                    isGlass: false,
                    onTap: () {},
                    onEdit: () {},
                    onDelete: () {},
                  )
                : NoteCard(
                    record: record,
                    onTap: () {},
                    onEdit: () {},
                    onDelete: () {},
                  )),
      );
    }).toList();
  }

  /// 构建笔记卡片（统一处理玻璃和极简主题）
  Widget _buildNoteCard(
    Record record,
    Color typeColor, {
    required bool isGlass,
    VoidCallback? onTap,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    // 解析计划时间（如果有）
    final scheduledTimeStr = _getScheduledTimeString(record);
    debugPrint('[NotesScreen] 构建卡片: id=${record.id}, scheduledTime=${record.scheduledTime}, scheduledTimeStr=$scheduledTimeStr');
    
    return Container(
      decoration: context.getCardDecoration(customColor: typeColor),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(context.radiusLarge),
        child: InkWell(
          onTap: onTap ?? () => _onRecordTap(record),
          borderRadius: BorderRadius.circular(context.radiusLarge),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 类型标签和时间标记
                Row(
                  children: [
                    _buildTypeLabel(record, typeColor, isGlass: isGlass),
                    const SizedBox(width: 8),
                    // 计划时间标记 - 使用主题色确保可见性
                    if (scheduledTimeStr.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _getScheduledTimeColorForTheme(typeColor, isGlass).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _getScheduledTimeColorForTheme(typeColor, isGlass).withOpacity(0.6),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 12,
                              color: _getScheduledTimeColorForTheme(typeColor, isGlass),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              scheduledTimeStr,
                              style: TextStyle(
                                fontSize: 11,
                                color: _getScheduledTimeColorForTheme(typeColor, isGlass),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                // 内容 - 显示完整内容
                Text(
                  record.content,
                  style: TextStyle(
                    color: context.primaryTextColor,
                    fontSize: 15,
                    height: 1.5,
                  ),
                  // 移除maxLines限制，显示完整内容
                ),
                const SizedBox(height: 12),
                // 底部：完整时间格式 + 操作按钮
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: context.tertiaryTextColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatFullTime(record.createdAt),
                          style: TextStyle(
                            color: context.tertiaryTextColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        _buildIconButton(
                          Icons.edit_outlined,
                          onTap: onEdit ?? () => _onRecordEdit(record),
                          color: typeColor,
                          isGlass: isGlass,
                        ),
                        const SizedBox(width: 8),
                        _buildIconButton(
                          Icons.delete_outline,
                          onTap: onDelete ?? () => _onRecordDelete(record),
                          color: context.expenseColor,
                          isGlass: isGlass,
                          isDelete: true,
                        ),
                      ],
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

  /// 获取高对比度颜色 - 确保在浅色背景上可见
  Color _getContrastColor(Color baseColor) {
    // 计算颜色的亮度
    final luminance = baseColor.computeLuminance();
    
    if (luminance > 0.5) {
      // 颜色较浅（如卡通主题的青绿色），返回更深的版本
      // 使用 darken 效果而不是简单的 alpha
      return Color.fromARGB(
        255,
        (baseColor.r * 0.7).toInt(),
        (baseColor.g * 0.7).toInt(),
        (baseColor.b * 0.7).toInt(),
      );
    } else {
      // 颜色较深，直接返回
      return baseColor;
    }
  }

  /// 获取计划时间的主题颜色
  Color _getScheduledTimeColorForTheme(Color typeColor, bool isGlass) {
    if (isGlass) {
      // 玻璃主题：使用浅紫色，与 TODO 标签的紫色形成统一但更亮
      return const Color(0xFFA78BFA);
    } else if (context.isMinimalTheme) {
      // 极简主题：使用深灰色，保持黑白灰配色
      return const Color(0xFF525252);
    } else {
      // 卡通主题：使用蓝色，与 TODO 标签的青绿色形成对比
      return const Color(0xFF4A90E2);
    }
  }

  /// 获取计划时间字符串 - 显示用户友好的时间
  String _getScheduledTimeString(Record record) {
    debugPrint('[NotesScreen] 获取计划时间：id=${record.id}, scheduledTime=${record.scheduledTime}, rootTypeId=${record.rootTypeId}');
    
    if (record.scheduledTime == null) {
      debugPrint('[NotesScreen] scheduledTime 为 null，返回空字符串');
      return '';
    }
    
    debugPrint('[NotesScreen] scheduledTime 解析：${record.scheduledTime}');
    final scheduled = record.scheduledTime!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scheduledDate = DateTime(scheduled.year, scheduled.month, scheduled.day);
    final diffDays = scheduledDate.difference(today).inDays;
    
    // 格式化时间部分
    final hour = scheduled.hour;
    final minute = scheduled.minute.toString().padLeft(2, '0');
    String timeStr;
    
    if (hour == 0) {
      timeStr = '凌晨12:$minute';
    } else if (hour < 6) {
      timeStr = '凌晨$hour:$minute';
    } else if (hour < 12) {
      timeStr = '上午$hour:$minute';
    } else if (hour == 12) {
      timeStr = '中午12:$minute';
    } else if (hour < 18) {
      timeStr = '下午${hour - 12}:$minute';
    } else {
      timeStr = '晚上${hour > 18 ? hour - 12 : hour}:$minute';
    }
    
    // 根据日期差异显示不同的前缀
    String result;
    if (diffDays == 0) {
      result = '今天$timeStr';
    } else if (diffDays == 1) {
      result = '明天$timeStr';
    } else if (diffDays == 2) {
      result = '后天$timeStr';
    } else if (diffDays > 2 && diffDays < 7) {
      final weekdays = ['一', '二', '三', '四', '五', '六', '日'];
      result = '星期${weekdays[scheduled.weekday - 1]}$timeStr';
    } else {
      result = '${scheduled.month}月${scheduled.day}日$timeStr';
    }
    
    debugPrint('[NotesScreen] 计划时间字符串: $result');
    return result;
  }

  /// 构建类型标签
  Widget _buildTypeLabel(Record record, Color typeColor, {required bool isGlass}) {
    final labelText = record.rootTypeId == '0' ? 'MEDIA' : 
                      record.rootTypeId == '1' ? 'TODO' : 'NOTE';
    
    if (isGlass) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [typeColor.withAlpha(80), typeColor.withAlpha(40)],
          ),
          borderRadius: BorderRadius.circular(context.radiusSmall),
          border: Border.all(color: typeColor.withAlpha(100)),
        ),
        child: Text(
          labelText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: MinimalTheme.gray100,
          borderRadius: BorderRadius.circular(context.radiusSmall),
          border: Border.all(color: context.borderColor),
        ),
        child: Text(
          labelText,
          style: TextStyle(
            color: context.secondaryTextColor,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }
  }

  /// 构建图标按钮（统一处理玻璃和极简主题）
  Widget _buildIconButton(
    IconData icon, {
    required VoidCallback onTap,
    required Color color,
    required bool isGlass,
    bool isDelete = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: isGlass
            ? BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.withAlpha(60), color.withAlpha(30)],
                ),
                borderRadius: BorderRadius.circular(context.radiusSmall),
                border: Border.all(color: color.withAlpha(80)),
              )
            : BoxDecoration(
                color: isDelete ? MinimalTheme.gray100 : Colors.transparent,
                borderRadius: BorderRadius.circular(context.radiusSmall),
                border: Border.all(color: isDelete ? context.borderColor : Colors.transparent),
              ),
        child: Icon(
          icon,
          color: isGlass ? Colors.white : (isDelete ? context.expenseColor : context.secondaryTextColor),
          size: 18,
        ),
      ),
    );
  }

  /// 格式化完整时间：月-日 时:分
  String _formatFullTime(DateTime time) {
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$month-$day $hour:$minute';
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: context.isGlassTheme ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [GlassTheme.primaryColor.withAlpha(50), GlassTheme.secondaryColor.withAlpha(30)],
              ) : null,
              color: context.isGlassTheme ? null : (context.isMinimalTheme ? MinimalTheme.gray100 : AppTheme.primaryColor.withOpacity(0.1)),
              borderRadius: BorderRadius.circular(context.isGlassTheme ? 30 : context.radiusLarge),
              border: context.isGlassTheme 
                  ? Border.all(color: GlassTheme.primaryColor.withAlpha(80)) 
                  : (context.isMinimalTheme ? Border.all(color: context.borderColor) : null),
              boxShadow: context.isGlassTheme ? [
                BoxShadow(
                  color: GlassTheme.primaryColor.withAlpha(40),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ] : null,
            ),
            child: Icon(
              Icons.note_alt_outlined,
              size: 60,
              color: context.isGlassTheme ? Colors.white.withAlpha(200) : (context.isMinimalTheme ? context.tertiaryTextColor : AppTheme.primaryColor.withOpacity(0.5)),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _filteredRecords.isEmpty && _records.isNotEmpty
                ? '$_selectedYear年还没有笔记'
                : '还没有笔记',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: context.isMinimalTheme ? FontWeight.w600 : FontWeight.bold,
              color: context.primaryTextColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击右上角 + 按钮添加类型，\n然后开始记录你的生活点滴吧！',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 构建子类型分组视图
  Widget _buildSubTypeGroupedView(Map<String, dynamic> subTypeGroupedData) {
    if (subTypeGroupedData.isEmpty) {
      return _buildEmptyState();
    }
    
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: subTypeGroupedData.length,
      itemBuilder: (context, index) {
        final rootTypeId = subTypeGroupedData.keys.elementAt(index);
        final rootGroup = subTypeGroupedData[rootTypeId] as Map<String, dynamic>;
        final sections = rootGroup['sections'] as List<Map<String, dynamic>>;
        final typeColor = _getTypeColor(rootTypeId);
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 显示所有section（父类和子类标签）
            ...sections.map((section) => _buildSectionCard(section, typeColor)),
          ],
        );
      },
    );
  }

  /// 构建分组卡片
  Widget _buildSectionCard(Map<String, dynamic> section, Color typeColor) {
    final typeId = section['typeId'] as String;
    final typeName = section['typeName'] as String? ?? '未知类型';
    final isParent = section['isParent'] as bool;
    final records = section['records'] as List<Map<String, dynamic>>;
    
    if (records.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 类型标签
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: context.isGlassTheme ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [typeColor.withAlpha(80), typeColor.withAlpha(40)],
                  ) : null,
                  color: context.isGlassTheme ? null : (context.isMinimalTheme ? MinimalTheme.gray100 : typeColor.withAlpha(50)),
                  borderRadius: BorderRadius.circular(context.isGlassTheme ? 12 : context.radiusMedium),
                  border: context.isGlassTheme 
                      ? Border.all(color: typeColor.withAlpha(100)) 
                      : (context.isMinimalTheme ? Border.all(color: context.borderColor) : null),
                  boxShadow: context.isGlassTheme ? [
                    BoxShadow(
                      color: typeColor.withAlpha(60),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ] : null,
                ),
                child: Icon(
                  isParent ? _getTypeIcon(typeId) : Icons.label,
                  color: context.isGlassTheme ? Colors.white : (context.isMinimalTheme ? context.primaryTextColor : typeColor),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                typeName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: context.isMinimalTheme ? FontWeight.w600 : FontWeight.bold,
                  color: context.isGlassTheme ? Colors.white : (context.isMinimalTheme ? context.primaryTextColor : typeColor),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  gradient: context.isGlassTheme ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [typeColor.withAlpha(60), typeColor.withAlpha(30)],
                  ) : null,
                  color: context.isGlassTheme ? null : (context.isMinimalTheme ? MinimalTheme.gray50 : typeColor.withAlpha(40)),
                  borderRadius: BorderRadius.circular(10),
                  border: context.isGlassTheme 
                      ? Border.all(color: typeColor.withAlpha(80)) 
                      : (context.isMinimalTheme ? Border.all(color: context.borderColor) : null),
                ),
                child: Text(
                  '${records.length}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.isGlassTheme ? Colors.white : (context.isMinimalTheme ? context.secondaryTextColor : typeColor),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // 记录列表
        ...records.map((record) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: _buildRecordCardFromMap(record, typeColor),
        )),
        
        const SizedBox(height: 8),
      ],
    );
  }

  /// 从Map构建记录卡片
  Widget _buildRecordCardFromMap(Map<String, dynamic> record, Color typeColor) {
    final recordObj = Record.fromMap(record);
    
    return context.isGlassTheme 
        ? _buildNoteCard(recordObj, typeColor, isGlass: true)
        : (context.isMinimalTheme 
            ? _buildNoteCard(recordObj, typeColor, isGlass: false)
            : NoteCard(
                record: recordObj,
                onTap: () => _onRecordTap(recordObj),
                onEdit: () => _onRecordEdit(recordObj),
                onDelete: () => _onRecordDelete(recordObj),
              ));
  }

  /// 构建普通分组视图（原有的ListView逻辑）
  Widget _buildNormalGroupedView() {
    final groupedRecords = _groupRecordsByType();
    
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: groupedRecords.length,
      itemBuilder: (context, index) {
        final rootTypeId = groupedRecords.keys.elementAt(index);
        final records = groupedRecords[rootTypeId]!;
        final typeColor = _getTypeColor(rootTypeId);
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 分组标题
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: context.isGlassTheme ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [typeColor.withAlpha(80), typeColor.withAlpha(40)],
                      ) : null,
                      color: context.isGlassTheme ? null : (context.isMinimalTheme ? MinimalTheme.gray100 : typeColor.withAlpha(50)),
                      borderRadius: BorderRadius.circular(context.isGlassTheme ? 12 : context.radiusMedium),
                      border: context.isGlassTheme 
                          ? Border.all(color: typeColor.withAlpha(100)) 
                          : (context.isMinimalTheme ? Border.all(color: context.borderColor) : null),
                      boxShadow: context.isGlassTheme ? [
                        BoxShadow(
                          color: typeColor.withAlpha(60),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ] : null,
                    ),
                    child: Icon(
                      _getTypeIcon(rootTypeId),
                      color: context.isGlassTheme ? Colors.white : (context.isMinimalTheme ? context.primaryTextColor : typeColor),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _getTypeTitle(rootTypeId),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: context.isMinimalTheme ? FontWeight.w600 : FontWeight.bold,
                      color: context.isGlassTheme ? Colors.white : (context.isMinimalTheme ? context.primaryTextColor : typeColor),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      gradient: context.isGlassTheme ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [typeColor.withAlpha(60), typeColor.withAlpha(30)],
                      ) : null,
                      color: context.isGlassTheme ? null : (context.isMinimalTheme ? MinimalTheme.gray50 : typeColor.withAlpha(40)),
                      borderRadius: BorderRadius.circular(10),
                      border: context.isGlassTheme 
                          ? Border.all(color: typeColor.withAlpha(80)) 
                          : (context.isMinimalTheme ? Border.all(color: context.borderColor) : null),
                    ),
                    child: Text(
                      '${records.length}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.isGlassTheme ? Colors.white : (context.isMinimalTheme ? context.secondaryTextColor : typeColor),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // 该类型的记录列表
            ...records.map((record) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: context.isGlassTheme 
                  ? _buildNoteCard(record, typeColor, isGlass: true)
                  : (context.isMinimalTheme 
                      ? _buildNoteCard(record, typeColor, isGlass: false)
                      : NoteCard(
                          record: record,
                          onTap: () => _onRecordTap(record),
                          onEdit: () => _onRecordEdit(record),
                          onDelete: () => _onRecordDelete(record),
                        )),
            )),
          ],
        );
      },
    );
  }
}

/// 编辑记录对话框
class EditRecordDialog extends StatefulWidget {
  final Record? record;
  final VoidCallback onSuccess;
  final Function(String) onError;

  const EditRecordDialog({
    super.key,
    this.record,
    required this.onSuccess,
    required this.onError,
  });

  @override
  State<EditRecordDialog> createState() => _EditRecordDialogState();
}

class _EditRecordDialogState extends State<EditRecordDialog> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _scheduledTimeController = TextEditingController();
  
  List<RecordType> _types = [];
  String? _selectedRootTypeId;
  String? _selectedTypeId;
  bool _isLoading = false;
  bool _isLoadingTypes = true;

  final List<Map<String, dynamic>> _parentOptions = [
    {'id': RootType.media, 'name': 'MEDIA', 'color': AppTheme.primaryColor, 'icon': Icons.movie},
    {'id': RootType.todo, 'name': 'TODO', 'color': AppTheme.secondaryColor, 'icon': Icons.check_circle},
    {'id': RootType.note, 'name': 'NOTE', 'color': AppTheme.tertiaryColor, 'icon': Icons.note},
  ];

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    if (record != null) {
      _contentController.text = record.content;
      _selectedRootTypeId = record.rootTypeId;
      _selectedTypeId = record.typeId;
      _scheduledTimeController.text = _formatScheduledTimeForInput(record.scheduledTime);
    } else {
      _selectedRootTypeId = RootType.media;
      _selectedTypeId = null;
    }
    _loadTypes();
  }

  Future<void> _loadTypes() async {
    try {
      final dbTypes = await _dbService.getAllTypes();
      setState(() {
        _types = dbTypes.map((t) => RecordType.fromMap(t)).toList();
        _isLoadingTypes = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingTypes = false;
      });
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    _scheduledTimeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parentColor = _getParentColor();
    final isCreateMode = widget.record == null;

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
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                gradient: context.isGlassTheme
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [parentColor.withAlpha(80), parentColor.withAlpha(60)],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [parentColor, parentColor.withOpacity(0.8)],
                      ),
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
                    isCreateMode ? '创建记录' : '编辑记录',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '父类',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    _buildParentSelector(),
                    const SizedBox(height: AppTheme.spacingMedium),
                    Text(
                      '选择类型',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    _isLoadingTypes
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: parentColor,
                              ),
                            ),
                          )
                        : _buildTypeSelector(),
                    if (_isTodoRootType) ...[
                      const SizedBox(height: AppTheme.spacingMedium),
                      Text(
                        '\u8ba1\u5212\u65f6\u95f4',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: context.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingSmall),
                      TextField(
                        controller: _scheduledTimeController,
                        style: TextStyle(color: context.primaryTextColor),
                        decoration: InputDecoration(
                          hintText: '\u4f8b\u5982\uff1a\u660e\u5929\u4e0a\u53489\u70b9',
                          hintStyle: TextStyle(color: context.tertiaryTextColor),
                          prefixIcon: Icon(
                            Icons.schedule_outlined,
                            color: parentColor,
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
                            borderSide: BorderSide(color: parentColor),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppTheme.spacingMedium),
                    Text(
                      '内容',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    TextField(
                      controller: _contentController,
                      style: TextStyle(color: context.primaryTextColor),
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText: '请输入记录内容',
                        hintStyle: TextStyle(color: context.tertiaryTextColor),
                        prefixIcon: Icon(
                          Icons.note_outlined,
                          color: parentColor,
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
                          borderSide: BorderSide(color: parentColor),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                        backgroundColor: parentColor,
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

  Widget _buildTypeSelector() {
    final currentParentId = _selectedRootTypeId ?? RootType.media;
    final childTypes = _types.where((t) => t.parentId == currentParentId).toList();

    if (childTypes.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.isGlassTheme ? GlassTheme.glassWhite10 : context.backgroundColor,
          borderRadius: BorderRadius.circular(context.radiusMedium),
          border: Border.all(color: context.borderColor),
        ),
        child: Text(
          '无',
          style: TextStyle(color: context.secondaryTextColor),
        ),
      );
    }

    return Wrap(
      spacing: AppTheme.spacingSmall,
      runSpacing: AppTheme.spacingSmall,
      children: childTypes.map((type) {
        final isSelected = _selectedTypeId == type.id;
        final parentColor = _getParentColor();

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedTypeId = type.id;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: isSelected && context.isGlassTheme
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [parentColor.withAlpha(60), parentColor.withAlpha(30)],
                    )
                  : null,
              color: isSelected && !context.isGlassTheme
                  ? parentColor.withOpacity(0.15)
                  : context.isGlassTheme
                      ? GlassTheme.glassWhite10
                      : context.backgroundColor,
              borderRadius: BorderRadius.circular(context.radiusMedium),
              border: Border.all(
                color: isSelected
                    ? parentColor
                    : (context.isGlassTheme ? GlassTheme.borderLight : context.borderColor),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Text(
              type.name,
              style: TextStyle(
                color: context.primaryTextColor,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildParentSelector() {
    return Wrap(
      spacing: AppTheme.spacingSmall,
      runSpacing: AppTheme.spacingSmall,
      children: _parentOptions.map((option) {
        final parentId = option['id'] as String;
        final parentColor = option['color'] as Color;
        final isSelected = _selectedRootTypeId == parentId;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedRootTypeId = parentId;
              _selectedTypeId = null;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: isSelected && context.isGlassTheme
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [parentColor.withAlpha(60), parentColor.withAlpha(30)],
                    )
                  : null,
              color: isSelected && !context.isGlassTheme
                  ? parentColor.withOpacity(0.15)
                  : context.isGlassTheme
                      ? GlassTheme.glassWhite10
                      : context.backgroundColor,
              borderRadius: BorderRadius.circular(context.radiusMedium),
              border: Border.all(
                color: isSelected
                    ? parentColor
                    : (context.isGlassTheme ? GlassTheme.borderLight : context.borderColor),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  option['icon'] as IconData,
                  size: 16,
                  color: parentColor,
                ),
                const SizedBox(width: 6),
                Text(
                  option['name'] as String,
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

  Color _getParentColor() {
    final option = _parentOptions.firstWhere(
      (opt) => opt['id'] == _selectedRootTypeId,
      orElse: () => _parentOptions.first,
    );
    return option['color'] as Color;
  }

  bool get _isTodoRootType => _selectedRootTypeId == RootType.todo;

  String _formatScheduledTimeForInput(DateTime? scheduledTime) {
    if (scheduledTime == null) return '';
    final minute = scheduledTime.minute.toString().padLeft(2, '0');
    return '${scheduledTime.month}\u6708${scheduledTime.day}\u65e5 ${scheduledTime.hour}:$minute';
  }

  Future<void> _submit() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      widget.onError('请输入记录内容');
      return;
    }

    final resolvedTypeId = _selectedTypeId ?? _selectedRootTypeId;
    if (resolvedTypeId == null) {
      widget.onError('请选择类型');
      return;
    }
    setState(() {
      _isLoading = true;
    });

    try {
      var finalContent = content;
      int? scheduledTime;
      if (_isTodoRootType) {
        final scheduledTimeText = _scheduledTimeController.text.trim();
        if (scheduledTimeText.isNotEmpty) {
          final parseResult = TodoTimeParser.parse('$scheduledTimeText $content');
          final parsedContent = (parseResult['content'] as String?)?.trim();
          if (parsedContent != null && parsedContent.isNotEmpty) {
            finalContent = parsedContent;
          }
          scheduledTime = parseResult['scheduledTime'] as int?;
        }
      }

      final record = widget.record;
      if (record == null) {
        await _dbService.addRecord(
          typeId: resolvedTypeId,
          rootTypeId: _selectedRootTypeId ?? RootType.media,
          content: finalContent,
          scheduledTime: scheduledTime,
        );
      } else {
        await _dbService.updateRecord(
          id: record.id,
          typeId: resolvedTypeId,
          rootTypeId: _selectedRootTypeId ?? RootType.media,
          content: finalContent,
          scheduledTime: scheduledTime,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
      widget.onSuccess();
    } catch (e) {
      debugPrint('更新记录失败: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        widget.onError('更新失败: $e');
      }
    }
  }
}
