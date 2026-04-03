import 'package:lpinyin/lpinyin.dart';

const supported = <String>['zh','ch','sh','b','p','m','f','d','t','n','l','g','k','h','j','q','x','r','z','c','s','y','w'];
String? encode(String phrase) {
  final pinyin = PinyinHelper.getPinyinE(phrase, separator: ' ', format: PinyinFormat.WITH_TONE_MARK, defPinyin: '').trim();
  if (pinyin.isEmpty) return null;
  final syllables = pinyin.split(RegExp(r'\s+')).where((e)=>e.isNotEmpty).toList();
  final encoded = <String>[];
  for (final syllable in syllables) {
    String? out;
    for (final initial in supported) {
      if (syllable.startsWith(initial)) {
        final finalPart = syllable.substring(initial.length);
        if (finalPart.isEmpty) return null;
        out = '$initial $finalPart';
        break;
      }
    }
    encoded.add(out ?? syllable);
  }
  return '${encoded.join(' ')} @$phrase';
}
void main() {
  for (final word in ['儿子','鲍勃','芝麻','小记']) {
    final py = PinyinHelper.getPinyinE(word, separator: ' ', format: PinyinFormat.WITH_TONE_MARK, defPinyin: '');
    print('$word => pinyin=$py | encoded=${encode(word)}');
  }
}
