import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/app_provider.dart';

const MethodChannel _overlayChannel =
    MethodChannel('com.xiaoji/floating_overlay_method');

class TimeoutSafeAppProvider extends AppProvider {
  TimeoutSafeAppProvider({
    required this.ttsGate,
  }) : super();

  final Completer<void> ttsGate;
  final List<String> events = <String>[];

  @override
  Duration get blockingTtsInitializationTimeout =>
      const Duration(milliseconds: 100);

  @override
  Future<bool> checkAndRequestPermission() async {
    events.add('permission');
    return true;
  }

  @override
  Future<void> initializeSenseVoice() async {
    events.add('stt:${modelLoadingStage.name}');
  }

  @override
  Future<void> initializeTtsService() async {
    events.add('tts-init:${modelLoadingStage.name}');
    await ttsGate.future;
  }

  @override
  Future<void> refreshWakeWordSettings({bool syncRuntime = false}) async {
    events.add('sync:${modelLoadingStage.name}:$syncRuntime');
  }
}

Future<void> waitForCondition(
  bool Function() predicate, {
  Duration timeout = const Duration(milliseconds: 200),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (predicate()) return;
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
  expect(predicate(), isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_overlayChannel, (call) async {
      switch (call.method) {
        case 'checkOverlayPermission':
          return true;
        case 'openOverlaySettings':
          return null;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_overlayChannel, null);
  });

  test('enable flow clears blocking loading state when TTS init hangs', () async {
    final provider = TimeoutSafeAppProvider(ttsGate: Completer<void>());

    final enableFuture = provider.enableWakeWordFeature();
    await waitForCondition(() => provider.modelLoadingStage == ModelLoadingStage.tts);
    await Future<void>.delayed(const Duration(milliseconds: 150));

    expect(
      provider.isBlockingModelLoading,
      isFalse,
      reason:
          'Wake-word enable must not keep the UI in a permanent loading state when TTS preparation stalls.',
    );

    final enabled = await enableFuture.timeout(
      const Duration(milliseconds: 50),
      onTimeout: () => false,
    );

    expect(enabled, isFalse);
    expect(provider.events, contains('permission'));
    expect(provider.events, contains('tts-init:tts'));

    provider.dispose();
  });
}
