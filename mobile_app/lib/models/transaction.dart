import 'package:uuid/uuid.dart';

/// 交易类型：收入/支出
enum TransactionType { expense, income }

/// 记账记录模型
class Transaction {
  final String id;
  final double amount;
  final String categoryId;
  final String? note;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Transaction({
    String? id,
    required this.amount,
    required this.categoryId,
    this.note,
    DateTime? createdAt,
    this.updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// 从数据库 Map 转换
  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as String,
      amount: map['amount'] as double,
      categoryId: map['category_id'] as String,
      note: map['note'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: map['updated_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int)
          : null,
    );
  }

  /// 转换为数据库 Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'category_id': categoryId,
      'note': note,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt?.millisecondsSinceEpoch,
    };
  }

  Transaction copyWith({
    double? amount,
    String? categoryId,
    String? note,
    DateTime? updatedAt,
  }) {
    return Transaction(
      id: id,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}
