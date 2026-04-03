import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/theme_extension.dart';

class VoiceRecorderDialog extends StatefulWidget {
  final Future<String?> Function() onStop;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final Stream<String>? statusStream;
  final Stream<String>? textStream;

  const VoiceRecorderDialog({
    super.key,
    required this.onStop,
    required this.onComplete,
    required this.onCancel,
    this.statusStream,
    this.textStream,
  });

  @override
  State<VoiceRecorderDialog> createState() => _VoiceRecorderDialogState();
}

class _VoiceRecorderDialogState extends State<VoiceRecorderDialog>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _waveController;
  StreamSubscription<String>? _statusSubscription;
  StreamSubscription<String>? _textSubscription;

  String _status = '正在聆听...';
  String _recognizedText = '';
  bool _isStopping = false;
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();

    _statusSubscription = widget.statusStream?.listen((status) {
      if (!mounted) return;
      setState(() {
        _status = status.trim().isEmpty ? '正在聆听...' : status.trim();
      });
    });

    _textSubscription = widget.textStream?.listen((text) {
      if (!mounted) return;
      setState(() {
        _recognizedText = text.trim();
      });
    });
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _textSubscription?.cancel();
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  Future<void> _handlePrimaryAction() async {
    if (_isCompleted) {
      widget.onComplete();
      return;
    }
    if (_isStopping) return;

    setState(() {
      _isStopping = true;
      _status = '正在识别...';
    });

    final result = await widget.onStop();
    if (!mounted) return;

    setState(() {
      _isStopping = false;
      _isCompleted = true;
      if ((result ?? '').trim().isNotEmpty) {
        _recognizedText = result!.trim();
      }
      _status = _recognizedText.isEmpty ? '未识别到内容' : '识别完成';
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.primaryColor;
    final surface = context.cardColor;
    final textColor = context.primaryTextColor;
    final secondaryText = context.secondaryTextColor;
    final border = context.borderColor;
    final glassPanelColor = const Color(0xFF25283B).withValues(alpha: 0.92);
    final glassPanelEndColor = const Color(0xFF1D2133).withValues(alpha: 0.94);
    final glassTextPanelColor = const Color(0xFF353A52).withValues(alpha: 0.88);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        width: 340,
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: context.isGlassTheme
            ? context.getCardDecoration(
                customColor: primary,
              ).copyWith(
                color: glassPanelColor,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    glassPanelColor,
                    glassPanelEndColor,
                  ],
                ),
              )
            : context.getCardDecoration().copyWith(
                color: surface,
              ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 128,
              height: 128,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      final scale = 0.9 + (_pulseController.value * 0.16);
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 108,
                          height: 108,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: primary.withValues(alpha: 0.12),
                          ),
                        ),
                      );
                    },
                  ),
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primary.withValues(alpha: 0.16),
                    ),
                    child: Icon(Icons.mic, size: 40, color: primary),
                  ),
                  Positioned(
                    bottom: 8,
                    child: SizedBox(
                      width: 78,
                      height: 24,
                      child: AnimatedBuilder(
                        animation: _waveController,
                        builder: (context, child) {
                          return CustomPaint(
                            painter: _WavePainter(
                              animation: _waveController.value,
                              color: primary,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _status,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 92),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: context.isGlassTheme
                    ? glassTextPanelColor
                    : primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: context.isGlassTheme
                      ? Colors.white.withValues(alpha: 0.18)
                      : primary.withValues(alpha: 0.12),
                ),
              ),
              child: Text(
                _recognizedText.isEmpty ? '请开始说话...' : _recognizedText,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: _recognizedText.isEmpty ? secondaryText : textColor,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: border, width: 1.6),
                      ),
                      child: TextButton(
                        onPressed: _isStopping ? null : widget.onCancel,
                        style: TextButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(
                          '取消',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: secondaryText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            primary.withValues(alpha: 0.92),
                            primary.withValues(alpha: 0.78),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: primary.withValues(alpha: 0.22),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: TextButton(
                        onPressed: _isStopping ? null : _handlePrimaryAction,
                        style: TextButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(
                          _isStopping
                              ? '识别中...'
                              : (_isCompleted ? '完成' : '停止录音'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double animation;
  final Color color;

  _WavePainter({
    required this.animation,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final centerY = size.height / 2;
    final width = size.width;

    for (int i = 0; i < 3; i++) {
      final path = Path();
      final offset = i * 0.24;

      for (double x = 0; x <= width; x++) {
        final normalizedX = x / width;
        final wave1 = sin((normalizedX + animation + offset) * 2 * pi);
        final wave2 = sin((normalizedX + animation * 1.35 + offset) * 4 * pi);
        final amplitude = 3 + (animation * 3.5);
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
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.animation != animation || oldDelegate.color != color;
  }
}

Future<String?> showVoiceRecorderDialog({
  required BuildContext context,
  required Future<String?> Function() onStop,
  required VoidCallback onComplete,
  required VoidCallback onCancel,
  Stream<String>? statusStream,
  Stream<String>? textStream,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (context) => VoiceRecorderDialog(
      onStop: onStop,
      onComplete: onComplete,
      onCancel: onCancel,
      statusStream: statusStream,
      textStream: textStream,
    ),
  );
}
