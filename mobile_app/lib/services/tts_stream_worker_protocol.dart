import 'dart:isolate';
import 'dart:typed_data';

class TtsStreamWorkerRequest {
  const TtsStreamWorkerRequest({
    required this.replyPort,
    required this.modelPath,
    required this.voicesPath,
    required this.tokensPath,
    required this.dataDir,
    required this.lexiconPath,
    required this.text,
    required this.speed,
    required this.speakerId,
    required this.flushSampleThreshold,
  });

  Map<String, Object> toMessage() => <String, Object>{
        'replyPort': replyPort,
        'modelPath': modelPath,
        'voicesPath': voicesPath,
        'tokensPath': tokensPath,
        'dataDir': dataDir,
        'lexiconPath': lexiconPath,
        'text': text,
        'speed': speed,
        'speakerId': speakerId,
        'flushSampleThreshold': flushSampleThreshold,
      };

  final SendPort replyPort;
  final String modelPath;
  final String voicesPath;
  final String tokensPath;
  final String dataDir;
  final String lexiconPath;
  final String text;
  final double speed;
  final int speakerId;
  final int flushSampleThreshold;
}

sealed class TtsStreamWorkerEvent {
  const TtsStreamWorkerEvent();

  Map<String, Object> toMessage();

  static TtsStreamWorkerEvent fromMessage(Object? message) {
    if (message is! Map) {
      throw ArgumentError('Invalid worker message: $message');
    }

    final kind = message['kind'];
    switch (kind) {
      case 'chunk':
        return TtsStreamWorkerChunk(message['pcmBytes'] as Uint8List);
      case 'complete':
        return TtsStreamWorkerComplete(
          totalSamples: message['totalSamples'] as int,
          sampleRate: message['sampleRate'] as int,
        );
      case 'error':
        return TtsStreamWorkerError(message['message'] as String);
      default:
        throw ArgumentError('Unknown worker message kind: $kind');
    }
  }
}

class TtsStreamWorkerChunk extends TtsStreamWorkerEvent {
  const TtsStreamWorkerChunk(this.pcmBytes);

  @override
  Map<String, Object> toMessage() => <String, Object>{
        'kind': 'chunk',
        'pcmBytes': pcmBytes,
      };

  final Uint8List pcmBytes;
}

class TtsStreamWorkerComplete extends TtsStreamWorkerEvent {
  const TtsStreamWorkerComplete({
    required this.totalSamples,
    required this.sampleRate,
  });

  @override
  Map<String, Object> toMessage() => <String, Object>{
        'kind': 'complete',
        'totalSamples': totalSamples,
        'sampleRate': sampleRate,
      };

  final int totalSamples;
  final int sampleRate;
}

class TtsStreamWorkerError extends TtsStreamWorkerEvent {
  const TtsStreamWorkerError(this.message);

  @override
  Map<String, Object> toMessage() => <String, Object>{
        'kind': 'error',
        'message': message,
      };

  final String message;
}
