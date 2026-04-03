import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/floating_widget_position_service.dart';
import 'floating_xiaoji_widget.dart';

class AppFloatingOverlayHost extends StatefulWidget {
  final Widget child;
  final bool enableWakeFlow;

  const AppFloatingOverlayHost({
    super.key,
    required this.child,
    this.enableWakeFlow = true,
  });

  @override
  State<AppFloatingOverlayHost> createState() => _AppFloatingOverlayHostState();
}

class _AppFloatingOverlayHostState extends State<AppFloatingOverlayHost> {
  static const double _bubbleSize = 76;
  static const double _screenPadding = 8;

  final FloatingWidgetPositionService _positionService =
      FloatingWidgetPositionService();

  bool _showFloatingWidget = false;
  Offset? _floatingOffset;
  Offset? _dragStartGlobalPosition;
  Offset? _dragStartBubbleOffset;

  @override
  void initState() {
    super.initState();
    _restoreSavedPosition();
  }

  Future<void> _restoreSavedPosition() async {
    final savedPosition = await _positionService.loadPosition();
    if (!mounted || savedPosition == null) return;
    setState(() {
      _floatingOffset = savedPosition;
    });
  }

  Offset _defaultOffsetFor(Size size) {
    return Offset(
      size.width - _bubbleSize - _screenPadding,
      _screenPadding,
    );
  }

  Offset _clampOffset(Offset offset, Size size) {
    final maxX =
        (size.width - _bubbleSize - _screenPadding).clamp(0.0, double.infinity);
    final maxY = (size.height - _bubbleSize - _screenPadding)
        .clamp(0.0, double.infinity);
    final minX = maxX < _screenPadding ? 0.0 : _screenPadding;
    final minY = maxY < _screenPadding ? 0.0 : _screenPadding;

    return Offset(
      offset.dx.clamp(minX, maxX),
      offset.dy.clamp(minY, maxY),
    );
  }

  Future<void> _handleDragEnd(Size size) async {
    final currentOffset = _floatingOffset ?? _defaultOffsetFor(size);
    final clamped = _clampOffset(currentOffset, size);
    if (mounted) {
      setState(() {
        _floatingOffset = clamped;
      });
    }
    await _positionService.savePosition(clamped);
  }

  void _showFloatingWidgetIfNeeded(AppProvider appProvider) {
    if (_showFloatingWidget || !appProvider.wakeWordTriggered) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !appProvider.wakeWordTriggered) return;
      setState(() {
        _showFloatingWidget = true;
      });
    });
  }

  void _hideFloatingWidget() {
    if (!_showFloatingWidget) return;
    setState(() {
      _showFloatingWidget = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, _) {
        _showFloatingWidgetIfNeeded(appProvider);

        return LayoutBuilder(
          builder: (context, constraints) {
            final hostSize = Size(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            final effectiveOffset = _clampOffset(
              _floatingOffset ?? _defaultOffsetFor(hostSize),
              hostSize,
            );

            return Stack(
              children: [
                widget.child,
                if (_showFloatingWidget)
                  Positioned(
                    key: const Key('app-floating-overlay-positioned'),
                    left: effectiveOffset.dx,
                    top: effectiveOffset.dy,
                    child: RepaintBoundary(
                      key: const Key('app-floating-overlay-draggable'),
                      child: FloatingXiaojiWidget(
                        autoStart: false,
                        enableWakeFlow: widget.enableWakeFlow,
                        onClose: _hideFloatingWidget,
                        onPanStart: (details) {
                          _dragStartGlobalPosition = details.globalPosition;
                          _dragStartBubbleOffset = effectiveOffset;
                        },
                        onPanUpdate: (details) {
                          final startGlobal =
                              _dragStartGlobalPosition ?? details.globalPosition;
                          final startOffset =
                              _dragStartBubbleOffset ?? effectiveOffset;
                          final delta = details.globalPosition - startGlobal;

                          setState(() {
                            _floatingOffset = _clampOffset(
                              startOffset + delta,
                              hostSize,
                            );
                          });
                        },
                        onPanEnd: (_) {
                          _dragStartGlobalPosition = null;
                          _dragStartBubbleOffset = null;
                          _handleDragEnd(hostSize);
                        },
                        onPanCancel: () {
                          _dragStartGlobalPosition = null;
                          _dragStartBubbleOffset = null;
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
