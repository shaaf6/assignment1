// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/main.dart';

void main() {
  testWidgets('Todo app renders pink shell', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Pink Chaos Todo Realm'), findsOneWidget);
    expect(find.text('Add Odd Task'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Add button opens create dialog', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.byIcon(Icons.auto_awesome_motion));
    await tester.pumpAndSettle();

    expect(find.text('Create Wild Todo'), findsOneWidget);
    expect(find.text('Drop It'), findsOneWidget);
  });
}
