import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../channels/floating_overlay_channel.dart';
import '../providers/app_provider.dart';
import '../services/tts_service.dart';
import '../services/wake_ack_service.dart';

enum FloatingXiaojiState {
  idle,
  responding,
  processing,
  error,
  listening,
  replying,
}

class FloatingXiaojiWidget extends StatefulWidget {
  final bool autoStart;
  final bool enableWakeFlow;
  final VoidCallback? onClose;
  final GestureDragStartCallback? onPanStart;
  final GestureDragUpdateCallback? onPanUpdate;
  final GestureDragEndCallback? onPanEnd;
  final GestureDragCancelCallback? onPanCancel;

  const FloatingXiaojiWidget({
    super.key,
    this.autoStart = false,
    this.enableWakeFlow = true,
    this.onClose,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
    this.onPanCancel,
  });

  @override
  State<FloatingXiaojiWidget> createState() => _FloatingXiaojiWidgetState();
}

class _FloatingXiaojiWidgetState extends State<FloatingXiaojiWidget>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const bool _enableFloatingTts = true;

  late final AnimationController _waveController;
  late final AnimationController _pulseController;
  late final AnimationController _expandController;

  AppProvider? _appProvider;
  StreamSubscription<String>? _speechStoppedSubscription;

  FloatingXiaojiState _state = FloatingXiaojiState.idle;
  String _recognizedText = '';
  String _responseText = '';
  String _errorMessage = '';
  bool _isExpanded = false;
  bool _isAppInForeground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialize();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _appProvider ??= context.read<AppProvider>();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _speechStoppedSubscription?.cancel();
    FloatingOverlayChannel.dispose();
    _waveController.dispose();
    _pulseController.dispose();
    _expandController.dispose();
    _appProvider?.setForegroundWakeFlowRunning(false);
    _appProvider?.consumeWakeWordTriggered();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.resumed:
        _isAppInForeground = true;
        final bgRunning = _appProvider?.isBackgroundWakeFlowRunning ?? false;
        if (!bgRunning) {
          unawaited(FloatingOverlayChannel.hideFloatingUI());
        }
        debugPrint('[FloatingXiaoji] App 回到前台，bgFlowRunning=$bgRunning');
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _isAppInForeground = false;
        debugPrint('[FloatingXiaoji] App 进入后台，_isAppInForeground = false');
        break;
    }
  }

  Future<void> _initialize() async {
    try {
      final appProvider = _appProvider ?? context.read<AppProvider>();

      _speechStoppedSubscription?.cancel();
      _speechStoppedSubscription =
          appProvider.speechStoppedStream.listen((text) {
        if (!mounted) return;
        if (_state == FloatingXiaojiState.listening) {
          Future<void>.microtask(() => _onListeningStopped(text));
        }
      });

      final hasOverlayPermission =
          await FloatingOverlayChannel.checkOverlayPermission();
      if (!hasOverlayPermission) {
        await FloatingOverlayChannel.openOverlaySettings();
      }

      await appProvider.checkAndRequestPermission();

      await FloatingOverlayChannel.startFloatingService();
      FloatingOverlayChannel.init();

      FloatingOverlayChannel.setOnWakeWordCallback((keyword) {
        if (!mounted || _state != FloatingXiaojiState.idle) return;
        debugPrint('[FloatingXiaoji] 收到唤醒词回调：$keyword');
        _onWakeup();
      });

      FloatingOverlayChannel.setOnASRResultCallback((text) {
        if (!mounted || _state != FloatingXiaojiState.listening) return;
        setState(() {
          _recognizedText = text;
        });
      });

      FloatingOverlayChannel.setOnLLMReplyCallback((text) {
        if (!mounted || _state != FloatingXiaojiState.processing) return;
        setState(() {
          _responseText += text;
        });
      });

      if (widget.enableWakeFlow && appProvider.consumeWakeWordTriggered()) {
        Future<void>.microtask(_onWakeup);
        return;
      }

      if (widget.autoStart) {
        Future<void>.delayed(
          const Duration(milliseconds: 300),
          () => mounted ? _onWakeup() : null,
        );
      }
    } catch (e) {
      _showError('初始化失败：$e');
    }
  }

  void _updateState(FloatingXiaojiState nextState) {
    if (!mounted) return;
    setState(() {
      _state = nextState;
    });
    _notifyNativeOverlay(nextState);
  }

  void _notifyNativeOverlay(FloatingXiaojiState state) {
    if (_isAppInForeground) return;
    final stateStr = state.name;
    unawaited(FloatingOverlayChannel.updateOverlayState(stateStr));
    if (stateStr == 'idle') {
      unawaited(FloatingOverlayChannel.hideFloatingUI());
    }
  }

  Future<void> _onWakeup() async {
    if (_state != FloatingXiaojiState.idle) {
      debugPrint('[FloatingXiaoji] _onWakeup 忽略，当前状态：${_state.name}');
      return;
    }

    final appProvider = _appProvider ?? context.read<AppProvider>();
    appProvider.setForegroundWakeFlowRunning(true);
    _updateState(FloatingXiaojiState.responding);

    try {
      await appProvider.stopWakeWordService();
      debugPrint('[FloatingXiaoji] 唤醒服务已停止');
    } catch (e) {
      debugPrint('[FloatingXiaoji] 停止唤醒服务失败：$e');
    }

    await Future<void>.delayed(const Duration(milliseconds: 100));

    if (_enableFloatingTts) {
      try {
        debugPrint('[FloatingXiaoji] 开始播放"我在"...');
        await WakeAckService.instance.playWakeAck();
        debugPrint('[FloatingXiaoji] "我在"播放完成');
      } catch (e) {
        debugPrint('[FloatingXiaoji] 播放欢迎音频失败：$e');
      }
    }

    // 等待音频硬件从播放模式恢复到录音可用
    await Future<void>.delayed(const Duration(milliseconds: 500));

    await _startListening();
  }

  Future<void> _startListening() async {
    final appProvider = _appProvider ?? context.read<AppProvider>();

    setState(() {
      _recognizedText = '';
      _responseText = '';
      _errorMessage = '';
    });
    _updateState(FloatingXiaojiState.listening);

    final success = await appProvider.startListening();
    if (!success) {
      _showError('语音识别未就绪，请重试');
      _updateState(FloatingXiaojiState.idle);
    }
  }

  Future<void> _onListeningStopped(String text) async {
    final appProvider = _appProvider ?? context.read<AppProvider>();
    debugPrint('[FloatingXiaoji] 录音停止，文本：$text');

    try {
      if (text.isNotEmpty) {
        setState(() {
          _recognizedText = text;
        });
        _updateState(FloatingXiaojiState.processing);
      }

      await appProvider.handleExternalSpeechResult(text);
      await _waitForLLMResponse();
    } catch (e) {
      debugPrint('[FloatingXiaoji] 处理录音结果失败：$e');
      _showError('处理失败：$e');
      await _returnToIdle();
    }
  }

  Future<void> _waitForLLMResponse() async {
    final appProvider = _appProvider ?? context.read<AppProvider>();

    while (appProvider.isProcessing) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
    }

    if (!mounted) return;

    if (appProvider.messages.isNotEmpty) {
      final lastMessage = appProvider.messages.last;
      if (lastMessage['role'] == 'assistant') {
        final content = lastMessage['content'];
        final response =
            content is String ? content : content?.toString() ?? '';

        setState(() {
          _responseText = response;
        });
        _updateState(FloatingXiaojiState.replying);

        String? commandType;
        final command = lastMessage['command'];
        if (command is Map<String, dynamic>) {
          commandType = command['type'] as String?;
        } else if (command is Map) {
          commandType = command['type']?.toString();
        }

        final shouldSkipFloatingTts =
            commandType == 'QRY' || commandType == 'LOOKUP';
        if (!shouldSkipFloatingTts) {
          await _playTTSResponse(response);
        }
      }
    }

    await _returnToIdle();
  }

  Future<void> _playTTSResponse(String text) async {
    if (!_enableFloatingTts || text.trim().isEmpty) return;
    try {
      await TTSUtil.speak(text, triggerCallbacks: false);
    } catch (e) {
      debugPrint('[FloatingXiaoji] TTS 播放失败：$e');
    }
  }

  Future<void> _returnToIdle() async {
    final appProvider = _appProvider ?? context.read<AppProvider>();

    try {
      appProvider.setForegroundWakeFlowRunning(false);
      appProvider.consumeWakeWordTriggered();
      await appProvider.startWakeWordService();
      debugPrint('[FloatingXiaoji] 唤醒服务已重新启动');
    } catch (e) {
      debugPrint('[FloatingXiaoji] 重启唤醒服务失败：$e');
    }

    if (!mounted) return;

    setState(() {
      _recognizedText = '';
      _responseText = '';
      _errorMessage = '';
      _isExpanded = false;
    });
    _expandController.reverse();
    _updateState(FloatingXiaojiState.idle);
    _dismissFloatingWidget();
  }

  void _toggleExpand() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _expandController.forward();
      } else {
        _expandController.reverse();
      }
    });
  }

  void _close() {
    unawaited(_closeAndResumeWakeWord());
  }

  Future<void> _closeAndResumeWakeWord() async {
    final appProvider = _appProvider ?? context.read<AppProvider>();
    appProvider.setForegroundWakeFlowRunning(false);
    appProvider.consumeWakeWordTriggered();
    await appProvider.stopListening();
    await appProvider.startWakeWordService();
    _dismissFloatingWidget();
  }

  void _dismissFloatingWidget() {
    unawaited(FloatingOverlayChannel.hideFloatingUI());
    widget.onClose?.call();
  }

  void _showError(String message) {
    if (!mounted) return;
    (_appProvider ?? context.read<AppProvider>())
        .setForegroundWakeFlowRunning(false);
    setState(() {
      _state = FloatingXiaojiState.error;
      _errorMessage = message;
    });
    _notifyNativeOverlay(FloatingXiaojiState.error);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, _, __) {
        return Material(
          color: Colors.transparent,
          child: SafeArea(child: _buildFloatingCard()),
        );
      },
    );
  }

  Widget _buildFloatingCard() {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _toggleExpand,
      onLongPress: _close,
      onPanStart: widget.onPanStart,
      onPanUpdate: widget.onPanUpdate,
      onPanEnd: widget.onPanEnd,
      onPanCancel: widget.onPanCancel,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        child: Container(
          width: _isExpanded ? 300 : 60,
          margin: const EdgeInsets.all(8),
          padding: EdgeInsets.all(_isExpanded ? 16 : 0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _getGradientColors(),
            ),
            borderRadius: BorderRadius.circular(_isExpanded ? 20 : 30),
            boxShadow: [
              BoxShadow(
                color: _getGlowColor().withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child:
              _isExpanded ? _buildExpandedContent() : _buildCollapsedContent(),
        ),
      ),
    );
  }

  Widget _buildCollapsedContent() {
    return Center(
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          return Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(
                alpha: 0.20 * (1 - _pulseController.value * 0.5),
              ),
            ),
            child: Center(
              child: Icon(
                _getStateIcon(),
                color: Colors.white,
                size: 28,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildExpandedContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(_getStateIcon(), color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  _getStateText(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white70, size: 18),
              onPressed: _close,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            width: 60,
            height: 60,
            child: _buildAnimatedIcon(),
          ),
        ),
        const SizedBox(height: 12),
        if (_recognizedText.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '你说：$_recognizedText',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.90),
                fontSize: 13,
              ),
            ),
          ),
        if (_responseText.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _responseText,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.87),
                fontSize: 13,
              ),
            ),
          ),
        ],
        if (_state == FloatingXiaojiState.error) ...[
          const SizedBox(height: 8),
          Text(
            _errorMessage,
            style: TextStyle(
              color: Colors.red.shade200,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAnimatedIcon() {
    switch (_state) {
      case FloatingXiaojiState.listening:
        return CustomPaint(
          size: const Size(50, 35),
          painter: WavePainter(animation: _waveController.value),
        );
      case FloatingXiaojiState.processing:
      case FloatingXiaojiState.replying:
        return const SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 3,
          ),
        );
      case FloatingXiaojiState.idle:
      case FloatingXiaojiState.responding:
      case FloatingXiaojiState.error:
        return Icon(
          _getIcon(),
          color: Colors.white,
          size: 36,
        );
    }
  }

  List<Color> _getGradientColors() {
    switch (_state) {
      case FloatingXiaojiState.idle:
        return [Colors.grey.shade700, Colors.grey.shade900];
      case FloatingXiaojiState.responding:
        return [Colors.green.shade500, Colors.green.shade700];
      case FloatingXiaojiState.listening:
        return [Colors.blue.shade500, Colors.blue.shade700];
      case FloatingXiaojiState.processing:
        return [Colors.orange.shade500, Colors.orange.shade700];
      case FloatingXiaojiState.replying:
        return [Colors.purple.shade500, Colors.purple.shade700];
      case FloatingXiaojiState.error:
        return [Colors.red.shade500, Colors.red.shade700];
    }
  }

  Color _getGlowColor() => _getGradientColors().first;

  IconData _getIcon() {
    switch (_state) {
      case FloatingXiaojiState.idle:
        return Icons.mic_none;
      case FloatingXiaojiState.responding:
        return Icons.auto_awesome;
      case FloatingXiaojiState.listening:
        return Icons.mic;
      case FloatingXiaojiState.processing:
      case FloatingXiaojiState.replying:
        return Icons.psychology;
      case FloatingXiaojiState.error:
        return Icons.error_outline;
    }
  }

  IconData _getStateIcon() => _getIcon();

  String _getStateText() {
    switch (_state) {
      case FloatingXiaojiState.idle:
        return '小记';
      case FloatingXiaojiState.responding:
        return '唤醒中';
      case FloatingXiaojiState.listening:
        return '正在听';
      case FloatingXiaojiState.processing:
        return '处理中';
      case FloatingXiaojiState.replying:
        return '回复中';
      case FloatingXiaojiState.error:
        return '错误';
    }
  }
}

class WavePainter extends CustomPainter {
  final double animation;

  WavePainter({required this.animation});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final centerY = size.height / 2;

    for (int i = 0; i < 3; i++) {
      final path = Path();
      final offset = i * 0.3;

      for (double x = 0; x <= size.width; x++) {
        final normalizedX = x / size.width;
        final wave1 = sin((normalizedX + animation + offset) * 2 * pi);
        final wave2 = sin((normalizedX + animation * 1.5 + offset) * 4 * pi);
        final amplitude = 6 + (animation * 6);
        final y = centerY + (wave1 + wave2) * amplitude;

        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant WavePainter oldDelegate) =>
      oldDelegate.animation != animation;
}
