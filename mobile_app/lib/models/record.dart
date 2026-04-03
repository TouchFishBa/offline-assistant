import 'package:uuid/uuid.dart';
import 'record_type.dart';

/// 记录模型（非记账类型）
class Record {
  final String id;
  final String typeId;
  final String rootTypeId;
  final String content;
  final DateTime createdAt;
  final DateTime? scheduledTime;

  Record({
    String? id,
    required this.typeId,
    required this.rootTypeId,
    required this.content,
    DateTime? createdAt,
    this.scheduledTime,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// 获取根类型名称
  String get rootTypeName => RootType.names[rootTypeId] ?? 'UNKNOWN';

  factory Record.fromMap(Map<String, dynamic> map) {
    return Record(
      id: map['id'] as String,
      typeId: map['type_id'] as String,
      rootTypeId: map['root_type_id'] as String,
      content: map['content'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      scheduledTime: map['scheduled_time'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['scheduled_time'] as int)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type_id': typeId,
      'root_type_id': rootTypeId,
      'content': content,
      'created_at': createdAt.millisecondsSinceEpoch,
      'scheduled_time': scheduledTime?.millisecondsSinceEpoch,
    };
  }
}
