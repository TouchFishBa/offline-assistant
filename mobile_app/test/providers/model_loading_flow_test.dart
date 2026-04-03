import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_assistant/providers/app_provider.dart';

const MethodChannel _overlayChannel =
    MethodChannel('com.xiaoji/floating_overlay_method');

class TestAppProvider extends AppProvider {
  TestAppProvider({
    required this.sttGate,
    this.llmDelay = Duration.zero,
  }) : super();

  final Completer<void> sttGate;
  final Duration llmDelay;
  final List<String> events = <String>[];

  @override
  Future<void> loadBuiltinModel() async {
    events.add('llm:${modelLoadingStage.name}');
    if (llmDelay > Duration.zero) {
      await Future<void>.delayed(llmDelay);
    }
  }

  @override
  Future<void> initializeSenseVoice() async {
    events.add('stt-start:${modelLoadingStage.name}');
    await sttGate.future;
    events.add('stt-end:${modelLoadingStage.name}');
  }

  @override
  Future<void> initializeTtsService() async {
    events.add('tts:${modelLoadingStage.name}');
  }

  @override
  Future<void> refreshWakeWordSettings({bool syncRuntime = false}) async {
    events.add('sync:${modelLoadingStage.name}');
  }

  @override
  Future<bool> checkAndRequestPermission() async {
    events.add('permission');
    return true;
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

  test('startup with wake_word_enabled=true enters blocking loading state',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'wake_word_enabled': true,
    });

    final sttGate = Completer<void>();
    final provider = TestAppProvider(
      sttGate: sttGate,
      llmDelay: const Duration(milliseconds: 20),
    );

    final bootstrapFuture = provider.bootstrapAppOnLaunch();
    await waitForCondition(() => provider.isBlockingModelLoading);

    expect(provider.isBlockingModelLoading, isTrue);
    expect(provider.modelLoadingStage, ModelLoadingStage.llm);
    expect(provider.events, contains('llm:llm'));

    await waitForCondition(() => provider.events.contains('stt-start:stt'));
    expect(provider.modelLoadingStage, ModelLoadingStage.stt);

    sttGate.complete();
    await bootstrapFuture;
    await waitForCondition(() => !provider.isBlockingModelLoading);

    expect(provider.isBlockingModelLoading, isFalse);
    expect(provider.events, contains('tts:tts'));
    expect(provider.events, contains('sync:syncing'));

    provider.dispose();
  });

  test('startup with wake_word_enabled=false still shows llm blocking stage first',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'wake_word_enabled': false,
    });

    final sttGate = Completer<void>();
    final provider = TestAppProvider(
      sttGate: sttGate,
      llmDelay: const Duration(milliseconds: 20),
    );

    final bootstrapFuture = provider.bootstrapAppOnLaunch();
    await waitForCondition(() => provider.isBlockingModelLoading);

    expect(provider.modelLoadingStage, ModelLoadingStage.llm);
    expect(provider.events, contains('llm:llm'));

    await bootstrapFuture;
    await waitForCondition(() => !provider.isBlockingModelLoading);

    expect(provider.events.where((event) => event.startsWith('stt-')), isEmpty);
    expect(provider.events.where((event) => event.startsWith('tts:')), isEmpty);
    expect(provider.events.where((event) => event.startsWith('sync:')), isEmpty);

    provider.dispose();
  });

  test('enable flow enters blocking loading state after toggle on', () async {
    final sttGate = Completer<void>();
    final provider = TestAppProvider(sttGate: sttGate);

    final enableFuture = provider.enableWakeWordFeature();
    await waitForCondition(() => provider.isBlockingModelLoading);

    expect(provider.isBlockingModelLoading, isTrue);
    expect(provider.modelLoadingStage, ModelLoadingStage.stt);
    expect(provider.events, contains('permission'));
    expect(provider.events, contains('stt-start:stt'));

    sttGate.complete();
    final enabled = await enableFuture;
    await waitForCondition(() => !provider.isBlockingModelLoading);

    expect(enabled, isTrue);
    expect(provider.isBlockingModelLoading, isFalse);
    expect(provider.events, contains('tts:tts'));
    expect(provider.events, contains('sync:syncing'));

    provider.dispose();
  });

  test('startWakeWordService refreshes persisted wake-word state first',
      () async {
    final sttGate = Completer<void>()..complete();
    final provider = TestAppProvider(sttGate: sttGate);

    await provider.startWakeWordService();

    expect(provider.events, contains('sync:idle'));

    provider.dispose();
  });
}
