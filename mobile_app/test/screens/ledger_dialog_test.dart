import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/models/category.dart';
import 'package:voice_assistant/models/transaction.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/screens/ledger/ledger_screen.dart';

void main() {
  group('Ledger dialog', () {
    final categories = <Category>[
      Category(
        id: 'cat_food',
        name: '餐饮',
        type: TransactionType.expense,
        icon: 'restaurant',
        color: '#FF6B6B',
      ),
      Category(
        id: 'cat_salary',
        name: '工资',
        type: TransactionType.income,
        icon: 'work',
        color: '#00B894',
      ),
    ];

    Widget buildDialog(Widget child) {
      return ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(
          home: Scaffold(body: Center(child: child)),
        ),
      );
    }

    testWidgets('create mode shows create title and empty fields', (tester) async {
      await tester.pumpWidget(
        buildDialog(
          EditTransactionDialog(
            categories: categories,
            onSuccess: () {},
            onError: (_) {},
          ),
        ),
      );

      expect(find.text('新建交易记录'), findsOneWidget);

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields, hasLength(2));
      expect(textFields[0].controller?.text ?? '', '');
      expect(textFields[1].controller?.text ?? '', '');
    });

    testWidgets('edit mode keeps existing transaction values', (tester) async {
      final transaction = Transaction(
        id: 'tx_1',
        amount: -33,
        categoryId: 'cat_food',
        note: '早餐',
        createdAt: DateTime(2026, 3, 31, 8, 30),
      );

      await tester.pumpWidget(
        buildDialog(
          EditTransactionDialog(
            transaction: transaction,
            categories: categories,
            onSuccess: () {},
            onError: (_) {},
          ),
        ),
      );

      expect(find.text('编辑交易记录'), findsOneWidget);

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields, hasLength(2));
      expect(textFields[0].controller?.text ?? '', '33.00');
      expect(textFields[1].controller?.text ?? '', '早餐');
    });

    testWidgets('rejects zero amount when saving', (tester) async {
      String? errorMessage;

      await tester.pumpWidget(
        buildDialog(
          EditTransactionDialog(
            categories: categories,
            onSuccess: () {},
            onError: (message) => errorMessage = message,
          ),
        ),
      );

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      await tester.enterText(find.byWidget(textFields[0]), '0');
      await tester.tap(find.text('餐饮'));
      await tester.tap(find.text('保存'));
      await tester.pump();

      expect(errorMessage, '请输入有效的金额');
    });
  });
}
