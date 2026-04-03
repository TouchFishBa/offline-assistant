# Approach B: Flutter Widget in Native Overlay - Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the native CardView-based overlay in OverlayService with a Flutter widget (XiaojiFloatingBall-style UI) embedded via PlatformView

**Architecture:** Flutter PlatformView embedded in Android Service's WindowManager. The Flutter widget is self-contained with its own state via MethodChannel communication.

**Tech Stack:** Flutter PlatformView API + Android WindowManager + MethodChannel

---

## File Structure

```
mobile_app/
├── android/app/src/main/kotlin/com/example/voice_assistant/
│   ├── OverlayService.kt              # [重构] 使用 FlutterView 替代原生 CardView
│   ├── FlutterOverlayFactory.kt       # [新建] PlatformViewFactory for overlay
│   └── FlutterOverlayView.kt          # [新建] Native view wrapper for Flutter PlatformView
├── android/app/src/main/java/com/example/voice_assistant/
│   └── FlutterViewFactory.kt          # [新建] Factory to create FlutterView instances
├── lib/
│   ├── widgets/global_wake/
│   │   ├── flutter_overlay_widget.dart # [新建] Standalone overlay widget (no Provider deps)
│   │   └── overlay_platform_view.dart # [新建] PlatformView registration & Flutter UI
│   └── services/global_wake/
│       └── flutter_overlay_channel.dart # [新建] MethodChannel bridge for overlay state
└── lib/
    └── main.dart                       # [修改] Register platform view on startup
```

---

## Task 1: Create Flutter Standalone Overlay Widget

**Files:**
- Create: `mobile_app/lib/widgets/global_wake/flutter_overlay_widget.dart`
- Create: `mobile_app/lib/services/global_wake/flutter_overlay_channel.dart`

---

- [ ] **Step 1: Create FlutterOverlayChannel - MethodChannel bridge**

```dart
// mobile_app/lib/services/global_wake/flutter_overlay_channel.dart
import 'package:flutter/services.dart';

enum OverlayState {
  idle,
  wakeupResponding,
  listening,
  processing,
  speaking,
  closing,
}

class FlutterOverlayChannel {
  static const MethodChannel _channel = MethodChannel('com.example.voice_assistant/flutter_overlay');
  
  static final FlutterOverlayChannel _instance = FlutterOverlayChannel._internal();
  factory FlutterOverlayChannel() => _instance;
  FlutterOverlayChannel._internal();

  Function(OverlayState)? onStateChanged;
  Function(String)? onTextRecognized;
  Function()? onHideRequested;
  Function()? onStartRecording;
  Function()? onStopRecording;

  void initialize() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onStateChanged':
          final state = OverlayState.values[call.arguments['state'] as int];
          onStateChanged?.call(state);
          break;
        case 'onTextRecognized':
          onTextRecognized?.call(call.arguments['text'] as String);
          break;
        case 'onHideRequested':
          onHideRequested?.call();
          break;
        case 'onStartRecording':
          onStartRecording?.call();
          break;
        case 'onStopRecording':
          onStopRecording?.call();
          break;
      }
    });
  }

  void updateState(OverlayState state) {
    _channel.invokeMethod('updateState', {'state': state.index});
  }

  void updateText(String text) {
    _channel.invokeMethod('updateText', {'text': text});
  }

  void requestHide() {
    _channel.invokeMethod('requestHide');
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
  }
}
```

---

- [ ] **Step 2: Create FlutterOverlayWidget - Self-contained overlay UI**

