import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;
import 'providers/app_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/main_navigation.dart';
import 'screens/settings/settings_screen.dart';
import 'widgets/app_floating_overlay_host.dart';
import 'widgets/model_loading_dialog.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化 Sherpa-ONNX 绑定
  sherpa_onnx.initBindings();

  runApp(const VoiceAssistantApp());
}

class VoiceAssistantApp extends StatefulWidget {
  const VoiceAssistantApp({super.key});

  @override
  State<VoiceAssistantApp> createState() => _VoiceAssistantAppState();
}

class _VoiceAssistantAppState extends State<VoiceAssistantApp> {
  final AppProvider _appProvider = AppProvider();
  final ThemeProvider _themeProvider = ThemeProvider();

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _themeProvider.initTheme();
    // 异步加载模型，不阻塞 APP 启动
    _appProvider.bootstrapAppOnLaunch();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _appProvider),
        ChangeNotifierProvider.value(value: _themeProvider),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: '语音助手',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const MainNavigation(),
            builder: (context, child) {
              final appProvider = context.watch<AppProvider>();
              return AppFloatingOverlayHost(
                child: Stack(
                  children: [
                    child ?? const SizedBox.shrink(),
                    if (appProvider.isBlockingModelLoading)
                      const Positioned.fill(
                        child: ModalBarrier(
                          dismissible: false,
                          color: Colors.black54,
                        ),
                      ),
                    if (appProvider.isBlockingModelLoading)
                      Positioned.fill(
                        child: Center(
                          child: ModelLoadingDialog(
                            stage: appProvider.modelLoadingStage,
                            wakeWordEnabled: appProvider.wakeWordDesiredEnabled,
                            stageTitle: appProvider.modelLoadingStageTitle,
                            stageDescription:
                                appProvider.modelLoadingStageDescription,
                            guidanceText: appProvider.modelLoadingGuidanceText,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
            routes: {
              '/settings': (context) => const SettingsScreen(),
            },
          );
        },
      ),
    );
  }
}
