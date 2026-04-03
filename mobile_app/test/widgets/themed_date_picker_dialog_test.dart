import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/widgets/themed_date_picker_dialog.dart';

void main() {
  Widget buildHarness(Widget child) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: MaterialApp(
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('renders custom date picker shell and confirms selection', (
    tester,
  ) async {
    DateTime? confirmed;

    await tester.pumpWidget(
      buildHarness(
        ThemedDatePickerDialog(
          title: '选择日期',
          initialDate: DateTime(2026, 4, 1),
          firstDate: DateTime(2021, 1, 1),
          lastDate: DateTime(2031, 12, 31),
          onConfirm: (value) => confirmed = value,
        ),
      ),
    );

    expect(find.text('选择日期'), findsOneWidget);
    expect(find.text('2026年4月'), findsWidgets);
    expect(find.text('取消'), findsOneWidget);
    expect(find.text('确定'), findsOneWidget);

    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('确定'));
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    expect(confirmed, DateTime(2026, 4, 15));
  });
}