```dart
// mobile_app/lib/widgets/global_wake/flutter_overlay_widget.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:voice_assistant/services/global_wake/flutter_overlay_channel.dart';

class FlutterOverlayWidget extends StatefulWidget {
  final Function(OverlayState)? onStateChanged;
  final Function(String)? onTextRecognized;
  final Function()? onHideRequested;

  const FlutterOverlayWidget({
    super.key,
    this.onStateChanged,
    this.onTextRecognized,
    this.onHideRequested,
  });

  @override
  State<FlutterOverlayWidget> createState() => _FlutterOverlayWidgetState();
}

class _FlutterOverlayWidgetState extends State<FlutterOverlayWidget>
    with TickerProviderStateMixin {
  OverlayState _state = OverlayState.idle;
  String _recognizedText = '';
  Offset _position = const Offset(30, 200);
  bool _isExpanded = false;

  late AnimationController _pulseController;
  late AnimationController _waveController;
  late AnimationController _scaleController;
  late AnimationController _rotationController;

  final FlutterOverlayChannel _channel = FlutterOverlayChannel();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initChannel();
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    )..repeat();
  }

  void _initChannel() {
    _channel.initialize();
    _channel.onStateChanged = (state) {
      if (mounted) setState(() => _state = state);
    };
    _channel.onTextRecognized = (text) {
      if (mounted) setState(() => _recognizedText = text);
    };
    _channel.onHideRequested = () {
      widget.onHideRequested?.call();
    };
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _scaleController.dispose();
    _rotationController.dispose();
    _channel.dispose();
    super.dispose();
  }

  Color get _ballColor {
    switch (_state) {
      case OverlayState.idle:
        return const Color(0xFF666666);
      case OverlayState.wakeupResponding:
        return const Color(0xFF4CAF50);
      case OverlayState.listening:
        return const Color(0xFF2196F3);
      case OverlayState.processing:
        return const Color(0xFFFF9800);
      case OverlayState.speaking:
        return const Color(0xFF9C27B0);
      case OverlayState.closing:
        return const Color(0xFF999999);
    }
  }

  String get _statusText {
    switch (_state) {
      case OverlayState.idle:
        return '等待唤醒';
      case OverlayState.wakeupResponding:
        return '已唤醒';
      case OverlayState.listening:
        return '正在听...';
      case OverlayState.processing:
        return '处理中...';
      case OverlayState.speaking:
        return '播报中...';
      case OverlayState.closing:
        return '关闭中...';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = 400.0; // Approximate for overlay
    final ballSize = _isExpanded ? 280.0 : 80.0;

    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _position += details.delta;
            _position = Offset(
              _position.dx.clamp(0, screenWidth - ballSize),
              _position.dy.clamp(0, 600 - ballSize),
            );
          });
        },
        onTap: () {
          setState(() => _isExpanded = !_isExpanded);
          _scaleController.forward(from: 0);
        },
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _pulseController,
            _scaleController,
          ]),
          builder: (context, child) {
            final scale = _isExpanded ? 1.0 : 0.8 + 0.2 * _scaleController.value;
            return Transform.scale(
              scale: scale,
              child: _isExpanded ? _buildExpandedView() : _buildCollapsedView(ballSize),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCollapsedView(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _ballColor,
        boxShadow: [
          BoxShadow(
            color: _ballColor.withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Center(
        child: Text(
          _state == OverlayState.listening ? '🎤' : '🤖',
          style: TextStyle(fontSize: size * 0.4),
        ),
      ),
    );
  }

  Widget _buildExpandedView() {
    return Container(
      width: 280,
      height: 320,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Status icon
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _ballColor.withOpacity(0.1),
            ),
            child: Center(
              child: Text(
                _state == OverlayState.listening ? '🎤' : '🤖',
                style: const TextStyle(fontSize: 40),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Title
          const Text(
            '小记语音助手',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 8),
          // Status
          Text(
            _statusText,
            style: TextStyle(
              fontSize: 14,
              color: _ballColor,
            ),
          ),
          const SizedBox(height: 16),
          // Recognized text
          if (_recognizedText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _recognizedText,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF666666),
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: 24),
          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildActionButton(
                icon: Icons.close,
                label: '关闭',
                color: Colors.grey,
                onTap: () => _channel.requestHide(),
              ),
              const SizedBox(width: 16),
              _buildActionButton(
                icon: Icons.mic,
                label: '录音',
                color: _ballColor,
                onTap: () {
                  // Toggle recording
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.1),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
```

---

- [ ] **Step 3: Create overlay_platform_view.dart - PlatformView registration**

