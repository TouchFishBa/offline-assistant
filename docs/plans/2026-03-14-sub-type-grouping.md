# 子类型细分功能实现计划

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 在笔记页面实现子类型细分功能，用户可以通过开关控制是否显示子类型分组，保持现有UI样式

**Architecture:** 在AppProvider中添加子类型分组状态管理，在NotesScreen中实现子类型分组视图，保持原有主题样式

**Tech Stack:** Flutter, Provider, SQLite, 主题扩展系统

---

### Task 1: 在AppProvider中添加子类型分组状态

**Files:**
- Modify: `lib/providers/app_provider.dart:87-90`

**Step 1: 添加子类型分组数据字段**

```dart
// 在 _showSubType 字段后添加
Map<String, dynamic> _subTypeGroupedData = {};
```

**Step 2: 添加getter方法**

```dart
/// 获取子类型分组数据
Map<String, dynamic> get subTypeGroupedData => _subTypeGroupedData;
```

**Step 3: 实现子类型分组数据加载方法**

```dart
/// 加载子类型分组数据
Future<void> _loadSubTypeGroupedData() async {
  try {
    final allRecords = await _databaseService.getAllRecords();
    final allTypes = await _databaseService.getAllTypes();
    final allKeywords = await _databaseService.getAllKeywords();
    
    // 按rootTypeId分组
    final groupedData = <String, dynamic>{};
    
    for (final rootTypeId in ['0', '1', '2']) {
      final rootRecords = allRecords.where((r) => r['root_type_id'] == rootTypeId).toList();
      final childTypes = allTypes.where((t) => t['parent_id'] == rootTypeId).toList();
      
      final sections = <Map<String, dynamic>>[];
      
      // 添加父类型section（包含没有子类型的记录）
      final parentRecords = rootRecords.where((r) => r['type_id'] == rootTypeId).toList();
      if (parentRecords.isNotEmpty) {
        sections.add({
          'typeId': rootTypeId,
          'typeName': _getRootTypeName(rootTypeId),
          'isParent': true,
          'records': parentRecords,
        });
      }
      
      // 添加子类型sections
      for (final childType in childTypes) {
        final childTypeId = childType['id'] as String;
        final childRecords = rootRecords.where((r) => r['type_id'] == childTypeId).toList();
        
        if (childRecords.isNotEmpty) {
          sections.add({
            'typeId': childTypeId,
            'typeName': childType['name'] as String,
            'isParent': false,
            'records': childRecords,
          });
        }
      }
      
      if (sections.isNotEmpty) {
        groupedData[rootTypeId] = {
          'rootTypeId': rootTypeId,
          'sections': sections,
        };
      }
    }
    
    _subTypeGroupedData = groupedData;
    notifyListeners();
  } catch (e) {
    debugPrint('[AppProvider] 加载子类型分组数据失败: $e');
  }
}
```

**Step 4: 修改toggleShowSubType方法**

```dart
/// 切换子类型显示开关
void toggleShowSubType() {
  _showSubType = !_showSubType;
  if (_showSubType) {
    _loadSubTypeGroupedData();
  }
  notifyListeners();
}
```

**Step 5: 添加辅助方法**

```dart
/// 获取根类型名称
String _getRootTypeName(String rootTypeId) {
  switch (rootTypeId) {
    case '0': return '媒体记录';
    case '1': return '待办事项';
    case '2': return '笔记备忘';
    default: return '其他';
  }
}
```

**Step 6: 测试AppProvider状态管理**

Run: `flutter test test/providers/app_provider_test.dart`
Expected: PASS

**Step 7: 提交AppProvider更改**

```bash
git add lib/providers/app_provider.dart
git commit -m "feat: add sub-type grouping state management"
```

---

### Task 2: 在NotesScreen中实现子类型分组视图

**Files:**
- Modify: `lib/screens/notes/notes_screen.dart:580-620`

**Step 1: 修改build方法中的子类型视图调用**

