import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/tts_stream_worker_protocol.dart';

void main() {
  group('TtsStreamWorkerProtocol', () {
    test('request serializes required runtime fields', () {
      final request = TtsStreamWorkerRequest(
        replyPort: RawReceivePort().sendPort,
        modelPath: '/tmp/model.onnx',
        voicesPath: '/tmp/voices.bin',
        tokensPath: '/tmp/tokens.txt',
        dataDir: '/tmp/espeak',
        lexiconPath: '/tmp/lexicon.txt',
        text: '测试',
        speed: 1.0,
        speakerId: 22,
        flushSampleThreshold: 4096,
      );

      final message = request.toMessage();

      expect(message['modelPath'], '/tmp/model.onnx');
      expect(message['voicesPath'], '/tmp/voices.bin');
      expect(message['tokensPath'], '/tmp/tokens.txt');
      expect(message['dataDir'], '/tmp/espeak');
      expect(message['lexiconPath'], '/tmp/lexicon.txt');
      expect(message['text'], '测试');
      expect(message['speakerId'], 22);
      expect(message['flushSampleThreshold'], 4096);
      expect(message['replyPort'], isA<SendPort>());
    });

    test('chunk event keeps pcm bytes intact', () {
      final bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final message = TtsStreamWorkerChunk(bytes).toMessage();
      final decoded = TtsStreamWorkerEvent.fromMessage(message);

      expect(decoded, isA<TtsStreamWorkerChunk>());
      expect((decoded as TtsStreamWorkerChunk).pcmBytes, bytes);
    });

    test('complete and error events decode correctly', () {
      final complete = TtsStreamWorkerEvent.fromMessage(
        const TtsStreamWorkerComplete(
          totalSamples: 123,
          sampleRate: 24000,
        ).toMessage(),
      );
      final error = TtsStreamWorkerEvent.fromMessage(
        const TtsStreamWorkerError('boom').toMessage(),
      );

      expect(complete, isA<TtsStreamWorkerComplete>());
      expect((complete as TtsStreamWorkerComplete).totalSamples, 123);
      expect(complete.sampleRate, 24000);

      expect(error, isA<TtsStreamWorkerError>());
      expect((error as TtsStreamWorkerError).message, 'boom');
    });
  });
}