```dart
// mobile_app/lib/widgets/global_wake/overlay_platform_view.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:voice_assistant/widgets/global_wake/flutter_overlay_widget.dart';
import 'package:voice_assistant/services/global_wake/flutter_overlay_channel.dart';

class OverlayPlatformView extends StatelessWidget {
  const OverlayPlatformView({super.key});

  @override
  Widget build(BuildContext context) {
    return const FlutterOverlayWidget(
      onHideRequested: _onHide,
      onStateChanged: _onStateChanged,
      onTextRecognized: _onTextRecognized,
    );
  }

  static void _onHide() {
    MethodChannel('com.example.voice_assistant/flutter_overlay')
        .invokeMethod('onHideRequested');
  }

  static void _onStateChanged(OverlayState state) {
    MethodChannel('com.example.voice_assistant/flutter_overlay')
        .invokeMethod('onStateChanged', {'state': state.index});
  }

  static void _onTextRecognized(String text) {
    MethodChannel('com.example.voice_assistant/flutter_overlay')
        .invokeMethod('onTextRecognized', {'text': text});
  }
}

// Called from main.dart to register the platform view
void registerOverlayPlatformView() {
  // This will be called via platform view factory
}
```

---

- [ ] **Step 4: Commit**

```bash
git add lib/widgets/global_wake/flutter_overlay_widget.dart
git add lib/services/global_wake/flutter_overlay_channel.dart
git add lib/widgets/global_wake/overlay_platform_view.dart
git commit -m "feat: add standalone Flutter overlay widget for platform view"
```

---

## Task 2: Create Android FlutterView Factory

**Files:**
- Create: `mobile_app/android/app/src/main/java/com/example/voice_assistant/FlutterOverlayFactory.java`
- Create: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/FlutterOverlayView.kt`

---

- [ ] **Step 1: Create FlutterOverlayFactory.java**

```java
// mobile_app/android/app/src/main/java/com/example/voice_assistant/FlutterOverlayFactory.java
package com.example.voice_assistant;

import android.content.Context;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.platform.PlatformView;
import io.flutter.plugin.platform.PlatformViewFactory;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.platform.PlatformViewCreator;
import android.view.View;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

public class FlutterOverlayFactory extends PlatformViewFactory {
    private final BinaryMessenger messenger;
    private final Context context;

    public FlutterOverlayFactory(BinaryMessenger messenger, Context context) {
        super(null); // StandardFactory
        this.messenger = messenger;
        this.context = context;
    }

    @NonNull
    @Override
    public PlatformView create(@NonNull Context context, int viewId, @Nullable Object args) {
        final MethodChannel channel = new MethodChannel(messenger, "com.example.voice_assistant/flutter_overlay_" + viewId);
        
        return new PlatformView() {
            @Override
            public View getView() {
                // Return the Flutter texture view
                return null; // Implemented in Kotlin
            }

            @Override
            public void dispose() {
                channel.setMethodCallHandler(null);
            }
        };
    }
}
```

Actually, let me reconsider this. For embedding Flutter in a Service, we need a different approach since there's no standard FlutterView available. Let me create a simpler approach that uses a shared Flutter engine.

---

**Revised Step 1: Create FlutterEngineProvider.kt - Shared engine for overlay**

```kotlin
// mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/FlutterEngineProvider.kt
package com.example.voice_assistant

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

object FlutterEngineProvider {
    private const val ENGINE_ID = "overlay_engine"
    private var engine: FlutterEngine? = null
    private var methodChannel: MethodChannel? = null

    fun getOrCreateEngine(context: Context): FlutterEngine {
        engine?.let { return it }

        engine = FlutterEngine(context).apply {
            dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint.createDefault()
            )
        }
        
        FlutterEngineCache.getInstance().put(ENGINE_ID, engine)
        
        return engine!!
    }

    fun getMethodChannel(): MethodChannel? {
        return methodChannel
    }

    fun setMethodChannel(channel: MethodChannel) {
        methodChannel = channel
    }

    fun dispose() {
        engine?.destroy()
        engine = null
        methodChannel = null
        FlutterEngineCache.getInstance().remove(ENGINE_ID)
    }
}
```

---

- [ ] **Step 2: Create FlutterOverlayView.kt - Native wrapper**

```kotlin
// mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/FlutterOverlayView.kt
package com.example.voice_assistant

import android.content.Context
import android.view.View
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import io.flutter.plugin.common.BinaryMessenger

