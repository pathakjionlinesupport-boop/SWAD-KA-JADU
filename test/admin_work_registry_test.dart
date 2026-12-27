import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/admin_work_registry_screen.dart';

void main() {
  testWidgets('work registry reports verified execution modes', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminWorkRegistryScreen()));
    expect(find.textContaining('कुल 19 काम'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('अपने-आप चलता है'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('अपने-आप चलता है'), findsOneWidget);
    expect(find.text('4 काम'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Admin के button से चलता है'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Admin के button से चलता है'), findsOneWidget);
    expect(find.text('9 काम'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('नई गाड़ी / कमरा / Catering booking की matching'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('नई गाड़ी / कमरा / Catering booking की matching'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Admin की मंजूरी चाहिए'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Admin की मंजूरी चाहिए'), findsOneWidget);
    expect(find.text('6 काम'), findsOneWidget);
  });
}
