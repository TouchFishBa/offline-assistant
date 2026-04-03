import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/tts_stream_chunker.dart';

void main() {
  group('TtsStreamChunker', () {
    test('only emits newly generated samples for cumulative snapshots', () {
      final chunker = TtsStreamChunker(flushSampleThreshold: 4);

      final first = chunker.push(
        Float32List.fromList(<double>[0.0, 0.5, -0.5, 1.0]),
      );
      final second = chunker.push(
        Float32List.fromList(<double>[0.0, 0.5, -0.5, 1.0, 0.25, -0.25]),
      );

      expect(first, hasLength(1));
      expect(_decodePcm16(first.single), <int>[0, 16383, -16383, 32767]);

      expect(second, isEmpty);

      final tail = chunker.finish();
      expect(tail, isNotNull);
      expect(_decodePcm16(tail!), <int>[8191, -8191]);
    });

    test('clips samples to valid pcm16 range', () {
      final chunker = TtsStreamChunker(flushSampleThreshold: 2);

      final chunks = chunker.push(
        Float32List.fromList(<double>[2.0, -2.0]),
      );

      expect(chunks, hasLength(1));
      expect(_decodePcm16(chunks.single), <int>[32767, -32768]);
    });

    test('returns null from finish when no buffered data remains', () {
      final chunker = TtsStreamChunker(flushSampleThreshold: 2);

      chunker.push(Float32List.fromList(<double>[0.1, 0.2]));

      expect(chunker.finish(), isNull);
    });
  });
}

List<int> _decodePcm16(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final values = <int>[];
  for (var offset = 0; offset < bytes.length; offset += 2) {
    values.add(data.getInt16(offset, Endian.little));
  }
  return values;
}
