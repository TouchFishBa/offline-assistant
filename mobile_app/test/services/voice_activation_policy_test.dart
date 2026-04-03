import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/voice_activation_policy.dart';

void main() {
  test('background wake microphone handoff delay stays conservative', () {
    expect(
      backgroundWakeMicrophoneHandoffDelay,
      const Duration(milliseconds: 450),
    );
  });

  group('shouldActivateWakeWordRuntime', () {
    test('returns true while app is in foreground when wake word is enabled',
        () {
      expect(
        shouldActivateWakeWordRuntime(
          wakeWordEnabled: true,
          isAppInForeground: true,
        ),
        isTrue,
      );
    });

    test('returns true whenever wake word is enabled', () {
      expect(
        shouldActivateWakeWordRuntime(
          wakeWordEnabled: true,
          isAppInForeground: false,
        ),
        isTrue,
      );
      expect(
        shouldActivateWakeWordRuntime(
          wakeWordEnabled: false,
          isAppInForeground: false,
        ),
        isFalse,
      );
    });
  });

  group('shouldSyncWakeWordRuntime', () {
    test('returns false while foreground wake flow is active', () {
      expect(
        shouldSyncWakeWordRuntime(
          wakeWordEnabled: true,
          isForegroundWakeFlowRunning: true,
          isBackgroundWakeFlowRunning: false,
        ),
        isFalse,
      );
    });

    test('returns false while background wake flow is active', () {
      expect(
        shouldSyncWakeWordRuntime(
          wakeWordEnabled: true,
          isForegroundWakeFlowRunning: false,
          isBackgroundWakeFlowRunning: true,
        ),
        isFalse,
      );
    });

    test('returns true only when wake runtime is enabled and no flow is active',
        () {
      expect(
        shouldSyncWakeWordRuntime(
          wakeWordEnabled: true,
          isForegroundWakeFlowRunning: false,
          isBackgroundWakeFlowRunning: false,
        ),
        isTrue,
      );
      expect(
        shouldSyncWakeWordRuntime(
          wakeWordEnabled: false,
          isForegroundWakeFlowRunning: false,
          isBackgroundWakeFlowRunning: false,
        ),
        isFalse,
      );
    });
  });

  group('shouldRestartWakeWordListener', () {
    test('returns false when listener is already initialized and listening',
        () {
      expect(
        shouldRestartWakeWordListener(
          isInitialized: true,
          isListening: true,
        ),
        isFalse,
      );
    });

    test('returns true when listener is not initialized or not listening', () {
      expect(
        shouldRestartWakeWordListener(
          isInitialized: false,
          isListening: false,
        ),
        isTrue,
      );
      expect(
        shouldRestartWakeWordListener(
          isInitialized: true,
          isListening: false,
        ),
        isTrue,
      );
    });
  });

  group('shouldKeepWakeWordForegroundService', () {
    test('returns true when app is in background and wake word is enabled', () {
      expect(
        shouldKeepWakeWordForegroundService(
          wakeWordEnabled: true,
          isAppInForeground: false,
          isForegroundWakeFlowRunning: false,
          isBackgroundWakeFlowRunning: false,
        ),
        isTrue,
      );
    });

    test('returns true while a wake flow is active', () {
      expect(
        shouldKeepWakeWordForegroundService(
          wakeWordEnabled: true,
          isAppInForeground: true,
          isForegroundWakeFlowRunning: true,
          isBackgroundWakeFlowRunning: false,
        ),
        isTrue,
      );
      expect(
        shouldKeepWakeWordForegroundService(
          wakeWordEnabled: true,
          isAppInForeground: true,
          isForegroundWakeFlowRunning: false,
          isBackgroundWakeFlowRunning: true,
        ),
        isTrue,
      );
    });

    test('returns false when app is foreground and no wake flow is active', () {
      expect(
        shouldKeepWakeWordForegroundService(
          wakeWordEnabled: true,
          isAppInForeground: true,
          isForegroundWakeFlowRunning: false,
          isBackgroundWakeFlowRunning: false,
        ),
        isFalse,
      );
    });
  });

  group('resolveWakeWordRuntimeState', () {
    test('preserves desired enabled state when permissions are missing', () {
      final state = resolveWakeWordRuntimeState(
        persistedEnabled: true,
        microphonePermission: false,
        overlayPermission: true,
      );

      expect(state.desiredEnabled, isTrue);
      expect(state.runtimeEnabled, isFalse);
    });
  });
}
