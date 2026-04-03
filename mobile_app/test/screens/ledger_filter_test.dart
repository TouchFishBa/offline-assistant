import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/models/transaction.dart';
import 'package:voice_assistant/screens/ledger/ledger_screen.dart';

void main() {
  group('Ledger filter helpers', () {
    final transactions = <Transaction>[
      Transaction(
        id: 'tx_expense_food',
        amount: -22,
        categoryId: 'cat_food',
        createdAt: DateTime(2026, 3, 10, 12, 0),
      ),
      Transaction(
        id: 'tx_income_salary',
        amount: 2000,
        categoryId: 'cat_salary',
        createdAt: DateTime(2026, 3, 11, 9, 0),
      ),
      Transaction(
        id: 'tx_expense_traffic',
        amount: -18,
        categoryId: 'cat_traffic',
        createdAt: DateTime(2026, 3, 20, 18, 30),
      ),
      Transaction(
        id: 'tx_zero_dirty',
        amount: 0,
        categoryId: 'cat_unknown',
        createdAt: DateTime(2026, 3, 21, 8, 0),
      ),
    ];

    test('applyLedgerFilters filters by expense type, categories and range', () {
      final result = applyLedgerFilters(
        transactions,
        LedgerFilterState(
          type: LedgerEntryFilterType.expense,
          categoryIds: {'cat_food', 'cat_traffic'},
          startDate: DateTime(2026, 3, 1),
          endDate: DateTime(2026, 3, 15),
        ),
      );

      expect(result.map((t) => t.id), ['tx_expense_food']);
    });

    test('applyLedgerFilters only keeps income when income filter is active', () {
      final result = applyLedgerFilters(
        transactions,
        const LedgerFilterState(type: LedgerEntryFilterType.income),
      );

      expect(result.map((t) => t.id), ['tx_income_salary', 'tx_zero_dirty']);
      expect(result.every((t) => t.amount >= 0), isTrue);
    });

    test('applyLedgerFilters only keeps expense when expense filter is active', () {
      final result = applyLedgerFilters(
        transactions,
        const LedgerFilterState(type: LedgerEntryFilterType.expense),
      );

      expect(result.map((t) => t.id), ['tx_expense_food', 'tx_expense_traffic']);
      expect(result.every((t) => t.amount < 0), isTrue);
    });

    test('buildLedgerHeaderText shows month in default mode', () {
      final text = buildLedgerHeaderText(
        DateTime(2026, 3, 1),
        const LedgerFilterState(),
      );

      expect(text, '2026年3月');
    });

    test('buildLedgerHeaderText shows custom range when active', () {
      final text = buildLedgerHeaderText(
        DateTime(2026, 3, 1),
        LedgerFilterState(
          startDate: DateTime(2026, 3, 5),
          endDate: DateTime(2026, 3, 18),
        ),
      );

      expect(text, '2026.03.05 - 2026.03.18');
    });

    test('calculateLedgerSummary splits income expense balance and today expense', () {
      final summary = calculateLedgerSummary(
        transactions,
        now: DateTime(2026, 3, 21, 22, 0),
      );

      expect(summary.income, 2000);
      expect(summary.expense, 40);
      expect(summary.balance, 1960);
      expect(summary.todayExpense, 0);
    });

    test('resolveLedgerSummaryLabels switches to range labels when custom range is active', () {
      final labels = resolveLedgerSummaryLabels(
        LedgerFilterState(
          startDate: DateTime(2026, 3, 5),
          endDate: DateTime(2026, 3, 18),
        ),
      );

      expect(labels.primaryIncome, '区间收入');
      expect(labels.primaryExpense, '区间支出');
      expect(labels.balance, '区间结余');
      expect(labels.todayExpense, '今日支出');
    });
  });
}
