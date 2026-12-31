import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:swad_ka_jadu/screens/admin_manual_settings_screen.dart';

void main() {
  testWidgets('Manual Setting shows ten searchable control boxes', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('hi'),
      supportedLocales: [Locale('hi'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: AdminManualSettingsScreen(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('सेवा नियंत्रण'), findsOneWidget);
    expect(find.text('खाना'), findsOneWidget);
    expect(find.text('Provider और मंजूरी'), findsOneWidget);
    expect(find.text('ग्राहक और सदस्यता'), findsOneWidget);
    expect(find.text('सरकारी स्कीम, नौकरी और 500 विषय'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('पोस्टर'),
      300,
      scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
    );
    expect(find.text('पोस्टर'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'poster');
    await tester.pumpAndSettle();
    expect(find.text('पोस्टर'), findsOneWidget);
    expect(find.text('खाना'), findsNothing);
  });
}
