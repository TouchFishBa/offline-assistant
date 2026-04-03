import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/theme_extension.dart';
import '../../theme/glass_theme.dart';
import '../../theme/minimal_theme.dart';
import '../../models/record_type.dart';
import '../../models/keyword.dart';
import '../../services/database_service.dart';
import '../../providers/app_provider.dart';
import '../../widgets/themed_segmented_selector.dart';

const List<String> _rootTypeDisplayOrder = [
  RootType.media,
  RootType.todo,
  RootType.note,
  RootType.account,
];

const Map<String, String> _rootTypeDisplayNames = {
  RootType.media: '媒体',
  RootType.todo: '待办',
  RootType.note: '笔记',
  RootType.account: '账本',
};

List<Map<String, dynamic>> buildRootTypeOptions() => [
      {
        'id': RootType.media,
        'name': _rootTypeDisplayNames[RootType.media]!,
        'color': AppTheme.primaryColor,
        'icon': Icons.movie,
      },
      {
        'id': RootType.todo,
        'name': _rootTypeDisplayNames[RootType.todo]!,
        'color': AppTheme.secondaryColor,
        'icon': Icons.check_circle,
      },
      {
        'id': RootType.note,
        'name': _rootTypeDisplayNames[RootType.note]!,
        'color': AppTheme.tertiaryColor,
        'icon': Icons.note,
      },
      {
        'id': RootType.account,
        'name': _rootTypeDisplayNames[RootType.account]!,
        'color': Colors.purple,
        'icon': Icons.account_balance_wallet,
      },
    ];

String displayRootTypeName(String rootTypeId, [String? fallback]) {
  return _rootTypeDisplayNames[rootTypeId] ?? fallback ?? rootTypeId;
}

/// 类型管理页面
/// 用于管理记录类型（MEDIA、TODO、NOTE）及其子类型
class TypeManagementScreen extends StatefulWidget {
  const TypeManagementScreen({super.key});

  @override
  State<TypeManagementScreen> createState() => _TypeManagementScreenState();
}

