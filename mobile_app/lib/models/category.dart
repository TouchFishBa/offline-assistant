import 'transaction.dart';

/// 分类模型
class Category {
  final String id;
  final String name;
  final TransactionType type;
  final String icon;
  final String color;

  Category({
    required this.id,
    required this.name,
    required this.type,
    this.icon = 'category',
    this.color = '#FF5733',
  });

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      type: TransactionType.values[map['type'] as int],
      icon: map['icon'] as String? ?? 'category',
      color: map['color'] as String? ?? '#FF5733',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.index,
      'icon': icon,
      'color': color,
    };
  }

  /// 预置分类
  static List<Category> get defaultCategories => [
        // 支出分类
        Category(
          id: 'cat_1',
          name: '餐饮',
          type: TransactionType.expense,
          icon: 'restaurant',
          color: '#FF6B6B',
        ),
        Category(
          id: 'cat_2',
          name: '交通',
          type: TransactionType.expense,
          icon: 'directions_car',
          color: '#4ECDC4',
        ),
        Category(
          id: 'cat_3',
          name: '购物',
          type: TransactionType.expense,
          icon: 'shopping_cart',
          color: '#45B7D1',
        ),
        Category(
          id: 'cat_4',
          name: '娱乐',
          type: TransactionType.expense,
          icon: 'movie',
          color: '#96CEB4',
        ),
        Category(
          id: 'cat_5',
          name: '居住',
          type: TransactionType.expense,
          icon: 'home',
          color: '#FFEAA7',
        ),
        // 收入分类
        Category(
          id: 'cat_6',
          name: '工资',
          type: TransactionType.income,
          icon: 'work',
          color: '#00B894',
        ),
        Category(
          id: 'cat_7',
          name: '奖金',
          type: TransactionType.income,
          icon: 'card_giftcard',
          color: '#00CEC9',
        ),
      ];
}
