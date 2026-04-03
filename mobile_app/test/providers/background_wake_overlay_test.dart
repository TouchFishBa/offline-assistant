import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/providers/app_provider.dart';

const MethodChannel _overlayChannel =
    MethodChannel('com.xiaoji/floating_overlay_method');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('background wake starts floating service before showing native overlay',
      () async {
    final calls = <String>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_overlayChannel, (call) async {
      calls.add(call.method);
      return true;
    });

    final provider = AppProvider();
    provider.debugSetAppInForeground(false);

    await provider.debugHandleWakeWordDetected();

    expect(
      calls,
      containsAllInOrder(<String>['startService', 'wakeScreen', 'showUI']),
    );

    provider.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_overlayChannel, null);
  });

  test('background wake does not depend on foreground floating widget flag',
      () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_overlayChannel, (call) async => true);

    final provider = AppProvider();
    provider.debugSetAppInForeground(false);

    await provider.debugHandleWakeWordDetected();

    expect(provider.wakeWordTriggered, isFalse);

    provider.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_overlayChannel, null);
  });
}
