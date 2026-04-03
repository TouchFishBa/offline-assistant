import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 悬浮窗平台通道
/// 用于 Flutter 与 Android 原生悬浮窗服务之间的通信
class FloatingOverlayChannel {
  static const EventChannel _eventChannel = EventChannel('com.xiaoji/floating_overlay_event');
  static const MethodChannel _methodChannel = MethodChannel('com.xiaoji/floating_overlay_method');

  static StreamSubscription? _wakeWordSubscription;
  static StreamSubscription? _asrSubscription;
  static StreamSubscription? _llmSubscription;

  /// 唤醒词回调
  static Function(String)? _onWakeWordCallback;

  /// ASR 识别结果回调
  static Function(String)? _onASRResultCallback;

  /// LLM 流式回复回调
  static Function(String)? _onLLMReplyCallback;

  /// 初始化通道监听
  static void init() {
    dispose();

    // 监听唤醒词事件
    _wakeWordSubscription = _eventChannel
        .receiveBroadcastStream('wakeWord')
        .map((event) {
      if (event is Map) {
        return event['keyword'] as String? ?? '';
      }
      return event.toString();
    }).listen((keyword) {
      debugPrint('[FloatingOverlay] 收到唤醒词：$keyword');
      if (_onWakeWordCallback != null) {
        _onWakeWordCallback!(keyword);
      }
    }, onError: (Object error, StackTrace stackTrace) {
      debugPrint('[FloatingOverlay] wakeWord 事件监听失败：$error');
    });

    // 监听 ASR 识别结果
    _asrSubscription = _eventChannel
        .receiveBroadcastStream('asrResult')
        .map((event) {
      if (event is Map) {
        return event['text'] as String? ?? '';
      }
      return event.toString();
    }).listen((text) {
      debugPrint('[FloatingOverlay] 收到 ASR 结果：$text');
      if (_onASRResultCallback != null) {
        _onASRResultCallback!(text);
      }
    }, onError: (Object error, StackTrace stackTrace) {
      debugPrint('[FloatingOverlay] asrResult 事件监听失败：$error');
    });

    // 监听 LLM 流式回复
    _llmSubscription = _eventChannel
        .receiveBroadcastStream('llmReply')
        .map((event) {
      if (event is Map) {
        return event['text'] as String? ?? '';
      }
      return event.toString();
    }).listen((text) {
      debugPrint('[FloatingOverlay] 收到 LLM 回复：$text');
      if (_onLLMReplyCallback != null) {
        _onLLMReplyCallback!(text);
      }
    }, onError: (Object error, StackTrace stackTrace) {
      debugPrint('[FloatingOverlay] llmReply 事件监听失败：$error');
    });
  }

  /// 注册唤醒词回调
  static void setOnWakeWordCallback(Function(String) callback) {
    _onWakeWordCallback = callback;
  }

  /// 注册 ASR 结果回调
  static void setOnASRResultCallback(Function(String) callback) {
    _onASRResultCallback = callback;
  }

  /// 注册 LLM 回复回调
  static void setOnLLMReplyCallback(Function(String) callback) {
    _onLLMReplyCallback = callback;
  }

  /// 触发唤醒词回调（Flutter内部使用，用于唤醒词检测后通知悬浮窗）
  static void triggerWakeWordCallback(String keyword) {
    debugPrint('[FloatingOverlay] 触发唤醒词回调：$keyword');
    if (_onWakeWordCallback != null) {
      _onWakeWordCallback!(keyword);
    }
  }

  /// 触发 ASR 结果回调（Flutter内部使用）
  static void triggerASRResultCallback(String text) {
    debugPrint('[FloatingOverlay] 触发 ASR 结果回调：$text');
    if (_onASRResultCallback != null) {
      _onASRResultCallback!(text);
    }
  }

  /// 触发 LLM 回复回调（Flutter内部使用）
  static void triggerLLMReplyCallback(String text) {
    debugPrint('[FloatingOverlay] 触发 LLM 回复回调：$text');
    if (_onLLMReplyCallback != null) {
      _onLLMReplyCallback!(text);
    }
  }

