import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/screens/notes/notes_screen.dart';
import 'package:voice_assistant/providers/app_provider.dart';
import 'package:voice_assistant/models/record.dart';

import 'notes_screen_test.mocks.dart';

@GenerateMocks([AppProvider])
void main() {
  group('NotesScreen 子类型分组测试', () {
    late MockAppProvider mockAppProvider;

    setUp(() {
      mockAppProvider = MockAppProvider();
      
      // 设置默认的mock行为
      when(mockAppProvider.showSubType).thenReturn(false);
      when(mockAppProvider.subTypeGroupedData).thenReturn({});
      when(mockAppProvider.dataVersion).thenReturn(1);
    });

    Widget createTestApp() {
      return ChangeNotifierProvider<AppProvider>(
        create: (_) => mockAppProvider,
        child: MaterialApp(
          home: NotesScreen(),
        ),
      );
    }

    testWidgets('应该显示子类型开关', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      
      // 验证子类型开关存在
      expect(find.text('子类型'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('子类型开关初始状态应该是关闭的', (WidgetTester tester) async {
      when(mockAppProvider.showSubType).thenReturn(false);
      
      await tester.pumpWidget(createTestApp());
      
      // 验证开关状态
      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, false);
    });

    testWidgets('点击子类型开关应该调用toggleShowSubType', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      
      // 点击开关
      await tester.tap(find.byType(Switch));
      await tester.pump();
      
      // 验证toggleShowSubType被调用
      verify(mockAppProvider.toggleShowSubType()).called(1);
    });

    testWidgets('子类型开启时应该显示子类型分组视图', (WidgetTester tester) async {
      // 模拟子类型分组数据
      final mockSubTypeData = {
        '0': {
          'rootTypeId': '0',
          'sections': [
            {
              'typeId': '0',
              'typeName': '媒体记录',
              'isParent': true,
              'records': [
                {
                  'id': '1',
                  'type_id': '0',
                  'root_type_id': '0',
                  'content': '测试媒体记录',
                  'created_at': DateTime.now().millisecondsSinceEpoch,
                }
              ],
            },
            {
              'typeId': '3',
              'typeName': '图片',
              'isParent': false,
              'records': [
                {
                  'id': '2',
                  'type_id': '3',
                  'root_type_id': '0',
                  'content': '测试图片记录',
                  'created_at': DateTime.now().millisecondsSinceEpoch,
                }
              ],
            },
          ],
        },
      };

      when(mockAppProvider.showSubType).thenReturn(true);
      when(mockAppProvider.subTypeGroupedData).thenReturn(mockSubTypeData);

      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // 验证子类型分组视图的内容
      expect(find.text('媒体记录'), findsOneWidget);
      expect(find.text('图片'), findsOneWidget);
      expect(find.text('测试媒体记录'), findsOneWidget);
      expect(find.text('测试图片记录'), findsOneWidget);
    });

    testWidgets('子类型关闭时应该显示普通分组视图', (WidgetTester tester) async {
      when(mockAppProvider.showSubType).thenReturn(false);
      when(mockAppProvider.subTypeGroupedData).thenReturn({});

      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // 验证显示的是普通分组视图（应该包含根类型标题）
      expect(find.text('媒体记录'), findsOneWidget);
      expect(find.text('待办事项'), findsOneWidget);
      expect(find.text('笔记备忘'), findsOneWidget);
    });

    testWidgets('空数据时应该显示空状态', (WidgetTester tester) async {
      when(mockAppProvider.showSubType).thenReturn(true);
      when(mockAppProvider.subTypeGroupedData).thenReturn({});

      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // 验证空状态显示
      expect(find.text('还没有记录'), findsOneWidget);
      expect(find.text('点击右上角 + 按钮添加类型'), findsOneWidget);
    });

    group('子类型分组卡片测试', () {
      testWidgets('应该正确显示类型标签', (WidgetTester tester) async {
        final mockSubTypeData = {
          '0': {
            'rootTypeId': '0',
            'sections': [
              {
                'typeId': '0',
                'typeName': '媒体记录',
                'isParent': true,
                'records': [],
              },
            ],
          },
        };

        when(mockAppProvider.showSubType).thenReturn(true);
        when(mockAppProvider.subTypeGroupedData).thenReturn(mockSubTypeData);

        await tester.pumpWidget(createTestApp());
        await tester.pumpAndSettle();

        // 验证类型标签显示
        expect(find.text('媒体记录'), findsOneWidget);
        expect(find.text('0'), findsOneWidget); // 记录数量
      });

      testWidgets('应该正确显示记录数量', (WidgetTester tester) async {
        final mockSubTypeData = {
          '0': {
            'rootTypeId': '0',
            'sections': [
              {
                'typeId': '0',
                'typeName': '媒体记录',
                'isParent': true,
                'records': [
                  {'id': '1', 'content': '记录1'},
                  {'id': '2', 'content': '记录2'},
                ],
              },
            ],
          },
        };

        when(mockAppProvider.showSubType).thenReturn(true);
        when(mockAppProvider.subTypeGroupedData).thenReturn(mockSubTypeData);

        await tester.pumpWidget(createTestApp());
        await tester.pumpAndSettle();

        // 验证记录数量显示
        expect(find.text('2'), findsOneWidget);
      });

      testWidgets('空记录的section应该被隐藏', (WidgetTester tester) async {
        final mockSubTypeData = {
          '0': {
            'rootTypeId': '0',
            'sections': [
              {
                'typeId': '0',
                'typeName': '媒体记录',
                'isParent': true,
                'records': [], // 空记录
              },
              {
                'typeId': '3',
                'typeName': '图片',
                'isParent': false,
                'records': [
                  {'id': '1', 'content': '图片记录'},
                ],
              },
            ],
          },
        };

        when(mockAppProvider.showSubType).thenReturn(true);
        when(mockAppProvider.subTypeGroupedData).thenReturn(mockSubTypeData);

        await tester.pumpWidget(createTestApp());
        await tester.pumpAndSettle();

        // 验证空记录的section被隐藏
        expect(find.text('媒体记录'), findsNothing); // 空记录的section应该被隐藏
        expect(find.text('图片'), findsOneWidget); // 有记录的section应该显示
      });
    });

    group('主题适配测试', () {
      testWidgets('应该正确适配不同主题', (WidgetTester tester) async {
        // 测试不同主题下的显示
        for (final theme in [ThemeData.light(), ThemeData.dark()]) {
          await tester.pumpWidget(
            ChangeNotifierProvider<AppProvider>(
              create: (_) => mockAppProvider,
              child: MaterialApp(
                theme: theme,
                home: NotesScreen(),
              ),
            ),
          );
          
          await tester.pumpAndSettle();
          
          // 验证基本元素存在
          expect(find.byType(AppBar), findsOneWidget);
          expect(find.byType(Switch), findsOneWidget);
          expect(find.text('子类型'), findsOneWidget);
          
          // 清理
          await tester.pumpWidget(Container());
        }
      });
    });

    group('交互测试', () {
      testWidgets('应该能够切换子类型显示', (WidgetTester tester) async {
        when(mockAppProvider.showSubType).thenReturn(false);
        
        await tester.pumpWidget(createTestApp());
        
        // 验证初始状态
        final switchWidget = tester.widget<Switch>(find.byType(Switch));
        expect(switchWidget.value, false);
        
        // 点击开关
        await tester.tap(find.byType(Switch));
        await tester.pump();
        
        // 验证toggleShowSubType被调用
        verify(mockAppProvider.toggleShowSubType()).called(1);
      });

      testWidgets('应该能够下拉刷新', (WidgetTester tester) async {
        await tester.pumpWidget(createTestApp());
        await tester.pumpAndSettle();
        
        // 找到RefreshIndicator并下拉
        final refreshIndicator = find.byType(RefreshIndicator);
        expect(refreshIndicator, findsOneWidget);
        
        // 模拟下拉刷新
        await tester.fling(refreshIndicator, const Offset(0, 300), 1000);
        await tester.pumpAndSettle();
        
        // 验证刷新指示器出现
        expect(find.byType(RefreshIndicator), findsOneWidget);
      });
    });
  });
}
