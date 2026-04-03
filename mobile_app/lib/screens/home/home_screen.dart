import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/glass_theme.dart';
import '../../theme/theme_extension.dart';
import '../../theme/warm_night_theme.dart';
import '../../theme/girlish_theme.dart';
import '../../widgets/model_loading_dialog.dart';
import '../../widgets/voice_recorder_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _textController = TextEditingController();
  final Map<int, Timer> _feedbackDismissTimers = {};
  final Map<int, Timer> _feedbackRemovalTimers = {};
  final List<_HomeFeedbackOverlayEntry> _overlayFeedbacks = [];
  String _lastFeedbackSignature = '';

  @override
  void dispose() {
    for (final timer in _feedbackDismissTimers.values) {
      timer.cancel();
    }
    for (final timer in _feedbackRemovalTimers.values) {
      timer.cancel();
    }
    _textController.dispose();
    super.dispose();
  }

  Future<void> _restartWakeWordService(AppProvider appProvider) async {
    try {
      await appProvider.startWakeWordService();
      debugPrint('[HomeScreen] 唤醒服务已重新启动');
    } catch (e) {
      debugPrint('[HomeScreen] 重新启动唤醒服务失败: $e');
    }
  }

  Future<void> _sendMessage(String text) async {
    final normalized = text.trim();
    if (normalized.isEmpty) return;

    final appProvider = Provider.of<AppProvider>(context, listen: false);
    await appProvider.sendHomeTextMessage(normalized);
    _textController.clear();
  }

  void _syncHomeFeedbackStack(AppProvider appProvider) {
    final feedbacks = appProvider.homeCommandFeedbacks;
    final signature = feedbacks
        .map((feedback) => feedback.createdAt.microsecondsSinceEpoch)
        .join('|');

    _syncFeedbackDismissTimers(appProvider, feedbacks);

    if (_lastFeedbackSignature == signature) {
      return;
    }

    _lastFeedbackSignature = signature;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyOverlayFeedbacks(feedbacks);
    });
  }

  void _syncFeedbackDismissTimers(
    AppProvider appProvider,
    List<HomeCommandFeedback> feedbacks,
  ) {
    final activeIds = feedbacks
        .map((feedback) => feedback.createdAt.microsecondsSinceEpoch)
        .toSet();

    final staleIds = _feedbackDismissTimers.keys
        .where((id) => !activeIds.contains(id))
        .toList(growable: false);
    for (final id in staleIds) {
      _feedbackDismissTimers.remove(id)?.cancel();
    }

    for (final feedback in feedbacks) {
      final id = feedback.createdAt.microsecondsSinceEpoch;
      _feedbackDismissTimers.putIfAbsent(
        id,
        () => Timer(const Duration(seconds: 4), () {
          if (!mounted) return;
          Provider.of<AppProvider>(
            context,
            listen: false,
          ).dismissHomeCommandFeedback(feedback.createdAt);
        }),
      );
    }
  }

  void _applyOverlayFeedbacks(List<HomeCommandFeedback> feedbacks) {
    final targetIds = feedbacks
        .map((feedback) => feedback.createdAt.microsecondsSinceEpoch)
        .toSet();

    bool needsSetState = false;

    for (final entry in _overlayFeedbacks) {
      final id = entry.feedback.createdAt.microsecondsSinceEpoch;
      if (!targetIds.contains(id) && entry.visible) {
        entry.visible = false;
        needsSetState = true;
        _feedbackRemovalTimers[id]?.cancel();
        _feedbackRemovalTimers[id] = Timer(const Duration(milliseconds: 240), () {
          if (!mounted) return;
          setState(() {
            _overlayFeedbacks.removeWhere(
              (candidate) =>
                  candidate.feedback.createdAt.microsecondsSinceEpoch == id,
            );
          });
          _feedbackRemovalTimers.remove(id)?.cancel();
        });
      }
    }

    final exitingEntries = _overlayFeedbacks
        .where(
          (entry) =>
              !entry.visible &&
              !targetIds.contains(entry.feedback.createdAt.microsecondsSinceEpoch),
        )
        .toList(growable: false);

    final activeEntries = <_HomeFeedbackOverlayEntry>[];
    final newlyAddedIds = <int>[];

    for (final feedback in feedbacks) {
      final id = feedback.createdAt.microsecondsSinceEpoch;
      final existingIndex = _overlayFeedbacks.indexWhere(
        (entry) => entry.feedback.createdAt.microsecondsSinceEpoch == id,
      );

      if (existingIndex >= 0) {
        final existing = _overlayFeedbacks[existingIndex];
        existing.feedback = feedback;
        activeEntries.add(existing);
      } else {
        activeEntries.add(
          _HomeFeedbackOverlayEntry(feedback: feedback, visible: false),
        );
        newlyAddedIds.add(id);
        needsSetState = true;
      }
    }

    final reordered = <_HomeFeedbackOverlayEntry>[
      ...exitingEntries,
      ...activeEntries,
    ];

    final sameLength = reordered.length == _overlayFeedbacks.length;
    final sameOrder = sameLength &&
        List.generate(reordered.length, (index) => index).every((index) {
          return reordered[index].feedback.createdAt ==
                  _overlayFeedbacks[index].feedback.createdAt &&
              reordered[index].visible == _overlayFeedbacks[index].visible;
        });

    if (needsSetState || !sameOrder) {
      setState(() {
        _overlayFeedbacks
          ..clear()
          ..addAll(reordered);
      });
    }

    if (newlyAddedIds.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          for (final entry in _overlayFeedbacks) {
            final id = entry.feedback.createdAt.microsecondsSinceEpoch;
            if (newlyAddedIds.contains(id)) {
              entry.visible = true;
            }
          }
        });
      });
    }
  }

  Future<void> _showVoiceInputDialog() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);

    try {
      await appProvider.stopWakeWordService();
      debugPrint('[HomeScreen] 唤醒服务已停止');
    } catch (e) {
      debugPrint('[HomeScreen] 停止唤醒服务失败: $e');
    }

    final hasPermission = await appProvider.checkAndRequestPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('需要录音权限才能使用语音识别')),
        );
      }
      await _restartWakeWordService(appProvider);
      return;
    }

    if (!appProvider.isSenseVoiceInitialized) {
      final navigator = Navigator.of(context, rootNavigator: true);
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) {
            return PopScope(
              canPop: false,
              child: Consumer<AppProvider>(
                builder: (context, provider, _) {
                  return ModelLoadingDialog(
                    stage: provider.modelLoadingStage == ModelLoadingStage.idle
                        ? ModelLoadingStage.stt
                        : provider.modelLoadingStage,
                    wakeWordEnabled: provider.wakeWordEnabled,
                    stageTitle: '正在加载 STT',
                    stageDescription: '正在准备语音识别模型，请稍候',
                    guidanceText:
                        '这是首页语音输入前的模型准备过程，仅在语音识别模型尚未初始化时出现。',
                  );
                },
              ),
            );
          },
        ),
      );

      final ready = await appProvider.ensureSenseVoiceReadyForManualInput();

      if (navigator.mounted && navigator.canPop()) {
        navigator.pop();
      }

      if (!ready) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                appProvider.voicePreparationErrorMessage ?? '语音识别初始化失败',
              ),
            ),
          );
        }
        await _restartWakeWordService(appProvider);
        return;
      }
    }

    if (!appProvider.isSenseVoiceInitialized) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('语音识别初始化失败')),
        );
      }
      await _restartWakeWordService(appProvider);
      return;
    }

    final success = await appProvider.startListening(autoStopEnabled: false);
    if (!success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('开始录音失败，请重试')),
        );
      }
      await _restartWakeWordService(appProvider);
      return;
    }

    if (!mounted) return;

    showVoiceRecorderDialog(
      context: context,
      statusStream: appProvider.speechStatusStream,
      textStream: appProvider.speechTextStream,
      onStop: () async {
        final result = await appProvider.stopListeningAndRecognize();
        return result;
      },
      onComplete: () {
        final result = appProvider.recognizedText.trim();
        if (mounted) {
          Navigator.of(context).pop();
          if (result.isNotEmpty) {
            _textController.text = result;
            _textController.selection = TextSelection.fromPosition(
              TextPosition(offset: _textController.text.length),
            );
          }
        }
        _restartWakeWordService(appProvider);
      },
      onCancel: () {
        appProvider.stopListening();
        Navigator.of(context).pop();
        _restartWakeWordService(appProvider);
      },
    );
  }

  void _navigateToSettings() {
    Navigator.of(context).pushNamed('/settings');
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        _syncHomeFeedbackStack(appProvider);
        return Scaffold(
          extendBodyBehindAppBar: context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme,
          backgroundColor: context.backgroundColor,
          appBar: AppBar(
            backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
                ? Colors.transparent
                : context.backgroundColor,
            elevation: 0,
            leading: IconButton(
              onPressed: _navigateToSettings,
              icon: Icon(Icons.settings, color: context.primaryTextColor),
              tooltip: '设置',
            ),
            title: Text('首页', style: context.titleStyle),
          ),
          body: Container(
            decoration: context.isGlassTheme
                ? const BoxDecoration(gradient: GlassTheme.backgroundGradient)
                : context.isWarmNightTheme
                    ? const BoxDecoration(gradient: WarmNightTheme.backgroundGradient)
                    : context.isGirlishTheme
                        ? const BoxDecoration(gradient: GirlishTheme.backgroundGradient)
                        : BoxDecoration(color: context.backgroundColor),
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: SizedBox.expand(
                    child: Stack(
                      children: [
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: _showVoiceInputDialog,
                                child: Stack(
                                  children: [
                                    Container(
                                      width: 80,
                                      height: 80,
                                      decoration: context
                                          .getIconContainerDecoration(
                                            isCircle: true,
                                          ),
                                      child: Icon(
                                        Icons.smart_toy,
                                        size: 40,
                                        color: context.primaryColor,
                                      ),
                                    ),
                                    if (appProvider.isProcessing)
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Container(
                                          width: 20,
                                          height: 20,
                                          decoration: BoxDecoration(
                                            color: Colors.orange,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                          ),
                                          child: const Padding(
                                            padding: EdgeInsets.all(2),
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (appProvider.isProcessing ||
                                  appProvider.queueLength > 0) ...[
                                const SizedBox(height: 16),
                                _buildQueueStatusSection(context, appProvider),
                              ],
                              const SizedBox(height: 24),
                              Text(
                                appProvider.isProcessing
                                    ? '正在处理语音指令'
                                    : '点击图标语音输入',
                                style: context.bodyStyle.copyWith(
                                  color: context.secondaryTextColor,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 32),
                              _buildInputBar(context, appProvider),
                            ],
                          ),
                        ),
                        _buildHomeNotificationOverlay(context, appProvider),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(BuildContext context, AppProvider appProvider) {
    if (appProvider.isProcessing || appProvider.queueLength > 0) {
      final text = appProvider.currentProcessingText.isNotEmpty
          ? '处理中：${appProvider.currentProcessingText}'
          : '队列中还有 ${appProvider.queueLength} 条消息';
      return _buildInfoBadge(context, color: Colors.orange, text: text);
    }

    return const SizedBox.shrink();
  }

  Widget _buildHomeNotificationOverlay(
    BuildContext context,
    AppProvider appProvider,
  ) {
    if (_overlayFeedbacks.isEmpty) {
      return const SizedBox.shrink();
    }

    final entries = _overlayFeedbacks.reversed.toList(growable: false);
    const cardHeight = 118.0;
    const gap = 12.0;

    return Positioned.fill(
      child: IgnorePointer(
        ignoring: false,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var index = 0; index < entries.length; index++)
              AnimatedPositioned(
                key: ValueKey(
                  'home-feedback-${entries[index].feedback.createdAt.microsecondsSinceEpoch}',
                ),
                duration: const Duration(milliseconds: 380),
                curve: entries[index].visible
                    ? Curves.easeOutCubic
                    : Curves.easeInCubic,
                top: entries[index].visible
                    ? 8 + (cardHeight + gap) * index
                    : -cardHeight - 24,
                left: 0,
                right: 0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 280),
                  curve: entries[index].visible
                      ? Curves.easeOutCubic
                      : Curves.easeInCubic,
                  opacity: entries[index].visible ? 1 : 0,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 380),
                    curve: entries[index].visible
                        ? Curves.easeOutCubic
                        : Curves.easeInCubic,
                    offset: entries[index].visible
                        ? Offset.zero
                        : const Offset(0, -0.34),
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 320),
                      curve: entries[index].visible
                          ? Curves.easeOutBack
                          : Curves.easeInCubic,
                      scale: entries[index].visible ? 1 : 0.92,
                      child: Align(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: _buildHomeFeedbackCard(
                            context,
                            appProvider,
                            entries[index].feedback,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeFeedbackCard(
    BuildContext context,
    AppProvider appProvider,
    HomeCommandFeedback feedback,
  ) {
    final style = _resolveFeedbackStyle(context, feedback.kind);
    final isGlass = context.isGlassTheme;

    return Container(
      key: ValueKey('${feedback.kind.name}-${feedback.createdAt.millisecondsSinceEpoch}'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: isGlass ? style.background.withValues(alpha: 0.34) : style.background,
        borderRadius: BorderRadius.circular(context.isMinimalTheme ? 20 : 22),
        border: Border.all(
          color: style.border,
          width: context.isMinimalTheme ? 1.4 : 1.1,
        ),
        boxShadow: isGlass
            ? null
            : [
                BoxShadow(
                  color: style.accent.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: style.iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(style.icon, color: style.accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  feedback.title,
                  style: context.titleStyle.copyWith(
                    fontSize: 17,
                    color: style.accent,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                padding: EdgeInsets.zero,
                onPressed: () =>
                    appProvider.dismissHomeCommandFeedback(feedback.createdAt),
                icon: Icon(Icons.close_rounded, color: style.accent, size: 18),
                tooltip: '关闭',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            feedback.primaryText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.bodyStyle.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: context.primaryTextColor,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  _HomeFeedbackStyle _resolveFeedbackStyle(
    BuildContext context,
    HomeCommandFeedbackKind kind,
  ) {
    // 暖夜主题使用深色卡片背景 + 对应强调色
    if (context.isWarmNightTheme) {
      switch (kind) {
        case HomeCommandFeedbackKind.expense:
          return _HomeFeedbackStyle(
            accent: WarmNightTheme.primaryColor,
            background: WarmNightTheme.cardHighlight,
            border: WarmNightTheme.primaryColor.withOpacity(0.35),
            iconBackground: WarmNightTheme.primaryColor.withOpacity(0.18),
            icon: Icons.wallet_rounded,
          );
        case HomeCommandFeedbackKind.income:
          return _HomeFeedbackStyle(
            accent: WarmNightTheme.incomeColor,
            background: WarmNightTheme.cardHighlight,
            border: WarmNightTheme.incomeColor.withOpacity(0.35),
            iconBackground: WarmNightTheme.incomeColor.withOpacity(0.18),
            icon: Icons.trending_up_rounded,
          );
        case HomeCommandFeedbackKind.note:
          return _HomeFeedbackStyle(
            accent: const Color(0xFF60A5FA),
            background: WarmNightTheme.cardHighlight,
            border: const Color(0xFF60A5FA).withOpacity(0.35),
            iconBackground: const Color(0xFF60A5FA).withOpacity(0.18),
            icon: Icons.edit_note_rounded,
          );
        case HomeCommandFeedbackKind.todo:
          return _HomeFeedbackStyle(
            accent: WarmNightTheme.incomeColor,
            background: WarmNightTheme.cardHighlight,
            border: WarmNightTheme.incomeColor.withOpacity(0.35),
            iconBackground: WarmNightTheme.incomeColor.withOpacity(0.18),
            icon: Icons.event_note_rounded,
          );
        case HomeCommandFeedbackKind.query:
        case HomeCommandFeedbackKind.lookup:
          return _HomeFeedbackStyle(
            accent: const Color(0xFFA78BFA),
            background: WarmNightTheme.cardHighlight,
            border: const Color(0xFFA78BFA).withOpacity(0.35),
            iconBackground: const Color(0xFFA78BFA).withOpacity(0.18),
            icon: Icons.search_rounded,
          );
        case HomeCommandFeedbackKind.error:
          return _HomeFeedbackStyle(
            accent: WarmNightTheme.expenseColor,
            background: WarmNightTheme.cardHighlight,
            border: WarmNightTheme.expenseColor.withOpacity(0.35),
            iconBackground: WarmNightTheme.expenseColor.withOpacity(0.18),
            icon: Icons.error_outline_rounded,
          );
        case HomeCommandFeedbackKind.success:
          return _HomeFeedbackStyle(
            accent: WarmNightTheme.primaryColor,
            background: WarmNightTheme.cardHighlight,
            border: WarmNightTheme.primaryColor.withOpacity(0.35),
            iconBackground: WarmNightTheme.primaryColor.withOpacity(0.18),
            icon: Icons.check_circle_outline_rounded,
          );
      }
    }

    // 少女粉主题使用淡粉背景 + 强调色
    if (context.isGirlishTheme) {
      switch (kind) {
        case HomeCommandFeedbackKind.expense:
          return _HomeFeedbackStyle(
            accent: GirlishTheme.primaryColor,
            background: GirlishTheme.cardHighlight,
            border: GirlishTheme.primaryColor.withOpacity(0.25),
            iconBackground: GirlishTheme.primaryColor.withOpacity(0.12),
            icon: Icons.wallet_rounded,
          );
        case HomeCommandFeedbackKind.income:
          return _HomeFeedbackStyle(
            accent: GirlishTheme.incomeColor,
            background: const Color(0xFFEAF9F6),
            border: GirlishTheme.incomeColor.withOpacity(0.25),
            iconBackground: GirlishTheme.incomeColor.withOpacity(0.12),
            icon: Icons.trending_up_rounded,
          );
        case HomeCommandFeedbackKind.note:
          return _HomeFeedbackStyle(
            accent: GirlishTheme.secondaryColor,
            background: const Color(0xFFF5EDFF),
            border: GirlishTheme.secondaryColor.withOpacity(0.25),
            iconBackground: GirlishTheme.secondaryColor.withOpacity(0.12),
            icon: Icons.edit_note_rounded,
          );
        case HomeCommandFeedbackKind.todo:
          return _HomeFeedbackStyle(
            accent: GirlishTheme.incomeColor,
            background: const Color(0xFFEAF9F6),
            border: GirlishTheme.incomeColor.withOpacity(0.25),
            iconBackground: GirlishTheme.incomeColor.withOpacity(0.12),
            icon: Icons.event_note_rounded,
          );
        case HomeCommandFeedbackKind.query:
        case HomeCommandFeedbackKind.lookup:
          return _HomeFeedbackStyle(
            accent: GirlishTheme.secondaryColor,
            background: const Color(0xFFF5EDFF),
            border: GirlishTheme.secondaryColor.withOpacity(0.25),
            iconBackground: GirlishTheme.secondaryColor.withOpacity(0.12),
            icon: Icons.search_rounded,
          );
        case HomeCommandFeedbackKind.error:
          return _HomeFeedbackStyle(
            accent: GirlishTheme.expenseColor,
            background: const Color(0xFFFFEFEF),
            border: GirlishTheme.expenseColor.withOpacity(0.25),
            iconBackground: GirlishTheme.expenseColor.withOpacity(0.12),
            icon: Icons.error_outline_rounded,
          );
        case HomeCommandFeedbackKind.success:
          return _HomeFeedbackStyle(
            accent: GirlishTheme.primaryColor,
            background: GirlishTheme.cardHighlight,
            border: GirlishTheme.primaryColor.withOpacity(0.25),
            iconBackground: GirlishTheme.primaryColor.withOpacity(0.12),
            icon: Icons.check_circle_outline_rounded,
          );
      }
    }

    switch (kind) {
      case HomeCommandFeedbackKind.expense:
        return const _HomeFeedbackStyle(
          accent: Color(0xFFFF8C42),
          background: Color(0xFFFFF3E8),
          border: Color(0xFFFFC28E),
          iconBackground: Color(0xFFFFE4CC),
          icon: Icons.wallet_rounded,
        );
      case HomeCommandFeedbackKind.income:
        return const _HomeFeedbackStyle(
          accent: Color(0xFF12A594),
          background: Color(0xFFEAF9F6),
          border: Color(0xFF9BDED5),
          iconBackground: Color(0xFFD6F3EE),
          icon: Icons.trending_up_rounded,
        );
      case HomeCommandFeedbackKind.note:
        return const _HomeFeedbackStyle(
          accent: Color(0xFF4C8DF6),
          background: Color(0xFFEEF4FF),
          border: Color(0xFFB9D0FF),
          iconBackground: Color(0xFFDDE8FF),
          icon: Icons.edit_note_rounded,
        );
      case HomeCommandFeedbackKind.todo:
        return const _HomeFeedbackStyle(
          accent: Color(0xFF35A79C),
          background: Color(0xFFEAF8F6),
          border: Color(0xFFA7DED8),
          iconBackground: Color(0xFFD8F0ED),
          icon: Icons.event_note_rounded,
        );
      case HomeCommandFeedbackKind.query:
      case HomeCommandFeedbackKind.lookup:
        return const _HomeFeedbackStyle(
          accent: Color(0xFF7B6FF6),
          background: Color(0xFFF2EFFF),
          border: Color(0xFFC9C1FF),
          iconBackground: Color(0xFFE4DEFF),
          icon: Icons.search_rounded,
        );
      case HomeCommandFeedbackKind.error:
        return const _HomeFeedbackStyle(
          accent: Color(0xFFE25B5B),
          background: Color(0xFFFFEFEF),
          border: Color(0xFFF4B7B7),
          iconBackground: Color(0xFFFFDCDC),
          icon: Icons.error_outline_rounded,
        );
      case HomeCommandFeedbackKind.success:
        return _HomeFeedbackStyle(
          accent: context.primaryColor,
          background: const Color(0xFFFFF7ED),
          border: const Color(0xFFFFD2A6),
          iconBackground: const Color(0xFFFFE8C9),
          icon: Icons.check_circle_outline_rounded,
        );
    }
  }

  Widget _buildInfoBadge(
    BuildContext context, {
    required Color color,
    required String text,
    bool loading = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading) ...[
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueueStatusSection(
    BuildContext context,
    AppProvider appProvider,
  ) {
    if (!(appProvider.isProcessing || appProvider.queueLength > 0)) {
      return const SizedBox.shrink();
    }

    final hasCurrent = appProvider.currentProcessingText.isNotEmpty;
    final hasQueue = appProvider.queueLength > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (hasCurrent)
          _buildInfoBadge(
            context,
            color: Colors.orange,
            text: '处理中：${appProvider.currentProcessingText}',
          ),
        if (hasCurrent && hasQueue) const SizedBox(height: 10),
        if (hasQueue)
          _buildInfoBadge(
            context,
            color: Colors.deepOrangeAccent,
            text: '队列中还有 ${appProvider.queueLength} 条消息',
          ),
      ],
    );
  }

  Widget _buildInputBar(BuildContext context, AppProvider appProvider) {
    final sendColor = context.isGlassTheme
        ? context.secondaryColor
        : (context.isMinimalTheme
            ? Colors.black
            : context.isWarmNightTheme
                ? WarmNightTheme.primaryColor
                : context.isGirlishTheme
                    ? GirlishTheme.primaryColor
                    : AppTheme.primaryColor);
    final inputBackground = context.isGlassTheme
        ? Colors.white.withValues(alpha: 0.14)
        : (context.isMinimalTheme
            ? context.surfaceColor
            : context.isWarmNightTheme
                ? WarmNightTheme.surface
                : context.isGirlishTheme
                    ? GirlishTheme.card
                    : const Color(0xFFF9F1E6));
    final canSubmit = appProvider.isModelLoaded;

    return Container(
      decoration: BoxDecoration(
        color: inputBackground,
        borderRadius: BorderRadius.circular(context.isMinimalTheme ? 18 : 24),
        border: (context.isGlassTheme || context.isWarmNightTheme)
            ? Border.all(
                color: context.isGlassTheme
                    ? Colors.white.withValues(alpha: 0.18)
                    : WarmNightTheme.borderMedium,
              )
            : context.isGirlishTheme
                ? Border.all(color: GirlishTheme.borderLight)
                : null,
        boxShadow: (context.isGlassTheme || context.isWarmNightTheme)
            ? null
            : context.isGirlishTheme
                ? GirlishTheme.shadowSmall
                : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              textInputAction: canSubmit
                  ? TextInputAction.send
                  : TextInputAction.done,
              style: TextStyle(color: context.primaryTextColor),
              decoration: InputDecoration(
                hintText: '输入指令...',
                hintStyle: TextStyle(color: context.secondaryTextColor),
                filled: false,
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onSubmitted: canSubmit ? _sendMessage : null,
            ),
          ),
          IconButton(
            onPressed: canSubmit ? () => _sendMessage(_textController.text) : null,
            icon: Icon(Icons.send, color: sendColor),
            tooltip: '发送',
          ),
        ],
      ),
    );
  }
}

class _HomeFeedbackStyle {
  const _HomeFeedbackStyle({
    required this.accent,
    required this.background,
    required this.border,
    required this.iconBackground,
    required this.icon,
  });

  final Color accent;
  final Color background;
  final Color border;
  final Color iconBackground;
  final IconData icon;
}

class _HomeFeedbackOverlayEntry {
  _HomeFeedbackOverlayEntry({
    required this.feedback,
    required this.visible,
  });

  HomeCommandFeedback feedback;
  bool visible;
}


