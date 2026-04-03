import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/models/record_type.dart';
import 'package:voice_assistant/models/keyword.dart';

void main() {
  group('RecordType Model Tests', () {
    test('RecordType should be created with correct properties', () {
      final type = RecordType(
        id: 'test-id',
        name: '测试类型',
        parentId: RootType.media,
      );

      expect(type.id, 'test-id');
      expect(type.name, '测试类型');
      expect(type.parentId, RootType.media);
      expect(type.isRoot, false);
    });

    test('Root type should have isRoot as true', () {
      final rootType = RecordType(
        id: RootType.media,
        name: 'MEDIA',
      );

      expect(rootType.isRoot, true);
      expect(rootType.parentId, null);
    });

    test('RecordType should convert to and from map correctly', () {
      final now = DateTime.now();
      final type = RecordType(
        id: 'test-id',
        name: '测试类型',
        parentId: RootType.todo,
        createdAt: now,
      );

      final map = type.toMap();
      expect(map['id'], 'test-id');
      expect(map['name'], '测试类型');
      expect(map['parent_id'], RootType.todo);
      expect(map['created_at'], now.millisecondsSinceEpoch);

      final restoredType = RecordType.fromMap(map);
      expect(restoredType.id, type.id);
      expect(restoredType.name, type.name);
      expect(restoredType.parentId, type.parentId);
    });

    test('Default types should contain MEDIA, TODO, NOTE', () {
      final defaultTypes = RecordType.defaultTypes;

      expect(defaultTypes.length, 3);
      expect(defaultTypes.any((t) => t.id == RootType.media), true);
      expect(defaultTypes.any((t) => t.id == RootType.todo), true);
      expect(defaultTypes.any((t) => t.id == RootType.note), true);
    });
  });

  group('Keyword Model Tests', () {
    test('Keyword should be created with correct properties', () {
      final keyword = Keyword(
        id: 'kw-id',
        typeId: 'type-id',
        keyword: '测试关键词',
      );

      expect(keyword.id, 'kw-id');
      expect(keyword.typeId, 'type-id');
      expect(keyword.keyword, '测试关键词');
    });

    test('Keyword should convert to and from map correctly', () {
      final now = DateTime.now();
      final keyword = Keyword(
        id: 'kw-id',
        typeId: 'type-id',
        keyword: '测试关键词',
        createdAt: now,
      );

      final map = keyword.toMap();
      expect(map['id'], 'kw-id');
      expect(map['type_id'], 'type-id');
      expect(map['keyword'], '测试关键词');
      expect(map['created_at'], now.millisecondsSinceEpoch);

      final restoredKeyword = Keyword.fromMap(map);
      expect(restoredKeyword.id, keyword.id);
      expect(restoredKeyword.typeId, keyword.typeId);
      expect(restoredKeyword.keyword, keyword.keyword);
    });

    test('Keyword should auto-generate id if not provided', () {
      final keyword = Keyword(
        typeId: 'type-id',
        keyword: '测试关键词',
      );

      expect(keyword.id, isNotNull);
      expect(keyword.id.isNotEmpty, true);
    });
  });

  group('RootType Constants Tests', () {
    test('RootType should have correct IDs', () {
      expect(RootType.media, '0');
      expect(RootType.todo, '1');
      expect(RootType.note, '2');
    });

    test('RootType names should map correctly', () {
      expect(RootType.names[RootType.media], 'MEDIA');
      expect(RootType.names[RootType.todo], 'TODO');
      expect(RootType.names[RootType.note], 'NOTE');
    });
  });
}
