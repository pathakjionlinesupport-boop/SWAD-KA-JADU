import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/admin_work_registry_screen.dart';

void main() {
  testWidgets('the original 16 workflows are counted once with real execution modes', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminWorkRegistryScreen()));
    expect(find.textContaining('कुल 16 काम'), findsOneWidget);
    expect(find.textContaining('अपने-आप: 4 (25.0%)'), findsOneWidget);
    expect(find.textContaining('Admin button: 6 (37.5%)'), findsOneWidget);
    expect(find.textContaining('Admin मंजूरी: 6 (37.5%)'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('अपने-आप चलता है'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('अपने-आप चलता है'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Admin के button से चलता है'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Admin के button से चलता है'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Admin की मंजूरी चाहिए'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Admin की मंजूरी चाहिए'), findsOneWidget);
  });
}
