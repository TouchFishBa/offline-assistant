import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/screens/notes/notes_screen.dart';

void main() {
  test('buildSubTypeSections 按父类型分组并聚合关键词', () {
    final sections = buildSubTypeSections(
      typeRows: [
        {'id': '0', 'name': 'MEDIA', 'parent_id': null, 'created_at': 1},
        {'id': '1', 'name': 'TODO', 'parent_id': null, 'created_at': 1},
        {'id': '2', 'name': 'NOTE', 'parent_id': null, 'created_at': 1},
        {'id': 'm1', 'name': '影视', 'parent_id': '0', 'created_at': 2},
        {'id': 'm2', 'name': '播客', 'parent_id': '0', 'created_at': 3},
        {'id': 't1', 'name': '工作', 'parent_id': '1', 'created_at': 4},
      ],
      keywordRows: [
        {'id': 'k1', 'type_id': 'm1', 'keyword': '电影', 'created_at': 1},
        {'id': 'k2', 'type_id': 'm1', 'keyword': '电视剧', 'created_at': 2},
        {'id': 'k3', 'type_id': 't1', 'keyword': '会议', 'created_at': 3},
      ],
      parentRootTypeIds: const ['0', '1', '2'],
    );

    expect(sections.length, 2);
    expect(sections.first.rootTypeId, '0');
    expect(sections.first.items.length, 2);
    expect(sections.first.items.first.typeName, '影视');
    expect(sections.first.items.first.keywords, ['电影', '电视剧']);
    expect(sections[1].rootTypeId, '1');
    expect(sections[1].items.first.keywords, ['会议']);
  });

  test('buildSubTypeDisplayRecords 生成与父卡统一结构的子类展示数据', () {
    final sections = buildSubTypeSections(
      typeRows: [
        {'id': '0', 'name': 'MEDIA', 'parent_id': null, 'created_at': 1},
        {'id': 'm1', 'name': '影视', 'parent_id': '0', 'created_at': 2},
      ],
      keywordRows: [
        {'id': 'k1', 'type_id': 'm1', 'keyword': '电影', 'created_at': 1},
        {'id': 'k2', 'type_id': 'm1', 'keyword': '科幻', 'created_at': 2},
      ],
      parentRootTypeIds: const ['0'],
    );

    final displayRecords = buildSubTypeDisplayRecords(
      rootTypeId: '0',
      sections: sections,
      now: DateTime(2026, 1, 2, 3, 4),
    );

    expect(displayRecords.length, 1);
    expect(displayRecords.first.typeId, 'm1');
    expect(displayRecords.first.rootTypeId, '0');
    expect(displayRecords.first.createdAt, DateTime(2026, 1, 2, 3, 4));
    expect(displayRecords.first.content, '子类：影视\n关键词：电影、科幻');
  });
}
