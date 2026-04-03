class AppStartupOrchestrator {
  AppStartupOrchestrator({
    required this.loadLlm,
    required this.shouldPrepareVoiceFeatures,
    required this.prepareVoiceFeatures,
  });

  final Future<void> Function() loadLlm;
  final Future<bool> Function() shouldPrepareVoiceFeatures;
  final Future<void> Function() prepareVoiceFeatures;

  Future<void>? _voiceInitialization;
  Future<void>? get voiceInitialization => _voiceInitialization;

  Future<void> bootstrap() async {
    await loadLlm();

    final prepareVoice = await shouldPrepareVoiceFeatures();
    if (!prepareVoice || _voiceInitialization != null) {
      return;
    }

    _voiceInitialization = Future<void>(() async {
      await prepareVoiceFeatures();
    });
  }
}
