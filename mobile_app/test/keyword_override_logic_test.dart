import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/providers/app_provider.dart';

void main() {
  test('命中用户子类关键词时优先使用子类', () {
    final resolved = resolveTypeIdWithUserKeywords(
      modelTypeId: '0',
      content: '牧神记看到了大结局',
      keywordToTypeId: {
        '牧神记': 'sub-media-1',
      },
      allowedTypeIds: {'sub-media-1', 'sub-media-2'},
    );

    expect(resolved, 'sub-media-1');
  });

  test('未命中用户关键词时回退模型类型', () {
    final resolved = resolveTypeIdWithUserKeywords(
      modelTypeId: '0',
      content: '今天看了纪录片',
      keywordToTypeId: {
        '牧神记': 'sub-media-1',
      },
      allowedTypeIds: {'sub-media-1', 'sub-media-2'},
    );

    expect(resolved, '0');
  });

  test('跨父类命中关键词时按用户子类归属并修正父类', () {
    final resolved = resolveRecordTypeByUserKeywords(
      modelRootTypeId: '0',
      content: '牧神记看到了大结局',
      keywordToTypeId: {
        '牧神记': 'todo-anime-id',
      },
      childTypeToRootTypeId: {
        'todo-anime-id': '1',
      },
    );

    expect(resolved.typeId, 'todo-anime-id');
    expect(resolved.rootTypeId, '1');
  });

  test('未命中时保持模型父类与类型', () {
    final resolved = resolveRecordTypeByUserKeywords(
      modelRootTypeId: '0',
      content: '今天看了纪录片',
      keywordToTypeId: {
        '牧神记': 'todo-anime-id',
      },
      childTypeToRootTypeId: {
        'todo-anime-id': '1',
      },
    );

    expect(resolved.typeId, '0');
    expect(resolved.rootTypeId, '0');
  });
}
