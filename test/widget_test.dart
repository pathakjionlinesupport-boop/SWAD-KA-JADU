import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/home_screen.dart';
import 'package:swad_ka_jadu/screens/welcome_screen.dart';

Future<void> pumpHindiHome(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale('hi'),
      supportedLocales: [Locale('hi'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeScreen(),
    ),
  );
}

void main() {
  testWidgets('welcome screen is the first customer screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale('hi'),
        supportedLocales: [Locale('hi'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: WelcomeScreen(),
      ),
    );
    expect(find.text('SWAD KA JADU'), findsOneWidget);
    expect(find.text('अपनी भाषा चुनें'), findsOneWidget);
    expect(find.text('आगे बढ़ें'), findsOneWidget);
    expect(find.text('देश चुनें'), findsNothing);
  });

  testWidgets('home screen shows the Swad Ka Jadu brand and welcome', (tester) async {
    await pumpHindiHome(tester);
    expect(find.text('स्वाद का जादू'), findsOneWidget);
    expect(find.byKey(const ValueKey('permanent_owner_entry_banner')), findsNothing);
    expect(find.text('स्वाद का जादू'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('सभी व्यंजन'), findsOneWidget);
    expect(find.text('कैटरिंग और टिफिन सेवाएँ'), findsNothing);
    expect(find.text('इंडियन नाश्ता'), findsNothing);
  });

  testWidgets('customer home shows only dishes and supports vertical scrolling', (tester) async {
    await pumpHindiHome(tester);
    expect(find.byType(ListView), findsOneWidget);
    expect(find.text('सभी व्यंजन'), findsOneWidget);
    expect(find.text('कैटरिंग और टिफिन सेवाएँ'), findsNothing);
    expect(find.text('इंडियन नाश्ता'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('restaurant menu entry remains available on customer home', (tester) async {
    await pumpHindiHome(tester);
    expect(find.text('मेन्यू'), findsOneWidget);
    expect(find.text('सभी व्यंजन'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home screen no longer exposes the owner admin entry banner', (tester) async {
    await pumpHindiHome(tester);
    expect(find.byKey(const ValueKey('permanent_owner_entry_banner')), findsNothing);
    expect(find.text('स्वाद का जादू'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}
