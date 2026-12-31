import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/admin_manual_settings_screen.dart';

void main() {
  testWidgets('Manual Setting shows ten searchable control boxes', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminManualSettingsScreen()));

    expect(find.text('सेवा नियंत्रण'), findsOneWidget);
    expect(find.text('खाना'), findsOneWidget);
    expect(find.text('Provider और मंजूरी'), findsOneWidget);
    expect(find.text('ग्राहक और सदस्यता'), findsOneWidget);
    expect(find.text('सरकारी स्कीम, नौकरी और 500 विषय'), findsOneWidget);
    expect(find.text('पोस्टर'), findsOneWidget);
    expect(find.text('संपर्क और पेमेंट'), findsOneWidget);
    expect(find.text('कूड़ादान'), findsOneWidget);
    expect(find.text('सुरक्षा'), findsOneWidget);
    expect(find.text('डायरी, मैन्युअल, AI, Update / Rollback'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'poster');
    await tester.pumpAndSettle();
    expect(find.text('पोस्टर'), findsOneWidget);
    expect(find.text('खाना'), findsNothing);
  });
}
