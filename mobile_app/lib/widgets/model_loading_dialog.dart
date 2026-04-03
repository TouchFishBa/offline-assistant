import 'package:flutter/material.dart';

import '../providers/app_provider.dart';
import '../theme/theme_extension.dart';
import '../theme/warm_night_theme.dart';
import '../theme/girlish_theme.dart';

class ModelLoadingDialog extends StatelessWidget {
  const ModelLoadingDialog({
    super.key,
    required this.stage,
    required this.wakeWordEnabled,
    required this.stageTitle,
    required this.stageDescription,
    required this.guidanceText,
  });

  final ModelLoadingStage stage;
  final bool wakeWordEnabled;
  final String stageTitle;
  final String stageDescription;
  final String guidanceText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolvedTitle = _resolvedTitle;
    final resolvedDescription = _resolvedDescription;
    final surface = context.isGlassTheme
        ? const Color(0xFF162548).withValues(alpha: 0.96)
        : context.isMinimalTheme
            ? context.cardColor
            : context.isWarmNightTheme
                ? WarmNightTheme.card
                : context.isGirlishTheme
                    ? GirlishTheme.card
                    : const Color(0xFFFFFBF7);
    final outline = context.isGlassTheme
        ? Colors.white.withValues(alpha: 0.18)
        : context.isWarmNightTheme
            ? WarmNightTheme.borderMedium
            : context.isGirlishTheme
                ? GirlishTheme.borderLight
                : context.borderColor.withValues(alpha: 0.68);
    final heroGradient = _heroGradient(context);
    final heroIconColor = context.isGlassTheme
        ? Colors.white
        : (context.isMinimalTheme
            ? context.primaryColor
            : context.isWarmNightTheme
                ? WarmNightTheme.primaryColor
                : context.isGirlishTheme
                    ? GirlishTheme.primaryColor
                    : const Color(0xFF8A4722));
    final heroTextColor = (context.isGlassTheme || context.isWarmNightTheme)
        ? Colors.white
        : context.isGirlishTheme
            ? GirlishTheme.textPrimary
            : context.primaryTextColor;
    final heroSubTextColor = context.isGlassTheme
        ? Colors.white.withValues(alpha: 0.78)
        : context.isWarmNightTheme
            ? WarmNightTheme.textSecondary
            : context.isGirlishTheme
                ? GirlishTheme.textSecondary
                : context.secondaryTextColor;
    final noteBackground = context.isGlassTheme
        ? Colors.white.withValues(alpha: 0.06)
        : (context.isMinimalTheme
            ? context.surfaceColor
            : context.isWarmNightTheme
                ? WarmNightTheme.surface
                : context.isGirlishTheme
                    ? GirlishTheme.cardHighlight
                    : const Color(0xFFFFF5ED));

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(context.radiusLarge),
            border: Border.all(
              color: outline,
              width: context.isMinimalTheme ? 1.2 : 1,
            ),
            boxShadow: context.isGlassTheme
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.38),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                    BoxShadow(
                      color: context.primaryColor.withValues(alpha: 0.18),
                      blurRadius: 22,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: context.primaryColor.withValues(alpha: 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: BoxDecoration(
                    gradient: heroGradient,
                    borderRadius: BorderRadius.circular(context.radiusLarge),
                    border: Border.all(
                      color: context.isGlassTheme
                          ? Colors.white.withValues(alpha: 0.16)
                          : context.primaryColor.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: context.isGlassTheme
                              ? Colors.white.withValues(alpha: 0.10)
                              : Colors.white.withValues(alpha: 0.70),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.isGlassTheme
                                ? Colors.white.withValues(alpha: 0.18)
                                : Colors.white.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: heroIconColor,
                              ),
                            ),
                            Icon(
                              _stageIcon(stage),
                              size: 16,
                              color: heroIconColor,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '正在准备语音助手',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: heroTextColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              resolvedTitle,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: heroTextColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 28,
                                height: 1.08,
                              ),
                            ),
                            if (resolvedDescription.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                resolvedDescription,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: heroSubTextColor,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _LoadingStageCard(
                  label: 'LLM',
                  caption: stage == ModelLoadingStage.llm
                      ? '正在初始化语义理解'
                      : _resolveStageStatusText(
                          context,
                          targetStage: ModelLoadingStage.llm,
                        ),
                  step: 1,
                  state: _resolveVisualState(targetStage: ModelLoadingStage.llm),
                ),
                const SizedBox(height: 12),
                _LoadingStageCard(
                  label: 'STT',
                  caption: stage == ModelLoadingStage.stt
                      ? '正在初始化语音识别'
                      : _resolveStageStatusText(
                          context,
                          targetStage: ModelLoadingStage.stt,
                        ),
                  step: 2,
                  state: _resolveVisualState(targetStage: ModelLoadingStage.stt),
                ),
                const SizedBox(height: 12),
                _LoadingStageCard(
                  label: 'TTS',
                  caption: stage == ModelLoadingStage.tts
                      ? '正在初始化语音播报'
                      : _resolveStageStatusText(
                          context,
                          targetStage: ModelLoadingStage.tts,
                        ),
                  step: 3,
                  state: _resolveVisualState(targetStage: ModelLoadingStage.tts),
                ),
                if (stage == ModelLoadingStage.syncing) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: context.isGlassTheme
                          ? context.secondaryColor.withValues(alpha: 0.14)
                          : context.secondaryColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(context.radiusMedium),
                      border: Border.all(
                        color: context.secondaryColor.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sync_rounded,
                          color: context.secondaryColor,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '正在同步唤醒与后台运行状态',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: context.primaryTextColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: noteBackground,
                    borderRadius: BorderRadius.circular(context.radiusMedium),
                    border: Border.all(color: outline),
                  ),
                  child: Text(
                    guidanceText,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.primaryTextColor,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _resolvedTitle {
    switch (stage) {
      case ModelLoadingStage.llm:
        return '正在加载 LLM';
      case ModelLoadingStage.stt:
        return '正在加载 STT';
      case ModelLoadingStage.tts:
        return '正在加载 TTS';
      case ModelLoadingStage.syncing:
        return '正在同步唤醒状态';
      case ModelLoadingStage.idle:
        return stageTitle;
    }
  }

  String get _resolvedDescription {
    switch (stage) {
      case ModelLoadingStage.llm:
        return '正在准备语义理解模型，请稍候';
      case ModelLoadingStage.stt:
        return '正在准备语音识别模型，请稍候';
      case ModelLoadingStage.tts:
        return '正在准备语音播报模型，请稍候';
      case ModelLoadingStage.syncing:
        return '正在同步唤醒词与后台运行状态，请稍候';
      case ModelLoadingStage.idle:
        return stageDescription;
    }
  }

  LinearGradient _heroGradient(BuildContext context) {
    if (context.isGlassTheme) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF30488C), Color(0xFF147FD0)],
      );
    }
    if (context.isMinimalTheme) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white,
          context.surfaceColor,
        ],
      );
    }
    if (context.isWarmNightTheme) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF3D2C0E), Color(0xFF5C3D0A)],
      );
    }
    if (context.isGirlishTheme) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          GirlishTheme.primaryColor.withOpacity(0.25),
          GirlishTheme.secondaryColor.withOpacity(0.15),
        ],
      );
    }
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFD1A6), Color(0xFFFFC2B5)],
    );
  }

  IconData _stageIcon(ModelLoadingStage currentStage) {
    switch (currentStage) {
      case ModelLoadingStage.llm:
        return Icons.psychology_alt_rounded;
      case ModelLoadingStage.stt:
        return Icons.mic_none_rounded;
      case ModelLoadingStage.tts:
        return Icons.graphic_eq_rounded;
      case ModelLoadingStage.syncing:
        return Icons.settings_input_component_rounded;
      case ModelLoadingStage.idle:
        return Icons.smart_toy_rounded;
    }
  }

  _LoadingStageVisualState _resolveVisualState({
    required ModelLoadingStage targetStage,
  }) {
    if (stage == ModelLoadingStage.syncing) {
      return _LoadingStageVisualState.done;
    }
    if (targetStage == stage) {
      return _LoadingStageVisualState.active;
    }
    if (targetStage.index < stage.index) {
      return _LoadingStageVisualState.done;
    }
    return _LoadingStageVisualState.upcoming;
  }

  String _resolveStageStatusText(
    BuildContext context, {
    required ModelLoadingStage targetStage,
  }) {
    if (!wakeWordEnabled &&
        (targetStage == ModelLoadingStage.stt ||
            targetStage == ModelLoadingStage.tts)) {
      return '未开启唤醒功能，无需加载';
    }

    final visualState = _resolveVisualState(targetStage: targetStage);
    switch (visualState) {
      case _LoadingStageVisualState.active:
        return '处理中';
      case _LoadingStageVisualState.done:
        return '已完成';
      case _LoadingStageVisualState.upcoming:
        return context.isMinimalTheme ? '待加载' : '等待中';
    }
  }
}

