import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/app_startup_orchestrator.dart';

void main() {
  test('bootstrap only loads llm when voice features are not enabled', () async {
    final calls = <String>[];

    final orchestrator = AppStartupOrchestrator(
      loadLlm: () async {
        calls.add('loadLlm');
      },
      shouldPrepareVoiceFeatures: () async {
        calls.add('shouldPrepareVoiceFeatures');
        return false;
      },
      prepareVoiceFeatures: () async {
        calls.add('prepareVoiceFeatures');
      },
    );

    await orchestrator.bootstrap();
    await Future<void>.delayed(Duration.zero);

    expect(calls, ['loadLlm', 'shouldPrepareVoiceFeatures']);
    expect(orchestrator.voiceInitialization, isNull);
  });

  test('bootstrap schedules voice features after llm when enabled', () async {
    final calls = <String>[];
    final voiceReady = Completer<void>();

    final orchestrator = AppStartupOrchestrator(
      loadLlm: () async {
        calls.add('loadLlm');
      },
      shouldPrepareVoiceFeatures: () async {
        calls.add('shouldPrepareVoiceFeatures');
        return true;
      },
      prepareVoiceFeatures: () async {
        calls.add('prepareVoiceFeatures');
        voiceReady.complete();
      },
    );

    await orchestrator.bootstrap();

    expect(calls, ['loadLlm', 'shouldPrepareVoiceFeatures']);
    expect(orchestrator.voiceInitialization, isNotNull);

    await voiceReady.future;

    expect(
      calls,
      ['loadLlm', 'shouldPrepareVoiceFeatures', 'prepareVoiceFeatures'],
    );
  });
}
