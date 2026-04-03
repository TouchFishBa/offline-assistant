import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/screens/notes/notes_screen.dart';
import 'package:voice_assistant/providers/app_provider.dart';

import 'notes_screen_simple_test.mocks.dart';

@GenerateMocks([AppProvider])
void main() {
  group('NotesScreen 子类型分组基本测试', () {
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

    testWidgets('子类型开启时开关状态应该是开启的', (WidgetTester tester) async {
      when(mockAppProvider.showSubType).thenReturn(true);
      
      await tester.pumpWidget(createTestApp());
      
      // 验证开关状态
      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, true);
    });

    testWidgets('点击子类型开关应该调用toggleShowSubType', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      
      // 点击开关
      await tester.tap(find.byType(Switch));
      await tester.pump();
      
      // 验证toggleShowSubType被调用
      verify(mockAppProvider.toggleShowSubType()).called(1);
    });

    testWidgets('应该显示AppBar和标题', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      
      // 验证AppBar存在
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('笔记'), findsOneWidget);
    });

    testWidgets('应该显示年份筛选器', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      
      // 验证年份筛选器存在
      expect(find.byIcon(Icons.calendar_today), findsOneWidget);
      expect(find.text('全部年份'), findsOneWidget);
    });

    testWidgets('应该显示基本的根类型标题', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();
      
      // 验证根类型标题存在
      expect(find.text('媒体记录'), findsOneWidget);
      expect(find.text('待办事项'), findsOneWidget);
      expect(find.text('笔记备忘'), findsOneWidget);
    });

    testWidgets('应该显示添加按钮', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      
      // 验证添加按钮存在
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('应该正确适配不同主题', (WidgetTester tester) async {
      // 测试浅色主题
      await tester.pumpWidget(
        ChangeNotifierProvider<AppProvider>(
          create: (_) => mockAppProvider,
          child: MaterialApp(
            theme: ThemeData.light(),
            home: NotesScreen(),
          ),
        ),
      );
      
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
      
      // 清理并测试深色主题
      await tester.pumpWidget(Container());
      
      await tester.pumpWidget(
        ChangeNotifierProvider<AppProvider>(
          create: (_) => mockAppProvider,
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: NotesScreen(),
          ),
        ),
      );
      
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('应该能够下拉刷新', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();
      
      // 找到RefreshIndicator
      final refreshIndicator = find.byType(RefreshIndicator);
      expect(refreshIndicator, findsOneWidget);
      
      // 模拟下拉刷新
      await tester.fling(refreshIndicator, const Offset(0, 300), 1000);
      await tester.pump();
      
      // 验证刷新指示器仍然存在
      expect(refreshIndicator, findsOneWidget);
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
  });
}
