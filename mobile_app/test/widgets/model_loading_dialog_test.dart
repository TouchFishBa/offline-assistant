import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/providers/app_provider.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/widgets/model_loading_dialog.dart';

void main() {
  Widget buildTestWidget(
    ModelLoadingStage stage, {
    required bool wakeWordEnabled,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Center(
            child: ModelLoadingDialog(
              stage: stage,
              wakeWordEnabled: wakeWordEnabled,
              stageTitle: '备用标题',
              stageDescription: '备用描述',
              guidanceText:
                  '不想重复加载模型，请将 App 挂在后台不要杀进程\nApp 后台已做低功耗优化，日常使用更省电',
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('model loading dialog shows clean Chinese copy', (tester) async {
    await tester.pumpWidget(
      buildTestWidget(ModelLoadingStage.stt, wakeWordEnabled: true),
    );

    expect(find.text('正在加载 STT'), findsOneWidget);
    expect(find.text('正在准备语音识别模型，请稍候'), findsOneWidget);
    expect(find.text('正在准备语音助手'), findsOneWidget);
    expect(find.textContaining('不想重复加载模型'), findsOneWidget);
  });

  testWidgets('model loading dialog shows disabled wake copy for STT and TTS', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestWidget(ModelLoadingStage.llm, wakeWordEnabled: false),
    );

    expect(find.text('未开启唤醒功能，无需加载'), findsNWidgets(2));
  });
}
