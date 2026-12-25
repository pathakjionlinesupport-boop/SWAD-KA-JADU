import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/home_screen.dart';
import 'package:swad_ka_jadu/screens/welcome_screen.dart';
import 'package:swad_ka_jadu/widgets/customer_bottom_navigation.dart';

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

  testWidgets('home screen shows only the search box when no search is entered', (tester) async {
    await pumpHindiHome(tester);
    expect(find.byKey(const ValueKey('permanent_owner_entry_banner')), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('स्वाद का जादू'), findsNothing);
    expect(find.text('हर निवाले में खुशियों का स्वाद'), findsNothing);
    expect(find.text('सभी व्यंजन'), findsNothing);
    expect(find.text('कैटरिंग और टिफिन सेवाएँ'), findsNothing);
    expect(find.text('इंडियन नाश्ता'), findsNothing);
  });

  testWidgets('minimal customer home renders without errors', (tester) async {
    await pumpHindiHome(tester);
    expect(find.byType(ListView), findsOneWidget);
    expect(find.text('सभी व्यंजन'), findsNothing);
    expect(find.text('कैटरिंग और टिफिन सेवाएँ'), findsNothing);
    expect(find.text('इंडियन नाश्ता'), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('customer navigation hides Menu and My Shop while keeping Cart', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale('hi'),
        supportedLocales: [Locale('hi'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: CustomerBottomNavigationBar(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('मेन्यू'), findsNothing);
    expect(find.text('मेरी दुकान'), findsNothing);
    expect(find.text('कार्ट'), findsOneWidget);
    expect(find.text('सर्विसेज'), findsOneWidget);
    expect(find.text('सेटिंग्स'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home screen no longer exposes the owner admin entry banner', (tester) async {
    await pumpHindiHome(tester);
    expect(find.byKey(const ValueKey('permanent_owner_entry_banner')), findsNothing);
    expect(find.text('स्वाद का जादू'), findsNothing);
    expect(tester.takeException(), isNull);
  });

}
