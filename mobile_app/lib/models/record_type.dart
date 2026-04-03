import 'package:uuid/uuid.dart';

/// 根类型固定ID
class RootType {
  static const String media = '0';
  static const String todo = '1';
  static const String note = '2';
  static const String account = '3';

  static const Map<String, String> names = {
    media: 'MEDIA',
    todo: 'TODO',
    note: 'NOTE',
    account: 'ACCOUNT',
  };
}

/// 记录类型模型（支持层级）
class RecordType {
  final String id;
  final String name;
  final String? parentId;
  final DateTime createdAt;

  RecordType({
    String? id,
    required this.name,
    this.parentId,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// 是否是根类型
  bool get isRoot => parentId == null;

  /// 获取根类型ID
  String get rootTypeId {
    if (isRoot) return id;
    // 递归查找根类型
    return parentId!;
  }

  factory RecordType.fromMap(Map<String, dynamic> map) {
    return RecordType(
      id: map['id'] as String,
      name: map['name'] as String,
      parentId: map['parent_id'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'parent_id': parentId,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  /// 预置根类型
  static List<RecordType> get defaultTypes => [
        RecordType(
          id: RootType.media,
          name: 'MEDIA',
        ),
        RecordType(
          id: RootType.todo,
          name: 'TODO',
        ),
        RecordType(
          id: RootType.note,
          name: 'NOTE',
        ),
        RecordType(
          id: RootType.account,
          name: 'ACCOUNT',
        ),
      ];
}
