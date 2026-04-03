import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/providers/app_provider.dart';

class LookupTtsAwaitingAppProvider extends AppProvider {
  LookupTtsAwaitingAppProvider(this.lookupTtsGate);

  final Completer<void> lookupTtsGate;
  bool lookupTtsStarted = false;

  @override
  Future<String> debugLookup(Map<String, dynamic> cmd) async {
    return '没有找到关于日程的待办记录';
  }

  @override
  Future<void> initializeTtsForTesting() async {}

  @override
  Future<void> speakLookupResultForTesting(String text) async {
    lookupTtsStarted = true;
    await lookupTtsGate.future;
  }
}

void main() {
  test('LOOKUP waits for TTS completion before finishing command', () async {
    final gate = Completer<void>();
    final provider = LookupTtsAwaitingAppProvider(gate);
    var completed = false;

    final future = provider.debugExecuteCommand(<String, dynamic>{
      'type': 'LOOKUP',
      'lookupType': 'TODO',
      'keyword': '日程',
      'target': '_',
    });
    future.then((_) {
      completed = true;
    });

    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(provider.lookupTtsStarted, isTrue);
    expect(completed, isFalse);

    gate.complete();

    await expectLater(
      future,
      completion('追溯结果：没有找到关于日程的待办记录'),
    );
  });
}