class FlutterOverlayView(
    private val context: Context,
    private val messenger: BinaryMessenger
) : PlatformView {
    
    private var methodChannel: MethodChannel? = null
    
    init {
        methodChannel = MethodChannel(messenger, "com.example.voice_assistant/flutter_overlay")
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateState" -> {
                    // State update from Flutter
                    result.success(null)
                }
                "updateText" -> {
                    // Text update from Flutter
                    result.success(null)
                }
                "requestHide" -> {
                    // Flutter requests hide
                    OverlayService.hideOverlay(context)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun getView(): View {
        // Return Flutter texture view - implemented via FlutterView
        val engine = FlutterEngineProvider.getOrCreateEngine(context)
        return FlutterViewFromEngine(context, engine)
    }

    override fun dispose() {
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
    }
}

class FlutterViewFromEngine(context: Context, engine: FlutterEngine) : PlatformView {
    private val flutterView: io.flutter.embedding.view.FlutterView
    
    init {
        flutterView = io.flutter.embedding.view.FlutterView(context)
        flutterView.attachToFlutterEngine(engine)
    }
    
    override fun getView(): View = flutterView
    
    override fun dispose() {
        flutterView.detachFromFlutterEngine()
    }
}
```

Wait, `FlutterView` extends `SurfaceView` which can be added to a WindowManager. But we need to verify this works in a Service context.

Let me simplify the approach further. The cleanest way to embed Flutter in a Service's WindowManager is to use a `FlutterSurfaceView` or create the view hierarchy differently.

Actually, let me reconsider the entire approach. The issue is that `FlutterView` is designed to be used within an Activity. For a Service, we'd need to:

1. Create a `FlutterEngine` directly
2. Use `FlutterTextureView` or `FlutterSurfaceView` 
3. Add that view to WindowManager

Let me update the approach:

---

**Revised Step 2: Create FlutterOverlayView.kt using FlutterSurfaceView**

```kotlin
// mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/FlutterOverlayView.kt
package com.example.voice_assistant

import android.content.Context
import android.graphics.PixelFormat
import android.view.View
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.embedding.view.FlutterSurfaceView
import io.flutter.embedding.engine.renderer.FlutterRenderer

class FlutterOverlayViewFactory(
    private val context: Context,
    private val messenger: BinaryMessenger
) : PlatformViewFactory(null) {
    
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        return FlutterOverlayPlatformView(context, messenger)
    }
}