enum _LoadingStageVisualState {
  active,
  done,
  upcoming,
}

class _LoadingStageCard extends StatelessWidget {
  const _LoadingStageCard({
    required this.label,
    required this.caption,
    required this.step,
    required this.state,
  });

  final String label;
  final String caption;
  final int step;
  final _LoadingStageVisualState state;

  @override
  Widget build(BuildContext context) {
    final isActive = state == _LoadingStageVisualState.active;
    final isDone = state == _LoadingStageVisualState.done;
    final background = isActive
        ? (context.isGlassTheme
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2B6CFF), Color(0xFF1BB9FF)],
              )
            : context.isMinimalTheme
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      context.primaryTextColor,
                      context.primaryTextColor.withValues(alpha: 0.92),
                    ],
                  )
                : context.isWarmNightTheme
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFD97706), Color(0xFFB45309)],
                      )
                    : context.isGirlishTheme
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [GirlishTheme.primaryColor, GirlishTheme.primaryDark],
                          )
                        : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFFB260), Color(0xFFFF8B5A)],
                      ))
        : null;
    final fillColor = !isActive
        ? (context.isGlassTheme
            ? Colors.white.withValues(alpha: 0.05)
            : context.isMinimalTheme
                ? context.surfaceColor
                : context.isWarmNightTheme
                    ? WarmNightTheme.cardHighlight
                    : context.isGirlishTheme
                        ? GirlishTheme.cardHighlight
                        : const Color(0xFFFFFAF5))
        : null;
    final borderColor = isActive
        ? (context.isGlassTheme
            ? Colors.white.withValues(alpha: 0.35)
            : context.isMinimalTheme
                ? context.primaryTextColor
                : context.isWarmNightTheme
                    ? WarmNightTheme.primaryColor.withValues(alpha: 0.65)
                    : context.isGirlishTheme
                        ? GirlishTheme.primaryColor.withValues(alpha: 0.65)
                        : const Color(0xFFFFB67F))
        : (context.isGlassTheme
            ? Colors.white.withValues(alpha: 0.12)
            : context.borderColor.withValues(alpha: 0.60));
    final titleColor = isActive
        ? Colors.white
        : context.primaryTextColor;
    final subtitleColor = isActive
        ? (context.isMinimalTheme
            ? Colors.white.withValues(alpha: 0.82)
            : Colors.white.withValues(alpha: 0.88))
        : (isDone ? context.primaryColor : context.secondaryTextColor);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        gradient: background,
        color: fillColor,
        borderRadius: BorderRadius.circular(context.radiusLarge),
        border: Border.all(color: borderColor, width: isActive ? 1.4 : 1),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white.withValues(alpha: 0.16)
                  : isDone
                      ? context.primaryColor.withValues(alpha: 0.14)
                      : (context.isGlassTheme
                          ? Colors.white.withValues(alpha: 0.08)
                          : context.surfaceColor),
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive
                    ? Colors.white.withValues(alpha: 0.28)
                    : isDone
                        ? context.primaryColor.withValues(alpha: 0.22)
                        : borderColor,
              ),
            ),
            child: isDone
                ? Icon(
                    Icons.check_rounded,
                    color: isActive ? Colors.white : context.primaryColor,
                    size: 24,
                  )
                : Text(
                    step.toString().padLeft(2, '0'),
                    style: TextStyle(
                      color: isActive ? Colors.white : subtitleColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  caption,
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
