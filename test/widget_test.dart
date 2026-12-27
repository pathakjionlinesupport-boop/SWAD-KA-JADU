import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/welcome_screen.dart';
import 'package:swad_ka_jadu/widgets/customer_bottom_navigation.dart';

void main() {
  testWidgets('welcome screen displays Seva Sangam without a tagline', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hi'),
        supportedLocales: const [Locale('hi'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: WelcomeScreen(),
      ),
    );
    expect(find.text('सेवा संगम'), findsOneWidget);
    expect(find.text('SEVA SANGAM'), findsNothing);
    expect(find.text('SWAD KA JADU'), findsNothing);
    expect(find.text('काम • बुकिंग • रिश्ते'), findsNothing);
    expect(find.text('अपनी भाषा चुनें'), findsOneWidget);
    expect(find.text('आगे बढ़ें'), findsOneWidget);
    expect(find.text('देश चुनें'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('अंग्रेज़ी').last);
    await tester.pumpAndSettle();
    expect(find.text('SEVA SANGAM'), findsOneWidget);
    expect(find.text('सेवा संगम'), findsNothing);
  });

  testWidgets('retired customer bottom navigation is not displayed', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hi'),
        supportedLocales: const [Locale('hi'), Locale('en')],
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
    expect(find.text('कार्ट'), findsNothing);
    expect(find.text('होम'), findsNothing);
    expect(find.text('सेटिंग्स'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