class _TypeManagementScreenState extends State<TypeManagementScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<RecordType> _types = [];
  List<Keyword> _keywords = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 从数据库加载类型
      final dbTypes = await _dbService.getAllTypes();
      final types = dbTypes.map((t) => RecordType.fromMap(t)).toList();

      // 加载关键词
      final dbKeywords = await _dbService.getAllKeywords();
      final keywords = dbKeywords.map((k) => Keyword.fromMap(k)).toList();

      setState(() {
        _types = types;
        _keywords = keywords;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('加载数据失败: $e');
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('加载数据失败: $e');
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
          backgroundColor: context.expenseColor,
        ),
      );
    } catch (e) {
      debugPrint('显示错误提示失败: $e');
    }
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
          backgroundColor: context.incomeColor,
        ),
      );
    } catch (e) {
      debugPrint('显示成功提示失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content = Scaffold(
      backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme) ? Colors.transparent : context.backgroundColor,
      appBar: AppBar(
        title: Text('类型管理', style: context.titleStyle),
        backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme) ? Colors.transparent : context.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: context.primaryTextColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _isLoading ? _buildLoadingState() : _buildTypeList(),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );

    // 根据主题设置背景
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

  /// 构建加载状态
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: context.primaryColor),
          const SizedBox(height: 16),
          Text('加载中...', style: TextStyle(color: context.secondaryTextColor)),
        ],
      ),
    );
  }

  /// 构建类型列表（按父类分组）
  Widget _buildTypeList() {
    // 获取根类型
    final rootTypes = _types.where((t) => t.isRoot).toList();
    rootTypes.sort((a, b) {
      final indexA = _rootTypeDisplayOrder.indexOf(a.id);
      final indexB = _rootTypeDisplayOrder.indexOf(b.id);
      return indexA.compareTo(indexB);
    });

    if (rootTypes.isEmpty) {
      return Center(
        child: Text('暂无类型数据', style: TextStyle(color: context.secondaryTextColor)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      itemCount: rootTypes.length,
      itemBuilder: (context, index) {
        final rootType = rootTypes[index];
        final childTypes = _types.where((t) => t.parentId == rootType.id).toList();

        return _buildRootTypeCard(rootType, childTypes);
      },
    );
  }

  /// 构建根类型卡片
  Widget _buildRootTypeCard(RecordType rootType, List<RecordType> childTypes) {
    // 根据根类型获取颜色
    final Color typeColor = _getRootTypeColor(rootType.id);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      decoration: context.getCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 根类型标题
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMedium,
              vertical: AppTheme.spacingSmall,
            ),
            decoration: BoxDecoration(
              gradient: context.isGlassTheme
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [typeColor.withAlpha(80), typeColor.withAlpha(40)],
                    )
                  : null,
              color: context.isGlassTheme ? null : typeColor.withOpacity(0.15),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(context.radiusMedium),
                topRight: Radius.circular(context.radiusMedium),
              ),
              border: context.isGlassTheme
                  ? Border(bottom: BorderSide(color: GlassTheme.borderLight))
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: typeColor,
                    shape: BoxShape.circle,
                    boxShadow: context.isGlassTheme ? [
                      BoxShadow(
                        color: typeColor.withAlpha(100),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ] : null,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Text(
                  displayRootTypeName(rootType.id, rootType.name),
                  style: TextStyle(
                    color: context.isGlassTheme ? Colors.white : typeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingSmall,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.isGlassTheme
                        ? GlassTheme.glassWhite20
                        : typeColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(context.radiusSmall),
                    border: context.isGlassTheme
                        ? Border.all(color: GlassTheme.borderLight)
                        : null,
                  ),
                  child: Text(
                    '${childTypes.length} 个子类型',
                    style: TextStyle(
                      color: context.isGlassTheme ? GlassTheme.textSecondary : typeColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 子类型列表
          if (childTypes.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              child: Text(
                '暂无子类型',
                style: TextStyle(
                  color: context.secondaryTextColor,
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: childTypes.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: context.borderColor,
              ),
              itemBuilder: (context, index) {
                final childType = childTypes[index];
                final typeKeywords = _keywords
                    .where((k) => k.typeId == childType.id)
                    .map((k) => k.keyword)
                    .toList();

                return _buildChildTypeItem(childType, typeKeywords, typeColor);
              },
            ),
        ],
      ),
    );
  }

  /// 构建子类型项
  Widget _buildChildTypeItem(
    RecordType childType,
    List<String> keywords,
    Color parentColor,
  ) {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  childType.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: context.primaryTextColor,
                  ),
                ),
                if (keywords.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spacingSmall),
                  Wrap(
                    spacing: AppTheme.spacingXSmall,
                    runSpacing: AppTheme.spacingXSmall,
                    children: keywords.map((keyword) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          gradient: context.isGlassTheme
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [parentColor.withAlpha(60), parentColor.withAlpha(30)],
                                )
                              : null,
                          color: context.isGlassTheme ? null : parentColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(context.radiusSmall),
                          border: Border.all(
                            color: context.isGlassTheme
                                ? parentColor.withAlpha(80)
                                : parentColor.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          keyword,
                          style: TextStyle(
                            color: context.isGlassTheme ? Colors.white : parentColor,
                            fontSize: 12,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.edit_outlined,
              color: context.isGlassTheme ? GlassTheme.primaryLight : parentColor,
              size: 20,
            ),
            onPressed: () => _showEditTypeDialog(childType, keywords),
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: context.expenseColor,
              size: 20,
            ),
            onPressed: () => _showDeleteConfirmation(childType),
          ),
        ],
      ),
    );
  }

  /// 显示编辑类型对话框
  void _showEditTypeDialog(RecordType type, List<String> existingKeywords) {
    final currentContext = context;
    showDialog(
      context: context,
      builder: (_) => EditTypeDialog(
        type: type,
        existingKeywords: existingKeywords,
        onSuccess: () {
          _loadData();
          _showSuccessSnackBar('类型已更新');
          if (!mounted) return;
          try {
            Provider.of<AppProvider>(currentContext, listen: false).notifyDataChanged();
          } catch (e) {
            debugPrint('通知数据更新失败: $e');
          }
        },
        onError: (message) => _showErrorSnackBar(message),
      ),
    ).then((_) {
      if (mounted) {
        _loadData();
      }
    });
  }

  /// 显示删除确认对话框
  void _showDeleteConfirmation(RecordType type) {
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
          '确定要删除子类型"${type.name}"吗？\n\n注意：删除后将同时删除该类型关联的所有关键词，并将其中的数据归还至根分类下。',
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
              await _deleteType(type);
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

  /// 删除类型
  Future<void> _deleteType(RecordType type) async {
    try {
      // 先删除关联的关键词
      await _dbService.deleteKeywordsByTypeId(type.id);
      
      // 重新分配记录到根类型
      await _dbService.reassignRecordsToRootType(type.id);

      // 如果是账本类型，删除对应分类并处理孤立交易
      if (type.parentId == RootType.account) {
        await _dbService.handleOrphanedTransactions(type.id);
        await _dbService.deleteCategory(type.id);
      }
      
      // 再删除类型
      final result = await _dbService.deleteType(type.id);

      if (result > 0) {
        if (mounted) {
          setState(() {
            _types.removeWhere((t) => t.id == type.id);
            _keywords.removeWhere((k) => k.typeId == type.id);
          });
        }
        _loadData();
        _showSuccessSnackBar('类型"${type.name}"已删除');
        if (mounted) {
          try {
            Provider.of<AppProvider>(context, listen: false).notifyDataChanged();
          } catch (e) {
            debugPrint('通知数据更新失败: $e');
          }
        }
      } else {
        _showErrorSnackBar('删除失败，请重试');
      }
    } catch (e) {
      debugPrint('删除类型失败: $e');
      _showErrorSnackBar('删除失败: $e');
    }
  }

  /// 构建底部添加按钮
  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      decoration: BoxDecoration(
        color: context.isGlassTheme ? GlassTheme.backgroundMid : context.backgroundColor,
        border: context.isGlassTheme
            ? Border(top: BorderSide(color: GlassTheme.glassWhite10))
            : null,
        boxShadow: context.isGlassTheme
            ? [
                BoxShadow(
                  color: Colors.black.withAlpha(50),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: _showAddTypeDialog,
            icon: const Icon(Icons.add_rounded, size: 24),
            label: const Text(
              '添加新类型',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.isGlassTheme
                  ? GlassTheme.primaryColor
                  : (context.isMinimalTheme ? MinimalTheme.textPrimary : AppTheme.primaryColor),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.radiusMedium),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 显示添加类型对话框
  void _showAddTypeDialog() {
    final currentContext = context;
    showDialog(
      context: context,
      builder: (_) => AddTypeDialog(
        onSuccess: () {
          _loadData();
          _showSuccessSnackBar('类型已添加');
          if (!mounted) return;
          try {
            Provider.of<AppProvider>(currentContext, listen: false).notifyDataChanged();
          } catch (e) {
            debugPrint('通知数据更新失败: $e');
          }
        },
        onError: (message) => _showErrorSnackBar(message),
      ),
    ).then((_) {
      if (mounted) {
        _loadData();
      }
    });
  }

  /// 获取根类型对应的颜色
  Color _getRootTypeColor(String rootTypeId) {
    switch (rootTypeId) {
      case RootType.media:
        return AppTheme.primaryColor; // 活力橙
      case RootType.todo:
        return AppTheme.secondaryColor; // 天空蓝
      case RootType.note:
        return AppTheme.tertiaryColor; // 青草绿
      case RootType.account:
        return Colors.purple; // 账本紫色
      default:
        return AppTheme.primaryColor;
    }
  }
}

/// 编辑类型对话框
class EditTypeDialog extends StatefulWidget {
  final RecordType type;
  final List<String> existingKeywords;
  final VoidCallback onSuccess;
  final Function(String) onError;

  const EditTypeDialog({
    super.key,
    required this.type,
    required this.existingKeywords,
    required this.onSuccess,
    required this.onError,
  });

  @override
  State<EditTypeDialog> createState() => _EditTypeDialogState();
}

class _EditTypeDialogState extends State<EditTypeDialog> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _keywordsController = TextEditingController();

  bool _isLoading = false;
  List<String> _duplicateKeywords = [];
  List<Keyword> _allKeywords = [];
  List<RecordType> _existingTypes = [];

  // 父类选项
  final List<Map<String, dynamic>> _parentOptions = buildRootTypeOptions();

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.type.name;
    _keywordsController.text = widget.existingKeywords.join('，');
    _loadAllKeywords();
  }

  Future<void> _loadAllKeywords() async {
    try {
      final dbKeywords = await _dbService.getAllKeywords();
      final dbTypes = await _dbService.getAllTypes();
      setState(() {
        _allKeywords = dbKeywords
            .map((k) => Keyword.fromMap(k))
            .where((k) => k.typeId != widget.type.id)
            .toList();
        _existingTypes = dbTypes.map((t) => RecordType.fromMap(t)).toList();
      });
    } catch (e) {
      debugPrint('加载关键词失败: $e');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _keywordsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parentColor = _getParentColor();

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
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
                    child: const Icon(
                      Icons.edit_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingSmall),
                  const Text(
                    '编辑子类型',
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
                    // 所属父类（只读显示）
                    Text(
                      '所属父类',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    _buildParentDisplay(parentColor),
                    const SizedBox(height: AppTheme.spacingMedium),
                    // 子类名称
                    Text(
                      '子类名称',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    TextField(
                      controller: _nameController,
                      style: TextStyle(color: context.primaryTextColor),
                      decoration: InputDecoration(
                        hintText: '请输入子类名称',
                        hintStyle: TextStyle(color: context.tertiaryTextColor),
                        prefixIcon: Icon(
                          Icons.label_outline,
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
                    const SizedBox(height: AppTheme.spacingMedium),
                    // 关键词
                    Text(
                      '关键词',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    TextField(
                      controller: _keywordsController,
                      style: TextStyle(color: context.primaryTextColor),
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: '输入关键词，用中文逗号"，"分隔',
                        hintStyle: TextStyle(color: context.tertiaryTextColor),
                        prefixIcon: Icon(
                          Icons.tag,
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

  /// 构建父类显示
  Widget _buildParentDisplay(Color color) {
    final parentOption = _parentOptions.firstWhere(
      (opt) => opt['id'] == widget.type.parentId,
      orElse: () => _parentOptions.first,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.isGlassTheme ? GlassTheme.glassWhite10 : context.backgroundColor,
        borderRadius: BorderRadius.circular(context.radiusMedium),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          Icon(
            parentOption['icon'] as IconData,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            parentOption['name'] as String,
            style: TextStyle(
              color: context.primaryTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Color _getParentColor() {
    final option = _parentOptions.firstWhere(
      (opt) => opt['id'] == widget.type.parentId,
      orElse: () => _parentOptions.first,
    );
    return option['color'] as Color;
  }

  /// 提交表单
  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      widget.onError('请输入分类/子类名称');
      return;
    }

    setState(() {
      _isLoading = true;
    });
    final navigator = Navigator.of(context);

    try {
      // 1. 检查关键词冲突
      final keywordsText = _keywordsController.text.trim();
      List<String> newKeywords = [];
      if (keywordsText.isNotEmpty) {
        newKeywords = keywordsText
            .split('，')
            .map((k) => k.trim())
            .where((k) => k.isNotEmpty)
            .toList();
      }

      final conflicts = <Keyword, String>{}; // 关键词 -> 原类型名称
      for (final keyword in newKeywords) {
        final existing = _allKeywords.firstWhere(
          (k) => k.keyword.toLowerCase() == keyword.toLowerCase(),
          orElse: () => Keyword(typeId: '', keyword: ''),
        );

        if (existing.typeId.isNotEmpty && existing.typeId != widget.type.id) {
          final oldType = _existingTypes.firstWhere(
            (t) => t.id == existing.typeId,
            orElse: () => RecordType(name: '未知类型'),
          );
          conflicts[existing] = oldType.name;
        }
      }

      if (conflicts.isNotEmpty) {
        if (!mounted) return;
        final conflictDetails = <Map<String, dynamic>>[];
        for (final entry in conflicts.entries) {
          final linkedCount = widget.type.parentId == RootType.account
              ? await _dbService.countTransactionsByKeyword(
                  keyword: entry.key.keyword,
                  sourceCategoryId: entry.key.typeId,
                )
              : await _dbService.countRecordsByKeyword(
                  keyword: entry.key.keyword,
                  sourceTypeId: entry.key.typeId,
                );
          conflictDetails.add({
            'keyword': entry.key.keyword,
            'oldTypeName': entry.value,
            'linkedCount': linkedCount,
          });
        }

        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('关键词已存在'),
            content: SingleChildScrollView(
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    color: dialogContext.primaryTextColor,
                    fontSize: 16,
                    height: 1.4,
                  ),
                  children: [
                    const TextSpan(text: '以下关键词已存在于其他类型下，确认后将移动至当前类型：\n\n'),
                    ...conflictDetails.expand((detail) => [
                      TextSpan(text: '• ${detail['keyword']} (原: ${detail['oldTypeName']})\n\n'),
                      TextSpan(
                        text: '已关联 ${detail['linkedCount']} 条历史数据，确认后将一起迁移',
                        style: TextStyle(
                          color: dialogContext.expenseColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const TextSpan(text: '\n\n'),
                    ]),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('取消'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('确定'),
              ),
            ],
          ),
        );

        if (confirmed != true) {
          setState(() {
            _isLoading = false;
          });
          return;
        }

        // 处理移动冲突关键词
        for (final entry in conflicts.entries) {
          if (widget.type.parentId == RootType.account) {
            await _dbService.reassignTransactionsByKeyword(
              keyword: entry.key.keyword,
              targetCategoryId: widget.type.id,
              sourceCategoryId: entry.key.typeId,
            );
          } else if (widget.type.parentId != null) {
            await _dbService.reassignRecordsByKeyword(
              keyword: entry.key.keyword,
              targetTypeId: widget.type.id,
              targetRootTypeId: widget.type.parentId!,
              sourceTypeId: entry.key.typeId,
            );
          }
          await _dbService.deleteKeyword(entry.key.id);
          _allKeywords.removeWhere((k) => k.id == entry.key.id);
        }
      }

      // 2. 更新类型名称
      await _dbService.updateType(
        id: widget.type.id,
        name: name,
      );

      // 如果是账本分类，同步更新 categories 表
      if (widget.type.parentId == RootType.account) {
        await _dbService.updateCategory(
          id: widget.type.id,
          name: name,
        );
      }

      // 3. 处理关键词更新
      // 先删除旧的关键词
      await _dbService.deleteKeywordsByTypeId(widget.type.id);

      // 添加新的关键词
      for (final keyword in newKeywords) {
        await _dbService.addKeyword(
          typeId: widget.type.id,
          keyword: keyword,
        );
      }

      // 4. 智能历史回填
      for (final keyword in newKeywords) {
        // A. 处理交易记录 (Account)
        if (widget.type.parentId == RootType.account) {
          final uncategorized = await _dbService.findUncategorizedTransactionsByKeyword(keyword);
          if (uncategorized.isNotEmpty) {
            if(!mounted) return;
            final confirmRelink = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('发现历史未分类交易'),
                content: Text('发现 ${uncategorized.length} 条备注中包含 "$keyword" 的未分类交易，是否自动归入该分类？'),
                actions: [
                  TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('取消')),
                  ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('确定')),
                ]
              )
            );

            if (confirmRelink == true) {
              final transactionIds = uncategorized.map((t) => t['id'] as String).toList();
              await _dbService.bulkUpdateTransactionCategory(transactionIds, widget.type.id);
            }
          }
        } 
        // B. 处理普通记录 (MEDIA/TODO/NOTE)
        else {
          final rootTypeId = widget.type.parentId;
          if (rootTypeId != null) {
            final uncategorized = await _dbService.findUncategorizedRecordsByKeyword(keyword, rootTypeId);
            if (uncategorized.isNotEmpty) {
              if(!mounted) return;
              final confirmRelink = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('发现历史未分类记录'),
                  content: Text('发现 ${uncategorized.length} 条内容中包含 "$keyword" 的未分类记录，是否自动归入该分类？'),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('取消')),
                    ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('确定')),
                  ]
                )
              );

              if (confirmRelink == true) {
                final recordIds = uncategorized.map((t) => t['id'] as String).toList();
                await _dbService.bulkUpdateRecordType(recordIds, widget.type.id);
              }
            }
          }
        }
      }

      if (mounted && navigator.canPop()) {
        navigator.pop();
      }
      try {
        widget.onSuccess();
      } catch (callbackError) {
        debugPrint('更新成功回调失败: $callbackError');
      }
    } catch (e) {
      debugPrint('更新类型失败: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        widget.onError('更新失败: $e');
      }
    }
  }
}

/// 添加类型对话框
class AddTypeDialog extends StatefulWidget {
  final VoidCallback onSuccess;
  final Function(String) onError;

  const AddTypeDialog({
    super.key,
    required this.onSuccess,
    required this.onError,
  });

  @override
  State<AddTypeDialog> createState() => _AddTypeDialogState();
}

class _AddTypeDialogState extends State<AddTypeDialog> {
  final DatabaseService _dbService = DatabaseService();

  // 父类选项
  final List<Map<String, dynamic>> _parentOptions = buildRootTypeOptions();

  // 选中的父类
  String _selectedParentId = RootType.media;
  String? _transactionType; // 收入/支出

  // 输入控制器
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _keywordsController = TextEditingController();

  // 现有类型数据
  List<RecordType> _existingTypes = [];
  List<Keyword> _existingKeywords = [];

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool get _showLegacyAccountTypeDropdown => false;

  @override
  void initState() {
    super.initState();
    _loadExistingData();
  }

  Future<void> _loadExistingData() async {
    try {
      final dbTypes = await _dbService.getAllTypes();
      final dbKeywords = await _dbService.getAllKeywords();

      setState(() {
        _existingTypes = dbTypes.map((t) => RecordType.fromMap(t)).toList();
        _existingKeywords = dbKeywords.map((k) => Keyword.fromMap(k)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _keywordsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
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
                          ? Border.all(color: GlassTheme.glassWhite30)
                          : null,
                    ),
                    child: const Icon(
                      Icons.add_circle_outline,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingSmall),
                  const Text(
                    '添加新类型',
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
                    // 父类选择
                    Text(
                      '选择父类',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    _buildParentSelector(),
                    const SizedBox(height: AppTheme.spacingMedium),
                    // 子类名称
                    Text(
                      _selectedParentId == RootType.account ? '分类名称' : '子类名称',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    TextField(
                      controller: _nameController,
                      style: TextStyle(color: context.primaryTextColor),
                      decoration: InputDecoration(
                        hintText: _selectedParentId == RootType.account ? '请输入分类名称' : '请输入子类名称',
                        hintStyle: TextStyle(color: context.tertiaryTextColor),
                        prefixIcon: Icon(
                          Icons.label_outline,
                          color: _getSelectedParentColor(),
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
                          borderSide: BorderSide(color: _getSelectedParentColor()),
                        ),
                      ),
                    ),
                    // 交易类型选择
                    if (_selectedParentId == RootType.account) ...[
                      const SizedBox(height: AppTheme.spacingMedium),
                      Text(
                        '账本类型',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: context.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingSmall),
                      ThemedSegmentedSelector<String>(
                        value: _transactionType ?? 'expense',
                        options: [
                          ThemedSegmentedOption<String>(
                            value: 'expense',
                            label: '支出',
                            icon: Icons.arrow_upward_rounded,
                            color: context.expenseColor,
                            description: '日常消费、付款扣款',
                          ),
                          ThemedSegmentedOption<String>(
                            value: 'income',
                            label: '收入',
                            icon: Icons.arrow_downward_rounded,
                            color: context.incomeColor,
                            description: '工资入账、退款回血',
                          ),
                        ],
                        onChanged: (value) => setState(() => _transactionType = value),
                      ),
                      if (_showLegacyAccountTypeDropdown)
                        DropdownButtonFormField<String>(
                        value: _transactionType,
                        items: const [
                          DropdownMenuItem(value: 'expense', child: Text('支出')),
                          DropdownMenuItem(value: 'income', child: Text('收入')),
                        ],
                        onChanged: (value) => setState(() => _transactionType = value),
                        decoration: InputDecoration(
                          hintText: '请选择账本类型',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(context.radiusMedium),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(context.radiusMedium),
                            borderSide: BorderSide(color: context.borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(context.radiusMedium),
                            borderSide: BorderSide(color: _getSelectedParentColor()),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppTheme.spacingMedium),
                    // 关键词
                    Text(
                      '关键词',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    TextField(
                      controller: _keywordsController,
                      style: TextStyle(color: context.primaryTextColor),
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: '输入关键词，用中文逗号"，"分隔',
                        hintStyle: TextStyle(color: context.tertiaryTextColor),
                        prefixIcon: Icon(
                          Icons.tag,
                          color: _getSelectedParentColor(),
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
                          borderSide: BorderSide(color: _getSelectedParentColor()),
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
                      onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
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
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: context.isGlassTheme
                            ? GlassTheme.primaryColor
                            : (context.isMinimalTheme ? MinimalTheme.textPrimary : AppTheme.primaryColor),
                        foregroundColor: Colors.white,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('确定'),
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

  /// 构建父类选择器
  Widget _buildParentSelector() {
    return Row(
      children: _parentOptions.map((option) {
        final isSelected = _selectedParentId == option['id'];
        final color = option['color'] as Color;

        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedParentId = option['id'] as String;
                if (_selectedParentId == RootType.account) {
                  _transactionType ??= 'expense';
                } else {
                  _transactionType = null;
                }
              });
            },
            child: Container(
              margin: EdgeInsets.only(
                right: option == _parentOptions.last ? 0 : AppTheme.spacingSmall,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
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
              child: Column(
                children: [
                  Icon(
                    option['icon'] as IconData,
                    color: color,
                    size: 24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    option['name'] as String,
                    style: TextStyle(
                      color: context.isGlassTheme ? Colors.white : color,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// 获取当前选中父类的颜色
  Color _getSelectedParentColor() {
    final option = _parentOptions.firstWhere(
      (opt) => opt['id'] == _selectedParentId,
    );
    return option['color'] as Color;
  }

  /// 提交表单
  Future<void> _submit() async {
    // 表单验证
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      widget.onError('请输入分类/子类名称');
      return;
    }

    if (_selectedParentId == RootType.account && _transactionType == null) {
      widget.onError('请选择账本类型');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    final navigator = Navigator.of(context);

    try {
      // 1. 查找是否存在同名类型
      RecordType? existingType;
      for (var type in _existingTypes) {
        if (type.name.toLowerCase() == name.toLowerCase() && type.parentId == _selectedParentId) {
          existingType = type;
          break;
        }
      }

      String typeId;
      if (existingType != null) {
        typeId = existingType.id;
      } else {
        // 创建新类型
        typeId = await _dbService.createType(
          name: name,
          parentId: _selectedParentId,
        );
        _existingTypes.add(RecordType(id: typeId, name: name, parentId: _selectedParentId));

        // 如果是账本，同步创建分类
        if (_selectedParentId == RootType.account) {
          await _dbService.createCategoryWithId(typeId, name, _transactionType!);
        }
      }

      // 2. 检查关键词冲突
      final keywordsText = _keywordsController.text.trim();
      List<String> newKeywords = [];
      if (keywordsText.isNotEmpty) {
        newKeywords = keywordsText
            .split('，')
            .map((k) => k.trim())
            .where((k) => k.isNotEmpty)
            .toList();
      }

      final conflicts = <Keyword, String>{}; // 关键词 -> 原类型名称
      for (final keyword in newKeywords) {
        final existing = _existingKeywords.firstWhere(
          (k) => k.keyword.toLowerCase() == keyword.toLowerCase(),
          orElse: () => Keyword(typeId: '', keyword: ''),
        );

        if (existing.typeId.isNotEmpty && existing.typeId != typeId) {
          final oldType = _existingTypes.firstWhere(
            (t) => t.id == existing.typeId,
            orElse: () => RecordType(name: '未知类型'),
          );
          conflicts[existing] = oldType.name;
        }
      }

      if (conflicts.isNotEmpty) {
        if (!mounted) return;
        final conflictDetails = <Map<String, dynamic>>[];
        for (final entry in conflicts.entries) {
          final linkedCount = _selectedParentId == RootType.account
              ? await _dbService.countTransactionsByKeyword(
                  keyword: entry.key.keyword,
                  sourceCategoryId: entry.key.typeId,
                )
              : await _dbService.countRecordsByKeyword(
                  keyword: entry.key.keyword,
                  sourceTypeId: entry.key.typeId,
                );
          conflictDetails.add({
            'keyword': entry.key.keyword,
            'oldTypeName': entry.value,
            'linkedCount': linkedCount,
          });
        }

        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('关键词已存在'),
            content: SingleChildScrollView(
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    color: dialogContext.primaryTextColor,
                    fontSize: 16,
                    height: 1.4,
                  ),
                  children: [
                    const TextSpan(text: '以下关键词已存在于其他类型下，确认后将移动至当前类型：\n\n'),
                    ...conflictDetails.expand((detail) => [
                      TextSpan(text: '• ${detail['keyword']} (原: ${detail['oldTypeName']})\n\n'),
                      TextSpan(
                        text: '已关联 ${detail['linkedCount']} 条历史数据，确认后将一起迁移',
                        style: TextStyle(
                          color: dialogContext.expenseColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const TextSpan(text: '\n\n'),
                    ]),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('取消'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('确定'),
              ),
            ],
          ),
        );

        if (confirmed != true) {
          setState(() {
            _isSubmitting = false;
          });
          return;
        }

        // 处理移动冲突关键词
        for (final entry in conflicts.entries) {
          if (_selectedParentId == RootType.account) {
            await _dbService.reassignTransactionsByKeyword(
              keyword: entry.key.keyword,
              targetCategoryId: typeId,
              sourceCategoryId: entry.key.typeId,
            );
          } else {
            await _dbService.reassignRecordsByKeyword(
              keyword: entry.key.keyword,
              targetTypeId: typeId,
              targetRootTypeId: _selectedParentId,
              sourceTypeId: entry.key.typeId,
            );
          }
          await _dbService.deleteKeyword(entry.key.id);
          _existingKeywords.removeWhere((k) => k.id == entry.key.id);
        }
      }

      // 3. 添加关键词（去重）
      for (final keyword in newKeywords) {
        final isAlreadyExists = _existingKeywords.any(
          (k) => k.keyword.toLowerCase() == keyword.toLowerCase() && k.typeId == typeId,
        );
        if (!isAlreadyExists) {
          await _dbService.addKeyword(
            typeId: typeId,
            keyword: keyword,
          );
        }
      }

      // 4. 智能历史回填
      for (final keyword in newKeywords) {
        // A. 处理交易记录 (Account)
        if (_selectedParentId == RootType.account) {
          final uncategorized = await _dbService.findUncategorizedTransactionsByKeyword(keyword);
          if (uncategorized.isNotEmpty) {
            if(!mounted) return;
            final confirmRelink = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('发现历史未分类交易'),
                content: Text('发现 ${uncategorized.length} 条备注中包含 "$keyword" 的未分类交易，是否自动归入该分类？'),
                actions: [
                  TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('取消')),
                  ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('确定')),
                ]
              )
            );

            if (confirmRelink == true) {
              final transactionIds = uncategorized.map((t) => t['id'] as String).toList();
              await _dbService.bulkUpdateTransactionCategory(transactionIds, typeId);
            }
          }
        } 
        // B. 处理普通记录 (MEDIA/TODO/NOTE)
        else {
          final rootTypeId = _selectedParentId;
          final uncategorized = await _dbService.findUncategorizedRecordsByKeyword(keyword, rootTypeId);
          if (uncategorized.isNotEmpty) {
            if(!mounted) return;
            final confirmRelink = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('发现历史未分类记录'),
                content: Text('发现 ${uncategorized.length} 条内容中包含 "$keyword" 的未分类记录，是否自动归入该分类？'),
                actions: [
                  TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('取消')),
                  ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('确定')),
                ]
              )
            );

            if (confirmRelink == true) {
              final recordIds = uncategorized.map((t) => t['id'] as String).toList();
              await _dbService.bulkUpdateRecordType(recordIds, typeId);
            }
          }
        }
      }

      // 先关闭对话框，再调用回调
      if (mounted && navigator.canPop()) {
        navigator.pop();
      }
      // 在对话框关闭后再调用回调，避免 context 问题
      try {
        widget.onSuccess();
      } catch (callbackError) {
        debugPrint('提交成功回调失败: $callbackError');
      }
    } catch (e) {
      debugPrint('提交类型失败: $e');
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        widget.onError('提交失败: $e');
      }
    }
  }
}
