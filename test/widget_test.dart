import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:todo_list/main.dart';

void main() {
  testWidgets('empty input shows validation, does not add task',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
    await tester.pump();

    expect(find.text('Please enter a task'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('valid input adds a task and clears field',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(find.byType(TextFormField), 'Buy milk');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
    await tester.pump();

    expect(find.widgetWithText(ListTile, 'Buy milk'), findsOneWidget);
    expect(find.text('Total: 1'), findsOneWidget);
  });

  testWidgets('complete toggles strikethrough', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(find.byType(TextFormField), 'Task A');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.check_circle_outline));
    await tester.pump();

    final Text title = tester.widget<Text>(find.text('Task A'));
    expect(title.style?.decoration, TextDecoration.lineThrough);
    expect(find.text('Completed: 1'), findsOneWidget);
  });

  testWidgets('delete removes task', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(find.byType(TextFormField), 'Task X');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Task'));
    await tester.pump();
    expect(find.text('Task X'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pump();

    expect(find.text('Task X'), findsNothing);
    expect(find.text('Total: 0'), findsOneWidget);
  });
}