```dart
// 替换现有的 _buildSubTypeCards 调用
child: showSubType 
    ? _buildSubTypeGroupedView(appProvider.subTypeGroupedData)
    : _buildNormalGroupedView(),
```

**Step 2: 实现子类型分组视图方法**

```dart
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
```

**Step 3: 实现分组卡片方法**

```dart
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
```

**Step 4: 实现从Map构建记录卡片的方法**

```dart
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
```

**Step 5: 测试子类型分组视图**

Run: `flutter run`
Expected: 应用启动，子类型开关正常工作

**Step 6: 提交NotesScreen更改**

```bash
git add lib/screens/notes/notes_screen.dart
git commit -m "feat: implement sub-type grouped view"
```

---

### Task 3: 测试和验证功能

**Files:**
- Test: `test/screens/notes_screen_test.dart`
- Test: `test/providers/app_provider_test.dart`

**Step 1: 编写AppProvider测试**

```dart
void main() {
  group('AppProvider SubType Grouping', () {
    late AppProvider appProvider;
    
    setUp(() {
      appProvider = AppProvider();
    });
    
    test('toggleShowSubType should change state and load data', () async {
      expect(appProvider.showSubType, false);
      
      await appProvider.toggleShowSubType();
      
      expect(appProvider.showSubType, true);
      expect(appProvider.subTypeGroupedData, isNotEmpty);
    });
  });
}
```

**Step 2: 编写NotesScreen测试**

```dart
void main() {
  group('NotesScreen SubType View', () {
    testWidgets('should show sub-type grouped view when toggle is on', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppProvider(),
          child: MaterialApp(home: NotesScreen()),
        ),
      );
      
      // 初始状态应该显示普通视图
      expect(find.byType(ListView), findsOneWidget);
      
      // 点击开关
      await tester.tap(find.byType(Switch));
      await tester.pump();
      
      // 应该显示子类型分组视图
      expect(find.byKey(Key('sub-type-grouped-view')), findsOneWidget);
    });
  });
}
```

**Step 3: 运行测试**

Run: `flutter test`
Expected: 所有测试通过

**Step 4: 手动测试功能**

1. 启动应用
2. 进入笔记页面
3. 确认默认显示普通分组视图
4. 打开子类型开关
5. 确认显示子类型分组视图
6. 确认样式与现有主题一致

**Step 5: 提交测试文件**

```bash
git add test/
git commit -m "test: add sub-type grouping tests"
```

---

### Task 4: 优化和文档

**Files:**
- Create: `docs/features/sub-type-grouping.md`
- Modify: `README.md`

**Step 1: 编写功能文档**

```markdown
# 子类型细分功能

## 功能描述
在笔记页面中，用户可以通过开关控制是否显示子类型细分视图。

## 使用方法
1. 进入笔记页面
2. 点击右上角的"子类型"开关
3. 开关关闭时：显示按根类型分组的普通视图
4. 开关开启时：显示按子类型分组的详细视图

## 技术实现
- AppProvider管理子类型分组状态和数据
- NotesScreen渲染不同的视图
- 保持现有主题样式
```

**Step 2: 更新README**

```markdown
## 功能特性
- ✅ 笔记管理
- ✅ 子类型细分
- ✅ 主题切换
- ✅ 数据同步
```

**Step 3: 最终测试**

Run: `flutter run`
Expected: 完整功能正常工作

**Step 4: 提交文档**

```bash
git add docs/ README.md
git commit -m "docs: add sub-type grouping documentation"
```

---

## 验收标准

1. ✅ AppProvider正确管理子类型状态
2. ✅ NotesScreen正确渲染子类型分组视图
3. ✅ 保持现有UI样式和主题
4. ✅ 开关控制功能正常
5. ✅ 数据分组逻辑正确
6. ✅ 测试覆盖完整
7. ✅ 文档清晰完整

## 下一步

功能实现完成后，可以考虑：
- 添加子类型筛选功能
- 优化大数据量的性能
- 添加子类型管理界面