  /// 告诉原生端打开悬浮窗 UI
  static Future<void> showFloatingUI() async {
    try {
      await _methodChannel.invokeMethod('showUI');
    } catch (e) {
      debugPrint('[FloatingOverlay] showFloatingUI 失败：$e');
    }
  }

  /// 告诉原生端关闭悬浮窗 UI
  static Future<void> hideFloatingUI() async {
    try {
      await _methodChannel.invokeMethod('hideUI');
    } catch (e) {
      debugPrint('[FloatingOverlay] hideFloatingUI 失败：$e');
    }
  }

  /// 告诉原生端启动悬浮窗服务
  static Future<void> startFloatingService() async {
    try {
      await _methodChannel.invokeMethod('startService');
    } catch (e) {
      debugPrint('[FloatingOverlay] startFloatingService 失败：$e');
    }
  }

  /// 告诉原生端停止悬浮窗服务
  static Future<void> stopFloatingService() async {
    try {
      await _methodChannel.invokeMethod('stopService');
    } catch (e) {
      debugPrint('[FloatingOverlay] stopFloatingService 失败：$e');
    }
  }

  /// 检查悬浮窗权限
  static Future<bool> checkOverlayPermission() async {
    try {
      final result = await _methodChannel.invokeMethod<bool>('checkOverlayPermission');
      return result ?? false;
    } catch (e) {
      debugPrint('[FloatingOverlay] checkOverlayPermission 失败：$e');
      return false;
    }
  }

  /// 请求悬浮窗权限
  static Future<bool> requestOverlayPermission() async {
    try {
      final result = await _methodChannel.invokeMethod<bool>('requestOverlayPermission');
      return result ?? false;
    } catch (e) {
      debugPrint('[FloatingOverlay] requestOverlayPermission 失败：$e');
      return false;
    }
  }

  /// 请求悬浮窗权限并打开设置页
  static Future<void> openOverlaySettings() async {
    try {
      await _methodChannel.invokeMethod('openOverlaySettings');
    } catch (e) {
      debugPrint('[FloatingOverlay] openOverlaySettings 失败：$e');
    }
  }

  /// 发送消息到原生端（用于同步状态）
  static Future<void> sendStatusUpdate(String status, {String? data}) async {
    try {
      await _methodChannel.invokeMethod('statusUpdate', {
        'status': status,
        'data': data,
      });
    } catch (e) {
      debugPrint('[FloatingOverlay] sendStatusUpdate 失败：$e');
    }
  }

  /// 更新原生悬浮窗状态颜色
  /// state: idle, responding, listening, processing, replying, error
  static Future<void> updateOverlayState(String state) async {
    try {
      await _methodChannel.invokeMethod('updateOverlayState', {
        'state': state,
      });
      debugPrint('[FloatingOverlay] updateOverlayState: $state');
    } catch (e) {
      debugPrint('[FloatingOverlay] updateOverlayState 失败：$e');
    }
  }

  /// 点亮屏幕并解锁
  static Future<void> wakeScreen() async {
    try {
      await _methodChannel.invokeMethod('wakeScreen');
      debugPrint('[FloatingOverlay] wakeScreen 已调用');
    } catch (e) {
      debugPrint('[FloatingOverlay] wakeScreen 失败：$e');
    }
  }

  /// 释放资源
  static void dispose() {
    final wakeSub = _wakeWordSubscription;
    final asrSub = _asrSubscription;
    final llmSub = _llmSubscription;

    _wakeWordSubscription = null;
    _asrSubscription = null;
    _llmSubscription = null;

    unawaited(wakeSub?.cancel().catchError((Object error, StackTrace stackTrace) {
      debugPrint('[FloatingOverlay] wakeWord 事件取消失败：$error');
    }) ?? Future<void>.value());
    unawaited(asrSub?.cancel().catchError((Object error, StackTrace stackTrace) {
      debugPrint('[FloatingOverlay] asrResult 事件取消失败：$error');
    }) ?? Future<void>.value());
    unawaited(llmSub?.cancel().catchError((Object error, StackTrace stackTrace) {
      debugPrint('[FloatingOverlay] llmReply 事件取消失败：$error');
    }) ?? Future<void>.value());

    _onWakeWordCallback = null;
    _onASRResultCallback = null;
    _onLLMReplyCallback = null;
  }
}
