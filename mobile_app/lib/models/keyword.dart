import 'package:uuid/uuid.dart';

/// 关键词映射模型
class Keyword {
  final String id;
  final String typeId;
  final String keyword;
  final DateTime createdAt;

  Keyword({
    String? id,
    required this.typeId,
    required this.keyword,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  factory Keyword.fromMap(Map<String, dynamic> map) {
    return Keyword(
      id: map['id'] as String,
      typeId: map['type_id'] as String,
      keyword: map['keyword'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type_id': typeId,
      'keyword': keyword,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }
}
