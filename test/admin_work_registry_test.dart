import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/admin_work_registry_screen.dart';

void main() {
  testWidgets('work registry reports verified execution modes', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminWorkRegistryScreen()));
    expect(find.textContaining('कुल 16 काम'), findsOneWidget);
    expect(find.text('अपने-आप चलता है'), findsOneWidget);
    expect(find.text('Admin के button से चलता है'), findsOneWidget);
    expect(find.text('Admin की मंजूरी चाहिए'), findsOneWidget);
    expect(find.text('2 काम'), findsOneWidget);
    expect(find.text('8 काम'), findsOneWidget);
    expect(find.text('6 काम'), findsOneWidget);
    expect(find.textContaining('10 मिनट का कोई सत्यापित timer नहीं है'), findsOneWidget);
    expect(find.text('गाड़ी / कमरा / Catering provider matching'), findsOneWidget);
  });
}
