import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/tts_service.dart';

void main() {
  group('TTS money speech formatting', () {
    test('formats whole yuan colloquially', () {
      final result = TTSService.debugFormatMoneyText(
        '\u4eca\u5929\u6d88\u8d39\u5171\u4e00\u7b14\uff0c\u4e00\u51712.00\u5143',
      );

      expect(
        result,
        '\u4eca\u5929\u6d88\u8d39\u5171\u4e00\u7b14\uff0c\u4e00\u5171\u4e24\u5143',
      );
    });

    test('formats yuan and jiao naturally', () {
      final result = TTSService.debugFormatMoneyText(
        '\u5348\u996d\u82b1\u4e862.30\u5143',
      );

      expect(result, '\u5348\u996d\u82b1\u4e86\u4e24\u5143\u4e09\u89d2');
    });

    test('formats fen only naturally', () {
      final result = TTSService.debugFormatMoneyText(
        '\u4f18\u60e00.05\u5143',
      );

      expect(result, '\u4f18\u60e0\u4e94\u5206');
    });

    test('does not change non money decimals', () {
      final result = TTSService.debugFormatMoneyText(
        '\u8bf7\u57281.5\u79d2\u540e\u63d0\u9192\u6211',
      );

      expect(result, '\u8bf7\u57281.5\u79d2\u540e\u63d0\u9192\u6211');
    });

    test('formats large amounts with complete integer speech', () {
      final result = TTSService.debugFormatMoneyText(
        '\u4e00\u517140110.88\u5143',
      );

      expect(
        result,
        '\u4e00\u5171\u56db\u4e07\u96f6\u4e00\u767e\u4e00\u5341\u5143\u516b\u89d2\u516b\u5206',
      );
    });

    test('rewrites money narration to avoid comma-based sentence split', () {
      final result = TTSService.debugNormalizeMoneyNarrationForStreaming(
        '\u4eca\u5929\u6d88\u8d39\u5171\u4e09\u7b14\uff0c\u4e00\u517140110.88\u5143',
      );

      expect(
        result,
        '\u4eca\u5929\u6d88\u8d39\u5171\u4e09\u7b14\u4e00\u5171\u56db\u4e07\u96f6\u4e00\u767e\u4e00\u5341\u5143\u516b\u89d2\u516b\u5206',
      );
    });
  });
}