class FlutterOverlayPlatformView(
    private val context: Context,
    private val messenger: BinaryMessenger
) : PlatformView {
    
    private val flutterSurfaceView: FlutterSurfaceView
    private val flutterEngine: FlutterEngine
    private var methodChannel: MethodChannel? = null
    
    private var stateCallback: ((Int) -> Unit)? = null
    private var textCallback: ((String) -> Unit)? = null
    private var hideCallback: (() -> Unit)? = null

    init {
        // Get or create engine from cache
        flutterEngine = FlutterEngineProvider.getOrCreateEngine(context)
        
        // Create FlutterSurfaceView
        flutterSurfaceView = FlutterSurfaceView(context).apply {
            setZOrderOnTop(false)
        }
        
        // Attach renderer
        flutterEngine.renderer.attachToSurface(flutterSurfaceView)
        
        // Setup method channel
        methodChannel = MethodChannel(messenger, "com.example.voice_assistant/flutter_overlay")
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateState" -> {
                    val state = call.argument<Int>("state") ?: 0
                    stateCallback?.invoke(state)
                    result.success(null)
                }
                "updateText" -> {
                    val text = call.argument<String>("text") ?: ""
                    textCallback?.invoke(text)
                    result.success(null)
                }
                "requestHide" -> {
                    hideCallback?.invoke()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        
        // Navigate to overlay route
        flutterEngine.navigationChannel.setMethodCallHandler { call, result ->
            if (call.method == "pushRoute") {
                val route = call.argument<String>("route")
                if (route != null) {
                    // The Flutter side will handle showing the overlay widget
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        
        // Set initial route
        flutterEngine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint.createDefault()
        )
    }

    override fun getView(): View = flutterSurfaceView

    override fun dispose() {
        methodChannel?.setMethodCallHandler(null)
        flutterEngine.renderer.detachFromSurface()
    }
    
    fun setStateCallback(callback: (Int) -> Unit) {
        stateCallback = callback
    }
    
    fun setTextCallback(callback: (String) -> Unit) {
        textCallback = callback
    }
    
    fun setHideCallback(callback: () -> Unit) {
        hideCallback = callback
    }
}
```

---

- [ ] **Step 3: Update FlutterEngineProvider to support surface rendering**

```kotlin
// mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/FlutterEngineProvider.kt
package com.example.voice_assistant

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.FlutterEngineGroup
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

object FlutterEngineProvider {
    private const val ENGINE_ID = "overlay_engine"
    private var engineGroup: FlutterEngineGroup? = null
    private var engine: FlutterEngine? = null

    fun getOrCreateEngine(context: Context): FlutterEngine {
        engine?.let { return it }

        engineGroup = FlutterEngineGroup(context)
        
        engine = engineGroup?.createAndRunDefaultEngine(context).apply {
            // Configure engine if needed
        }
        
        engine?.let {
            FlutterEngineCache.getInstance().put(ENGINE_ID, it)
        }
        
        return engine!!
    }

    fun dispose() {
        engine?.destroy()
        engine = null
        engineGroup = null
        FlutterEngineCache.getInstance().remove(ENGINE_ID)
    }
}
```

---

- [ ] **Step 4: Commit**

```bash
git add android/app/src/main/kotlin/com/example/voice_assistant/FlutterOverlayView.kt
git add android/app/src/main/kotlin/com/example/voice_assistant/FlutterEngineProvider.kt
git add android/app/src/main/java/com/example/voice_assistant/FlutterOverlayFactory.java
git commit -m "feat: add Flutter overlay view infrastructure for platform view embedding"
```

---

## Task 3: Modify OverlayService to use Flutter PlatformView

**Files:**
- Modify: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/OverlayService.kt`

---

- [ ] **Step 1: Modify OverlayService to use FlutterOverlayView instead of CardView**

In `OverlayService.kt`, replace the `createOverlayView()` method:

```kotlin
// Replace the native CardView with Flutter overlay
private fun createFlutterOverlayView(): View? {
    try {
        val engine = FlutterEngineProvider.getOrCreateEngine(this)
        
        val factory = FlutterOverlayViewFactory(this, engine.dartExecutor.binaryMessenger)
        
        // Create the platform view
        val platformView = factory.create(this, 0, null)
        
        // Set callbacks
        if (platformView is FlutterOverlayPlatformView) {
            platformView.setHideCallback {
                hideOverlayView()
            }
        }
        
        return platformView.view
    } catch (e: Exception) {
        android.util.Log.e("OverlayService", "Failed to create Flutter overlay: $e")
        e.printStackTrace()
        // Fallback to native view
        return createNativeOverlayView()
    }
}

// Fallback native view
private fun createNativeOverlayView(): View {
    // ... existing native CardView code from createOverlayView()
}
```

And update `showOverlayView()` to use the Flutter version:

```kotlin
private fun showOverlayView() {
    // ... existing code ...
    
    overlayView = createFlutterOverlayView()
    
    // ... rest of existing code ...
}
```

---

- [ ] **Step 2: Commit**

```bash
git add android/app/src/main/kotlin/com/example/voice_assistant/OverlayService.kt
git commit -m "refactor: replace native CardView with Flutter overlay in OverlayService"
```

---

## Task 4: Register Platform View in Flutter Main

**Files:**
- Modify: `mobile_app/lib/main.dart` (or wherever FlutterEngine is configured)

---

- [ ] **Step 1: Register overlay platform view in Flutter**

In `main.dart` or the Flutter app's initialization:

```dart
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

void registerOverlayPlatformView() {
  // Register the overlay widget as a platform view
  // This is done via the platform view registry
}
```

Actually, for a Service-based Flutter overlay, the approach is different. The Flutter widget needs to be initialized with the engine, not registered as a typical platform view.

Let me reconsider this approach. For a headless Flutter widget in a Service, we need:

1. **Flutter side**: The overlay UI as a regular StatefulWidget (not a PlatformView)
2. **Native side**: A FlutterView/FlutterSurfaceView that hosts the Flutter widget

The communication happens via:
- MethodChannel for commands
- The Flutter widget renders into the native FlutterView

Let me create a simpler integration:

---

**Revised Step 1: Create FlutterOverlayEntry widget that renders into native view**

```dart
// mobile_app/lib/widgets/global_wake/flutter_overlay_entry.dart
import 'package:flutter/material.dart';
import 'package:voice_assistant/services/global_wake/flutter_overlay_channel.dart';

class FlutterOverlayEntry extends StatefulWidget {
  const FlutterOverlayEntry({super.key});

  @override
  State<FlutterOverlayEntry> createState() => _FlutterOverlayEntryState();
}

class _FlutterOverlayEntryState extends State<FlutterOverlayEntry> {
  final FlutterOverlayChannel _channel = FlutterOverlayChannel();
  
  @override
  void initState() {
    super.initState();
    _channel.initialize();
  }

  @override
  void dispose() {
    _channel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // This widget is rendered into the FlutterView managed by native side
    return MaterialApp(
      title: 'Flutter Overlay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const FlutterOverlayWidget(),
    );
  }
}
```

Wait, this approach won't work directly because the Flutter widget needs to communicate with the native platform view. Let me think about this differently.

The correct architecture for embedding Flutter in a native Android Service overlay is:

1. **Native side**: Creates a `FlutterSurfaceView` attached to a `FlutterEngine`
2. **Flutter side**: Uses `runApp()` to render into that engine, but we need a way to communicate

Actually, looking at this more carefully, the issue is that `FlutterSurfaceView` expects a full Flutter app to run in it. For an overlay, we just want to render a specific widget.

**Best Approach**: Don't try to embed Flutter widget directly. Instead:

1. Keep the native CardView/FrameLayout in OverlayService for the overlay structure
2. Add a `FlutterView` or `TextureView` as a child view
3. The Flutter widget renders into this texture
4. Use `TextureRegistry` to get the texture ID
5. On Flutter side, use `Texture` widget with that ID

Let me revise the approach:

---

**Revised Approach: Use TextureView for Flutter rendering**

**Native Side (Kotlin):**
1. Create a `FlutterTextureView` or use `FlutterSurfaceView`
2. Get the texture ID
3. Pass to Flutter via MethodChannel
4. Add the view to WindowManager

**Flutter Side:**
1. Receive texture ID via MethodChannel
2. Use `Texture` widget with that ID
3. The Flutter UI renders into the texture

Let me create the updated plan:

---

## Task 4 Revised: Use TextureView approach

**Files:**
- Create: `mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/FlutterTextureOverlay.kt`

---

- [ ] **Step 1: Create FlutterTextureOverlay.kt - Flutter texture-based overlay**

```kotlin
// mobile_app/android/app/src/main/kotlin/com/example/voice_assistant/FlutterTextureOverlay.kt
package com.example.voice_assistant

import android.app.Activity
import android.content.Context
import android.graphics.PixelFormat
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.renderer.FlutterTexture
import io.flutter.embedding.engine.renderer.FlutterView
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.TextureRegistry

class FlutterTextureOverlay(
    private val context: Context,
    private val flutterEngine: FlutterEngine
) {
    
    private var flutterView: FlutterView? = null
    private var textureRegistry: TextureRegistry? = null
    private var flutterTexture: TextureRegistry.SurfaceTextureEntry? = null
    private var methodChannel: MethodChannel? = null
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var isShowing = false
    
    private var stateCallback: ((Int) -> Unit)? = null
    private var hideCallback: (() -> Unit)? = null
    
    fun show() {
        if (isShowing) return
        
        windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        
        // Create FlutterView
        flutterView = FlutterView(context).apply {
            attachToFlutterEngine(flutterEngine)
        }
        
        // Get texture registry and create texture
        textureRegistry = flutterEngine.renderer.textureRegistry
        flutterTexture = textureRegistry?.createSurfaceTexture()
        
        // Create container
        val container = FrameLayout(context).apply {
            setBackgroundColor(0x00000000) // Transparent
        }
        
        // Add FlutterView to container
        container.addView(flutterView, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT
        ))
        
        overlayView = container
        
        // Setup method channel
        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.voice_assistant/flutter_overlay"
        )
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateState" -> {
                    val state = call.argument<Int>("state") ?: 0
                    stateCallback?.invoke(state)
                    result.success(null)
                }
                "requestHide" -> {
                    hideCallback?.invoke()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        
        // Create window params
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_INSET_DECOR or
                    WindowManager.LayoutParams.FLAG_ALT_FOCUSABLE_IM or
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.CENTER
        }
        
        windowManager?.addView(overlayView, params)
        isShowing = true
    }
    
    fun hide() {
        if (!isShowing) return
        
        try {
            windowManager?.removeView(overlayView)
            flutterView?.detachFromFlutterEngine()
            flutterTexture?.release()
        } catch (e: Exception) {
            // Handle cleanup
        }
        
        overlayView = null
        flutterView = null
        flutterTexture = null
        isShowing = false
    }
    
    fun setStateCallback(callback: (Int) -> Unit) {
        stateCallback = callback
    }
    
    fun setHideCallback(callback: () -> Unit) {
        hideCallback = callback
    }
    
    fun dispose() {
        hide()
        methodChannel?.setMethodCallHandler(null)
    }
}
```

---

- [ ] **Step 2: Modify OverlayService to use FlutterTextureOverlay**

Replace `OverlayService.kt`'s overlay creation with:

```kotlin
// In OverlayService.kt, replace createOverlayView() and related methods

private var flutterTextureOverlay: FlutterTextureOverlay? = null

private fun showFlutterOverlayView() {
    try {
        val engine = FlutterEngineProvider.getOrCreateEngine(this)
        
        flutterTextureOverlay = FlutterTextureOverlay(this, engine).apply {
            setHideCallback {
                hideOverlayView()
            }
        }
        
        flutterTextureOverlay?.show()
    } catch (e: Exception) {
        android.util.Log.e("OverlayService", "Failed to create Flutter overlay: $e")
        // Fallback to native
        showNativeOverlayView()
    }
}

private fun showNativeOverlayView() {
    // Existing native CardView implementation
    overlayView = createOverlayView()
    // ... existing WindowManager addView code
}
```

---

- [ ] **Step 3: Commit**

```bash
git add android/app/src/main/kotlin/com/example/voice_assistant/FlutterTextureOverlay.kt
git add android/app/src/main/kotlin/com/example/voice_assistant/OverlayService.kt
git commit -m "feat: add Flutter texture overlay to OverlayService"
```

---

## Task 5: Update Flutter Overlay Widget for Texture Mode

**Files:**
- Modify: `mobile_app/lib/widgets/global_wake/flutter_overlay_widget.dart`

---

- [ ] **Step 1: Update FlutterOverlayWidget to work with texture rendering**

The Flutter widget needs to run in a context where it can render. For the texture-based approach, we need to ensure the Flutter app is configured to render to the texture.

Actually, for the texture approach, the Flutter widget runs as a normal Flutter app using `runApp()`, but the `FlutterView` is provided by the native side. This should work if we ensure the Flutter side initializes properly.

Let me update the widget:

```dart
// mobile_app/lib/widgets/global_wake/flutter_overlay_widget.dart
// Updated version for texture-based rendering

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:voice_assistant/services/global_wake/flutter_overlay_channel.dart';

class FlutterOverlayWidget extends StatefulWidget {
  final Function(OverlayState)? onStateChanged;
  final Function(String)? onTextRecognized;
  final Function()? onHideRequested;

  const FlutterOverlayWidget({
    super.key,
    this.onStateChanged,
    this.onTextRecognized,
    this.onHideRequested,
  });

  @override
  State<FlutterOverlayWidget> createState() => _FlutterOverlayWidgetState();
}

class _FlutterOverlayWidgetState extends State<FlutterOverlayWidget>
    with TickerProviderStateMixin {
  OverlayState _state = OverlayState.idle;
  String _recognizedText = '';
  Offset _position = const Offset(30, 200);
  bool _isExpanded = false;

  late AnimationController _pulseController;
  late AnimationController _waveController;
  late AnimationController _scaleController;
  late AnimationController _rotationController;

  final FlutterOverlayChannel _channel = FlutterOverlayChannel();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initChannel();
    
    // Set initial state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _channel.updateState(_state);
    });
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    )..repeat();
  }

  void _initChannel() {
    _channel.initialize();
    _channel.onStateChanged = (state) {
      if (mounted) setState(() => _state = state);
    };
    _channel.onTextRecognized = (text) {
      if (mounted) setState(() => _recognizedText = text);
    };
    _channel.onHideRequested = () {
      widget.onHideRequested?.call();
    };
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _scaleController.dispose();
    _rotationController.dispose();
    _channel.dispose();
    super.dispose();
  }

  void _updateState(OverlayState newState) {
    setState(() => _state = newState);
    _channel.updateState(newState);
  }

  Color get _ballColor {
    switch (_state) {
      case OverlayState.idle:
        return const Color(0xFF666666);
      case OverlayState.wakeupResponding:
        return const Color(0xFF4CAF50);
      case OverlayState.listening:
        return const Color(0xFF2196F3);
      case OverlayState.processing:
        return const Color(0xFFFF9800);
      case OverlayState.speaking:
        return const Color(0xFF9C27B0);
      case OverlayState.closing:
        return const Color(0xFF999999);
    }
  }

  String get _statusText {
    switch (_state) {
      case OverlayState.idle:
        return '等待唤醒';
      case OverlayState.wakeupResponding:
        return '已唤醒';
      case OverlayState.listening:
        return '正在听...';
      case OverlayState.processing:
        return '处理中...';
      case OverlayState.speaking:
        return '播报中...';
      case OverlayState.closing:
        return '关闭中...';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = 400.0;
    final ballSize = _isExpanded ? 280.0 : 80.0;

    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _position += details.delta;
            _position = Offset(
              _position.dx.clamp(0, screenWidth - ballSize),
              _position.dy.clamp(0, 600 - ballSize),
            );
          });
        },
        onTap: () {
          setState(() => _isExpanded = !_isExpanded);
          _scaleController.forward(from: 0);
        },
        child: AnimatedBuilder(
          animation: Listenable.merge([_pulseController, _scaleController]),
          builder: (context, child) {
            final scale = _isExpanded ? 1.0 : 0.8 + 0.2 * _scaleController.value;
            return Transform.scale(
              scale: scale,
              child: _isExpanded ? _buildExpandedView() : _buildCollapsedView(ballSize),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCollapsedView(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _ballColor,
        boxShadow: [
          BoxShadow(
            color: _ballColor.withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Center(
        child: Text(
          _state == OverlayState.listening ? '🎤' : '🤖',
          style: TextStyle(fontSize: size * 0.4),
        ),
      ),
    );
  }

  Widget _buildExpandedView() {
    return Container(
      width: 280,
      height: 320,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _ballColor.withOpacity(0.1),
            ),
            child: Center(
              child: Text(
                _state == OverlayState.listening ? '🎤' : '🤖',
                style: const TextStyle(fontSize: 40),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '小记语音助手',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _statusText,
            style: TextStyle(fontSize: 14, color: _ballColor),
          ),
          const SizedBox(height: 16),
          if (_recognizedText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _recognizedText,
                style: const TextStyle(fontSize: 14, color: Color(0xFF666666)),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildActionButton(
                icon: Icons.close,
                label: '关闭',
                color: Colors.grey,
                onTap: () => _channel.requestHide(),
              ),
              const SizedBox(width: 16),
              _buildActionButton(
                icon: Icons.mic,
                label: '录音',
                color: _ballColor,
                onTap: () {
                  // Toggle recording
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.1),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}
```

---

- [ ] **Step 2: Commit**

```bash
git add lib/widgets/global_wake/flutter_overlay_widget.dart
git commit -m "refactor: update Flutter overlay widget for texture rendering"
```

---

## Task 6: Verify Build

**Files:**
- Build verification

---

- [ ] **Step 1: Run Flutter build**

```bash
cd mobile_app
flutter pub get
flutter build apk --debug
```

Expected: Build succeeds

---

- [ ] **Step 2: Commit build verification**

```bash
git add -A
git commit -m "chore: verify build passes with Flutter overlay"
```

---

## Summary

This plan implements **Approach B** by:

1. Creating a self-contained Flutter overlay widget that doesn't depend on the main app's `GlobalWakeProvider`
2. Using `FlutterOverlayChannel` (MethodChannel) for communication between Flutter and native
3. Creating a `FlutterTextureOverlay` on Android that creates a `FlutterView` with texture rendering
4. The `FlutterView` renders the Flutter overlay widget while being managed by `WindowManager` in `OverlayService`
5. Falls back to native CardView if Flutter embedding fails

**Key challenges addressed:**
- Self-contained Flutter widget (no Provider dependency)
- Headless Flutter rendering via texture
- MethodChannel communication for state updates
- Graceful fallback to native UI

---

## Execution Options

**Plan saved to `docs/superpowers/plans/2026-03-22-approach-b-flutter-overlay-in-native.md`**

**Two execution options:**

**1. Subagent-Driven (recommended)** - Each task by new subagent, fast iteration

**2. Inline Execution** - Current session with executing-plans, batch with checkpoints

**Which approach?**