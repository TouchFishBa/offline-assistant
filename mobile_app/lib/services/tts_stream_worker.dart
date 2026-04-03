import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

import 'tts_stream_chunker.dart';
import 'tts_stream_worker_protocol.dart';

void ttsStreamWorkerMain(Map<String, Object?> message) {
  final replyPort = message['replyPort'];
  if (replyPort is! SendPort) {
    throw ArgumentError('replyPort is missing');
  }

  sherpa_onnx.OfflineTts? tts;

  try {
    sherpa_onnx.initBindings();

    final config = sherpa_onnx.OfflineTtsConfig(
      model: sherpa_onnx.OfflineTtsModelConfig(
        kokoro: sherpa_onnx.OfflineTtsKokoroModelConfig(
          model: message['modelPath']! as String,
          voices: message['voicesPath']! as String,
          tokens: message['tokensPath']! as String,
          dataDir: message['dataDir']! as String,
          lexicon: message['lexiconPath']! as String,
        ),
        numThreads: 4,
        debug: true,
        provider: 'cpu',
      ),
      maxNumSenetences: 1,
      silenceScale: 0.2,
    );

    tts = sherpa_onnx.OfflineTts(config);
    final chunker = TtsStreamChunker(
      flushSampleThreshold: message['flushSampleThreshold']! as int,
    );
    final generationConfig = sherpa_onnx.OfflineTtsGenerationConfig(
      sid: message['speakerId']! as int,
      speed: message['speed']! as double,
    );

    final audio = tts.generateWithConfig(
      text: message['text']! as String,
      config: generationConfig,
      onProgress: (Float32List samples, double progress) {
        final chunks = chunker.push(samples);
        for (final chunk in chunks) {
          replyPort.send(TtsStreamWorkerChunk(chunk).toMessage());
        }
        return 1;
      },
    );

    if (audio.samples.isEmpty) {
      throw StateError('TTS generated empty audio');
    }

    final trailingChunks = chunker.push(audio.samples);
    for (final chunk in trailingChunks) {
      replyPort.send(TtsStreamWorkerChunk(chunk).toMessage());
    }

    final tail = chunker.finish();
    if (tail != null && tail.isNotEmpty) {
      replyPort.send(TtsStreamWorkerChunk(tail).toMessage());
    }

    replyPort.send(
      TtsStreamWorkerComplete(
        totalSamples: audio.samples.length,
        sampleRate: audio.sampleRate,
      ).toMessage(),
    );
  } catch (e) {
    replyPort.send(TtsStreamWorkerError('$e').toMessage());
  } finally {
    tts?.free();
  }
}
