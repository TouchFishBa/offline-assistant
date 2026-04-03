import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:voice_assistant/models/record.dart';
import 'package:voice_assistant/models/record_type.dart';
import 'package:voice_assistant/providers/theme_provider.dart';
import 'package:voice_assistant/screens/notes/notes_screen.dart';

void main() {
  group('Notes dialog', () {
    Widget buildDialog(Widget child) {
      return ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(
          home: Scaffold(
            body: Center(child: child),
          ),
        ),
      );
    }

    testWidgets('create mode shows create title and empty content by default', (tester) async {
      await tester.pumpWidget(
        buildDialog(
          EditRecordDialog(
            onSuccess: () {},
            onError: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MEDIA'), findsWidgets);
      expect(find.text('TODO'), findsWidgets);
      expect(find.text('NOTE'), findsWidgets);
      expect(find.text('创建记录'), findsOneWidget);

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields.length, 1);
      expect(textFields.first.controller?.text ?? '', '');
    });

    testWidgets('selecting TODO in create mode shows scheduled time field', (tester) async {
      await tester.pumpWidget(
        buildDialog(
          EditRecordDialog(
            onSuccess: () {},
            onError: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('TODO').first);
      await tester.pumpAndSettle();

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields.length, 2);
      expect(find.text('计划时间'), findsOneWidget);
    });

    testWidgets('edit mode keeps existing content and scheduled time for TODO', (tester) async {
      final record = Record(
        id: 'record_1',
        typeId: RootType.todo,
        rootTypeId: RootType.todo,
        content: '测试待办',
        createdAt: DateTime(2026, 3, 31, 12, 0),
        scheduledTime: DateTime(2026, 4, 1, 9, 30),
      );

      await tester.pumpWidget(
        buildDialog(
          EditRecordDialog(
            record: record,
            onSuccess: () {},
            onError: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields.length, 2);
      expect(textFields.first.controller?.text ?? '', '4月1日 9:30');
      expect(textFields.last.controller?.text ?? '', '测试待办');
    });
  });
}
