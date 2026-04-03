import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/widgets/themed_segmented_selector.dart';

void main() {
  Widget buildHarness(Widget child) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: MaterialApp(
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('calls onChanged when tapping a different option', (tester) async {
    String selected = 'expense';

    await tester.pumpWidget(
      buildHarness(
        ThemedSegmentedSelector<String>(
          value: selected,
          options: const [
            ThemedSegmentedOption<String>(
              value: 'expense',
              label: '支出',
              icon: Icons.arrow_upward_rounded,
            ),
            ThemedSegmentedOption<String>(
              value: 'income',
              label: '收入',
              icon: Icons.arrow_downward_rounded,
            ),
          ],
          onChanged: (value) => selected = value,
        ),
      ),
    );

    expect(find.text('支出'), findsOneWidget);
    expect(find.text('收入'), findsOneWidget);

    await tester.tap(find.text('收入'));
    await tester.pumpAndSettle();

    expect(selected, 'income');
  });
}
