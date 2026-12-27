import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/admin_work_registry_screen.dart';

void main() {
  testWidgets('verified work registry shows counted automation split', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminWorkRegistryScreen()));
    expect(find.text('कुल काम'), findsOneWidget);
    expect(find.text('Automatic'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Automatic अनुपात: 62.5%'), findsOneWidget);
    expect(find.text('Admin करेगा'), findsOneWidget);
    expect(find.text('गाड़ी / कमरा / Catering provider matching'), findsOneWidget);
    expect(find.text('16'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Automatic होगा'), 400, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Automatic होगा'), findsOneWidget);
  });
}
