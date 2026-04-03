import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform(this.tempPath);

  final String tempPath;

  @override
  Future<String?> getTemporaryPath() async => tempPath;
}

Future<String> _copyAssetToTemp(String tempDirPath, String assetPath) async {
  final fileName = assetPath.split('/').last;
  final targetPath = '$tempDirPath/$fileName';
  final targetFile = File(targetPath);
  if (await targetFile.exists() && await targetFile.length() > 0) {
    return targetPath;
  }

  final data = await rootBundle.load(assetPath);
  await targetFile.writeAsBytes(data.buffer.asUint8List());
  return targetPath;
}

Future<String> _copyEspeakNgData(String tempDirPath) async {
  final targetDir = Directory('$tempDirPath/espeak-ng-data');
  if (!await targetDir.exists()) {
    await targetDir.create(recursive: true);
  }

  const files = <String>[
    'phondata',
    'phondata-manifest',
    'phonindex',
    'phontab',
    'intonations',
    'en_dict',
    'cmn_dict',
  ];

  for (final file in files) {
    final targetFile = File('${targetDir.path}/$file');
    if (await targetFile.exists() && await targetFile.length() > 0) {
      continue;
    }
    final data =
        await rootBundle.load('assets/models/kokoro/espeak-ng-data/$file');
    await targetFile.writeAsBytes(data.buffer.asUint8List());
  }

  return targetDir.path;
}

int _countNonZero(List<double> samples) {
  var count = 0;
  for (final sample in samples) {
    if (sample.abs() > 1.0e-6) {
      count++;
    }
  }
  return count;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('kokoro official-ish config generates non-silent zh audio for at least one speaker', () async {
    final tempDir = await Directory.systemTemp.createTemp('kokoro-smoke-');
    PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
    sherpa_onnx.initBindings();

    final modelPath =
        await _copyAssetToTemp(tempDir.path, 'assets/models/kokoro/model.int8.onnx');
    final voicesPath =
        await _copyAssetToTemp(tempDir.path, 'assets/models/kokoro/voices.bin');
    final tokensPath =
        await _copyAssetToTemp(tempDir.path, 'assets/models/kokoro/tokens.txt');
    final lexiconZhPath =
        await _copyAssetToTemp(tempDir.path, 'assets/models/kokoro/lexicon-zh.txt');
    final lexiconUsEnPath = await _copyAssetToTemp(
      tempDir.path,
      'assets/models/kokoro/lexicon-us-en.txt',
    );
    final phoneZhFstPath =
        await _copyAssetToTemp(tempDir.path, 'assets/models/kokoro/phone-zh.fst');
    final dateZhFstPath =
        await _copyAssetToTemp(tempDir.path, 'assets/models/kokoro/date-zh.fst');
    final numberZhFstPath = await _copyAssetToTemp(
      tempDir.path,
      'assets/models/kokoro/number-zh.fst',
    );
    final dataDir = await _copyEspeakNgData(tempDir.path);

    final tts = sherpa_onnx.OfflineTts(
      sherpa_onnx.OfflineTtsConfig(
        model: sherpa_onnx.OfflineTtsModelConfig(
          kokoro: sherpa_onnx.OfflineTtsKokoroModelConfig(
            model: modelPath,
            voices: voicesPath,
            tokens: tokensPath,
            dataDir: dataDir,
            lexicon: '$lexiconZhPath,$lexiconUsEnPath',
            lang: 'zh',
          ),
          numThreads: 1,
          debug: false,
          provider: 'cpu',
        ),
        ruleFsts: '$phoneZhFstPath,$dateZhFstPath,$numberZhFstPath',
        maxNumSenetences: 1,
        silenceScale: 0.2,
      ),
    );

    final candidates = <int>[0, 3, 45, 65];
    final diagnostics = <String>[];
    var foundNonSilent = false;

    for (final sid in candidates) {
      final audio = tts.generate(text: '我在', sid: sid, speed: 1.0);
      final nonZero = _countNonZero(audio.samples);
      diagnostics.add(
        'sid=$sid sampleRate=${audio.sampleRate} samples=${audio.samples.length} nonZero=$nonZero',
      );
      if (audio.samples.isNotEmpty && nonZero > 0) {
        foundNonSilent = true;
        break;
      }
    }

    tts.free();

    expect(
      foundNonSilent,
      isTrue,
      reason: diagnostics.join(' | '),
    );
  });
}
