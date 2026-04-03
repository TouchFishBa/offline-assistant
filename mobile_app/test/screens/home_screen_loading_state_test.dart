import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/app_provider.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/screens/home/home_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_theme': 'cartoon'});
  });

  Future<void> pumpHomeScreen(
    WidgetTester tester, {
    required AppProvider appProvider,
  }) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final themeProvider = ThemeProvider();
    await themeProvider.initTheme();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppProvider>.value(value: appProvider),
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
  }

  testWidgets('keeps feedback area empty before any text command result', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(
        isModelLoaded: false,
        modelStatus: '模型加载中，请稍等',
      );

    await pumpHomeScreen(tester, appProvider: appProvider);

    expect(find.text('记账完成'), findsNothing);
    expect(find.text('已记录 1 笔支出'), findsNothing);
  });

  testWidgets('does not keep a fixed feedback placeholder height when empty', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(isModelLoaded: true, modelStatus: '模型已就绪');

    await pumpHomeScreen(tester, appProvider: appProvider);

    expect(
      find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.height == 220,
      ),
      findsNothing,
    );
  });

  testWidgets('disables submit while model is not loaded', (tester) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(
        isModelLoaded: false,
        modelStatus: '模型加载中，请稍等',
      );

    await pumpHomeScreen(tester, appProvider: appProvider);

    final iconButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.send),
    );
    expect(iconButton.onPressed, isNull);

    appProvider.debugSetHomeUiState(isModelLoaded: true, modelStatus: '模型已就绪');
    await tester.pump();

    final enabledButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.send),
    );
    expect(enabledButton.onPressed, isNotNull);
  });

  testWidgets('keeps submit enabled while processing so messages can queue', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(
        isModelLoaded: true,
        isProcessing: true,
        queueLength: 1,
        currentProcessingText: '早餐 22 元',
      );

    await pumpHomeScreen(tester, appProvider: appProvider);

    final button = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.send),
    );

    expect(button.onPressed, isNotNull);
  });

  testWidgets('shows current task and queued task count on separate rows', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(
        isModelLoaded: true,
        isProcessing: true,
        queueLength: 2,
        currentProcessingText: '早餐 22 元',
      );

    await pumpHomeScreen(tester, appProvider: appProvider);

    expect(find.text('处理中：早餐 22 元'), findsOneWidget);
    expect(find.text('队列中还有 2 条消息'), findsOneWidget);
  });

  testWidgets('uses flat text field decoration inside input shell', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(isModelLoaded: true, modelStatus: '模型已就绪');

    await pumpHomeScreen(tester, appProvider: appProvider);

    final textField = tester.widget<TextField>(find.byType(TextField));
    final decoration = textField.decoration!;

    expect(decoration.filled, isFalse);
    expect(decoration.fillColor, Colors.transparent);
    expect(decoration.border, InputBorder.none);
    expect(decoration.enabledBorder, InputBorder.none);
    expect(decoration.focusedBorder, InputBorder.none);
    expect(decoration.disabledBorder, InputBorder.none);
  });

  testWidgets('shows home command feedback card without secondary hint text', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(isModelLoaded: true, modelStatus: '模型已就绪')
      ..debugSetHomeCommandFeedback(
        HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.expense,
          title: '记账完成',
          primaryText: '已记录 1 笔支出',
          secondaryText: '早餐 · 餐饮 · 22 元',
          createdAt: DateTime(2026, 4, 2, 21, 30),
        ),
      );

    await pumpHomeScreen(tester, appProvider: appProvider);

    expect(find.text('记账完成'), findsOneWidget);
    expect(find.text('已记录 1 笔支出'), findsOneWidget);
    expect(find.text('早餐 · 餐饮 · 22 元'), findsNothing);
  });

  testWidgets('dismisses home command feedback when close button is tapped', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(isModelLoaded: true, modelStatus: '模型已就绪')
      ..debugSetHomeCommandFeedback(
        HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.query,
          title: '查询结果',
          primaryText: '今天共支出 88 元',
          secondaryText: '共 3 笔',
          createdAt: DateTime(2026, 4, 2, 21, 31),
        ),
      );

    await pumpHomeScreen(tester, appProvider: appProvider);
    final closeButton = tester.widgetList<IconButton>(
      find.widgetWithIcon(IconButton, Icons.close_rounded),
    ).last;
    closeButton.onPressed!.call();
    await tester.pumpAndSettle();

    expect(find.text('查询结果'), findsNothing);
    expect(appProvider.homeCommandFeedback, isNull);
  });

  testWidgets('shows up to two home command notifications at the same time', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(isModelLoaded: true, modelStatus: 'ready')
      ..debugSetHomeCommandFeedbacks([
        HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.expense,
          title: '第一条',
          primaryText: '第一条结果',
          createdAt: DateTime(2026, 4, 2, 22, 10, 0),
        ),
        HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.query,
          title: '第二条',
          primaryText: '第二条结果',
          createdAt: DateTime(2026, 4, 2, 22, 10, 1),
        ),
      ]);

    await pumpHomeScreen(tester, appProvider: appProvider);

    expect(find.text('第一条'), findsOneWidget);
    expect(find.text('第二条'), findsOneWidget);
  });

  testWidgets('keeps only the latest two home command notifications', (
    tester,
  ) async {
    final appProvider = AppProvider()
      ..debugSetHomeUiState(isModelLoaded: true, modelStatus: 'ready')
      ..debugSetHomeCommandFeedbacks([
        HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.expense,
          title: '第一条',
          primaryText: '第一条结果',
          createdAt: DateTime(2026, 4, 2, 22, 11, 0),
        ),
        HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.query,
          title: '第二条',
          primaryText: '第二条结果',
          createdAt: DateTime(2026, 4, 2, 22, 11, 1),
        ),
        HomeCommandFeedback(
          kind: HomeCommandFeedbackKind.note,
          title: '第三条',
          primaryText: '第三条结果',
          createdAt: DateTime(2026, 4, 2, 22, 11, 2),
        ),
      ]);

    await pumpHomeScreen(tester, appProvider: appProvider);

    expect(find.text('第一条'), findsNothing);
    expect(find.text('第二条'), findsOneWidget);
    expect(find.text('第三条'), findsOneWidget);
  });
}
