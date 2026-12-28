import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/admin_work_registry_screen.dart';

void main() {
  testWidgets('Admin and Automatic dropdowns show every task status and totals',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminWorkRegistryScreen()));

    expect(find.textContaining('कुल 21 काम'), findsOneWidget);
    expect(find.textContaining('चालू 16 (76.2%) • बाकी 5 (23.8%)'), findsOneWidget);
    expect(
      find.textContaining(
          'Admin करेगा: 15 (चालू 12 / बाकी 3) • Automatic होगा: 6 (चालू 4 / बाकी 2)'),
      findsOneWidget,
    );
    expect(find.textContaining('Automatic 4/16 (25%)'), findsOneWidget);
    expect(find.textContaining('Admin 12/16 (75%)'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Admin करेगा'), 300,\n        scrollable: find.byType(Scrollable).first);\n    await tester.pumpAndSettle();\n    await tester.tap(find.text('Admin करेगा'));
    await tester.pumpAndSettle();
    expect(find.text('पूरे App के screens/features बदलना, हटाना या ON/OFF करना'),
        findsOneWidget);
    expect(find.text('चालू'), findsWidgets);
    expect(find.text('बाकी'), findsWidgets);

    await tester.scrollUntilVisible(find.text('Automatic होगा'), 300,\n        scrollable: find.byType(Scrollable).first);\n    await tester.pumpAndSettle();\n    await tester.tap(find.text('Automatic होगा'));
    await tester.pumpAndSettle();
    expect(find.text('Admin ऐप offline होने पर matching चलाना'), findsOneWidget);
    expect(find.text('सभी सात services में 95% end-to-end automation'),
        findsOneWidget);
  });
}
