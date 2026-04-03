import 'dart:typed_data';

class TtsStreamChunker {
  TtsStreamChunker({this.flushSampleThreshold = 4096})
    : assert(flushSampleThreshold > 0);

  final int flushSampleThreshold;
  final List<int> _pendingPcmBytes = <int>[];
  int _consumedSamples = 0;

  List<Uint8List> push(Float32List cumulativeSamples) {
    if (cumulativeSamples.isEmpty) {
      return const <Uint8List>[];
    }

    final safeStart = _consumedSamples.clamp(0, cumulativeSamples.length);
    if (safeStart >= cumulativeSamples.length) {
      return const <Uint8List>[];
    }

    for (var i = safeStart; i < cumulativeSamples.length; i++) {
      final value = (cumulativeSamples[i] * 32767.0).toInt().clamp(
        -32768,
        32767,
      );
      _pendingPcmBytes.add(value & 0xFF);
      _pendingPcmBytes.add((value >> 8) & 0xFF);
    }

    _consumedSamples = cumulativeSamples.length;
    return _drainReadyChunks();
  }

  Uint8List? finish() {
    if (_pendingPcmBytes.isEmpty) {
      return null;
    }

    final bytes = Uint8List.fromList(_pendingPcmBytes);
    _pendingPcmBytes.clear();
    return bytes;
  }

  List<Uint8List> _drainReadyChunks() {
    final chunks = <Uint8List>[];
    final thresholdBytes = flushSampleThreshold * 2;

    while (_pendingPcmBytes.length >= thresholdBytes) {
      chunks.add(
        Uint8List.fromList(_pendingPcmBytes.sublist(0, thresholdBytes)),
      );
      _pendingPcmBytes.removeRange(0, thresholdBytes);
    }

    return chunks;
  }
}
