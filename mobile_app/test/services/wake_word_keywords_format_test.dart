import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/services/wake_word_service.dart';

void main() {
  test('supports only 2-8 chinese characters for custom wake words', () {
    expect(isSupportedCustomWakeWord('小记同学'), isTrue);
    expect(isSupportedCustomWakeWord('小记123'), isFalse);
    expect(isSupportedCustomWakeWord('a'), isFalse);
  });

  group('buildWakeWordKeywordEntries', () {
    test('builds multiple pronunciation variants for words with weak tones', () {
      final entries = buildWakeWordKeywordEntries('儿子');

      expect(
        entries,
        containsAll(<String>[
          'ér z ǐ @儿子',
          'ér z i @儿子',
          'er z ǐ @儿子',
          'er z i @儿子',
        ]),
      );
    });
  });

  group('mergeWakeWordKeywordsFileContent', () {
    test('keeps bundled keywords unchanged when custom keywords are invalid', () {
      const bundled = 'n i3 h ao3 @你好\n';

      final merged = mergeWakeWordKeywordsFileContent(
        bundledContent: bundled,
        customKeywords: const <String>['早餐33元'],
      );

      expect(merged, bundled);
    });

    test('does not duplicate keywords already present in bundled file', () {
      const bundled = 'x iǎo j ì @小记\n';

      final merged = mergeWakeWordKeywordsFileContent(
        bundledContent: bundled,
        customKeywords: const <String>['小记'],
      );

      expect(merged, bundled);
    });

    test('appends custom chinese wake words using sherpa keyword format', () {
      const bundled = 'x iǎo j ì @小记\n';

      final merged = mergeWakeWordKeywordsFileContent(
        bundledContent: bundled,
        customKeywords: const <String>['小记同学'],
      );

      expect(
        merged,
        'x iǎo j ì t óng x ué @小记同学\n',
      );
    });

    test('appends all generated variants for custom wake words', () {
      const bundled = 'x iǎo j ì @小记\n';

      final merged = mergeWakeWordKeywordsFileContent(
        bundledContent: bundled,
        customKeywords: const <String>['儿子'],
      );

      expect(
        merged,
        'ér z ǐ @儿子\n'
        'ér z i @儿子\n'
        'er z ǐ @儿子\n'
        'er z i @儿子\n',
      );
    });
  });
}
