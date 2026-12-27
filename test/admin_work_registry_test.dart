import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/admin_work_registry_screen.dart';

void main() {
  testWidgets('the original 16 workflows are counted once with real execution modes', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminWorkRegistryScreen()));
    expect(find.textContaining('कुल 16 काम'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('अपने-आप चलता है'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('अपने-आप चलता है'), findsOneWidget);
    expect(find.text('4 काम'), findsOneWidget);
    expect(find.textContaining('25.0%'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Admin के button से चलता है'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Admin के button से चलता है'), findsOneWidget);
    expect(find.text('6 काम'), findsNWidgets(1));
    expect(find.textContaining('37.5%'), findsNWidgets(1));

    await tester.scrollUntilVisible(find.text('Admin की मंजूरी चाहिए'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Admin की मंजूरी चाहिए'), findsOneWidget);
    expect(find.text('6 काम'), findsNWidgets(2));
    expect(find.textContaining('37.5%'), findsNWidgets(2));
  });
}
