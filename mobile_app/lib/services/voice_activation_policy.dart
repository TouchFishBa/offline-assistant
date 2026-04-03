class WakeWordRuntimeState {
  const WakeWordRuntimeState({
    required this.desiredEnabled,
    required this.runtimeEnabled,
  });

  final bool desiredEnabled;
  final bool runtimeEnabled;
}

WakeWordRuntimeState resolveWakeWordRuntimeState({
  required bool persistedEnabled,
  required bool microphonePermission,
  required bool overlayPermission,
}) {
  return WakeWordRuntimeState(
    desiredEnabled: persistedEnabled,
    runtimeEnabled:
        persistedEnabled && microphonePermission && overlayPermission,
  );
}

bool shouldActivateWakeWordRuntime({
  required bool wakeWordEnabled,
  required bool isAppInForeground,
}) {
  return wakeWordEnabled;
}

bool shouldSyncWakeWordRuntime({
  required bool wakeWordEnabled,
  required bool isForegroundWakeFlowRunning,
  required bool isBackgroundWakeFlowRunning,
}) {
  if (!wakeWordEnabled) {
    return false;
  }

  return !isForegroundWakeFlowRunning && !isBackgroundWakeFlowRunning;
}

bool shouldRestartWakeWordListener({
  required bool isInitialized,
  required bool isListening,
}) {
  return !(isInitialized && isListening);
}

bool shouldKeepWakeWordForegroundService({
  required bool wakeWordEnabled,
  required bool isAppInForeground,
  required bool isForegroundWakeFlowRunning,
  required bool isBackgroundWakeFlowRunning,
}) {
  // 始终在唤醒词启用时保持前台服务运行。
  // Android 14+ 要求 microphone 类型的前台服务必须在 App 处于前台时启动，
  // 如果仅在后台时启动会被系统拒绝。所以前台时也要保持服务运行。
  return wakeWordEnabled;
}
