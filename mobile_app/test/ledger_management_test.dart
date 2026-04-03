import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/models/transaction.dart';
import 'package:voice_assistant/models/category.dart';

void main() {
  group('Transaction Model Tests', () {
    test('Transaction should be created with correct properties', () {
      final now = DateTime.now();
      final transaction = Transaction(
        id: 'trans-id',
        amount: 100.50,
        categoryId: 'cat-1',
        note: '测试交易',
        createdAt: now,
      );

      expect(transaction.id, 'trans-id');
      expect(transaction.amount, 100.50);
      expect(transaction.categoryId, 'cat-1');
      expect(transaction.note, '测试交易');
      expect(transaction.createdAt, now);
    });

    test('Transaction should convert to and from map correctly', () {
      final now = DateTime.now();
      final transaction = Transaction(
        id: 'trans-id',
        amount: -50.00,
        categoryId: 'cat-2',
        note: '支出测试',
        createdAt: now,
      );

      final map = transaction.toMap();
      expect(map['id'], 'trans-id');
      expect(map['amount'], -50.00);
      expect(map['category_id'], 'cat-2');
      expect(map['note'], '支出测试');
      expect(map['created_at'], now.millisecondsSinceEpoch);

      final restoredTransaction = Transaction.fromMap(map);
      expect(restoredTransaction.id, transaction.id);
      expect(restoredTransaction.amount, transaction.amount);
      expect(restoredTransaction.categoryId, transaction.categoryId);
      expect(restoredTransaction.note, transaction.note);
    });

    test('Transaction should handle positive and negative amounts', () {
      final incomeTransaction = Transaction(
        id: 'income-id',
        amount: 5000.00,
        categoryId: 'cat-income',
      );

      final expenseTransaction = Transaction(
        id: 'expense-id',
        amount: -150.00,
        categoryId: 'cat-expense',
      );

      expect(incomeTransaction.amount >= 0, true);
      expect(expenseTransaction.amount < 0, true);
    });

    test('Transaction should auto-generate id and createdAt if not provided', () {
      final transaction = Transaction(
        amount: 100.00,
        categoryId: 'cat-1',
      );

      expect(transaction.id, isNotNull);
      expect(transaction.id.isNotEmpty, true);
      expect(transaction.createdAt, isNotNull);
    });

    test('Transaction copyWith should work correctly', () {
      final transaction = Transaction(
        id: 'original-id',
        amount: 100.00,
        categoryId: 'cat-1',
        note: '原始备注',
      );

      final updatedTransaction = transaction.copyWith(
        amount: 200.00,
        note: '更新备注',
      );

      expect(updatedTransaction.id, transaction.id);
      expect(updatedTransaction.amount, 200.00);
      expect(updatedTransaction.categoryId, transaction.categoryId);
      expect(updatedTransaction.note, '更新备注');
      expect(updatedTransaction.createdAt, transaction.createdAt);
      expect(updatedTransaction.updatedAt, isNotNull);
    });
  });

  group('Category Model Tests', () {
    test('Category should be created with correct properties', () {
      final category = Category(
        id: 'cat-id',
        name: '餐饮',
        type: TransactionType.expense,
        icon: 'restaurant',
        color: '#FF6B6B',
      );

      expect(category.id, 'cat-id');
      expect(category.name, '餐饮');
      expect(category.type, TransactionType.expense);
      expect(category.icon, 'restaurant');
      expect(category.color, '#FF6B6B');
    });

    test('Category should convert to and from map correctly', () {
      final category = Category(
        id: 'cat-id',
        name: '工资',
        type: TransactionType.income,
        icon: 'work',
        color: '#00B894',
      );

      final map = category.toMap();
      expect(map['id'], 'cat-id');
      expect(map['name'], '工资');
      expect(map['type'], 1); // TransactionType.income.index
      expect(map['icon'], 'work');
      expect(map['color'], '#00B894');

      final restoredCategory = Category.fromMap(map);
      expect(restoredCategory.id, category.id);
      expect(restoredCategory.name, category.name);
      expect(restoredCategory.type, category.type);
      expect(restoredCategory.icon, category.icon);
      expect(restoredCategory.color, category.color);
    });

    test('Category should use default icon and color if not provided', () {
      final category = Category(
        id: 'cat-id',
        name: '其他',
        type: TransactionType.expense,
      );

      expect(category.icon, 'category');
      expect(category.color, '#FF5733');
    });

    test('Category type should distinguish income and expense', () {
      final expenseCategory = Category(
        id: 'expense-cat',
        name: '餐饮',
        type: TransactionType.expense,
      );

      final incomeCategory = Category(
        id: 'income-cat',
        name: '工资',
        type: TransactionType.income,
      );

      expect(expenseCategory.type, TransactionType.expense);
      expect(incomeCategory.type, TransactionType.income);
      expect(expenseCategory.type.index, 0);
      expect(incomeCategory.type.index, 1);
    });

    test('Default categories should be available', () {
      final defaultCategories = Category.defaultCategories;

      expect(defaultCategories.isNotEmpty, true);
      expect(defaultCategories.any((c) => c.name == '餐饮'), true);
      expect(defaultCategories.any((c) => c.name == '工资'), true);
      expect(defaultCategories.any((c) => c.type == TransactionType.expense), true);
      expect(defaultCategories.any((c) => c.type == TransactionType.income), true);
    });
  });

  group('Transaction and Category Integration Tests', () {
    test('Transaction should reference category by id', () {
      final category = Category(
        id: 'food-cat',
        name: '餐饮',
        type: TransactionType.expense,
      );

      final transaction = Transaction(
        id: 'lunch-trans',
        amount: -35.00,
        categoryId: category.id,
        note: '午餐',
      );

      expect(transaction.categoryId, category.id);
    });

    test('Multiple transactions can share the same category', () {
      final categoryId = 'transport-cat';

      final transaction1 = Transaction(
        id: 'trans-1',
        amount: -10.00,
        categoryId: categoryId,
        note: '地铁',
      );

      final transaction2 = Transaction(
        id: 'trans-2',
        amount: -25.00,
        categoryId: categoryId,
        note: '打车',
      );

      expect(transaction1.categoryId, categoryId);
      expect(transaction2.categoryId, categoryId);
      expect(transaction1.categoryId, transaction2.categoryId);
    });

    test('TransactionType enum should have correct values', () {
      expect(TransactionType.values.length, 2);
      expect(TransactionType.values[0], TransactionType.expense);
      expect(TransactionType.values[1], TransactionType.income);
    });
  });
}
