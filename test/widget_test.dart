import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/home_screen.dart';
import 'package:swad_ka_jadu/screens/welcome_screen.dart';

Future<void> pumpHindiHome(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(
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
      const MaterialApp(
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
    expect(find.text('SWAD KA JADU'), findsOneWidget);
    expect(find.byKey(const ValueKey('permanent_owner_entry_banner')), findsOneWidget);
    expect(find.text('अपना पसंदीदा स्वाद चुनें'), findsOneWidget);
  });

  testWidgets('customer home uses fixed pages instead of vertical scrolling', (tester) async {
    await pumpHindiHome(tester);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(find.byType(ListView), findsNothing);
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.tap(find.text('अगला'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('भंडारा, लंगर एवं कैटरिंग'), findsOneWidget);
  });

  testWidgets('tapping a category opens its separate card menu screen', (tester) async {
    await pumpHindiHome(tester);
    await tester.tap(find.text('इंडियन नाश्ता'));
    await tester.pumpAndSettle();
    expect(find.text('इंडियन नाश्ता'), findsNWidgets(2));
    expect(find.byType(ListView), findsNothing);
    expect(find.text('1 / 1'), findsOneWidget);
  });

  testWidgets('owner banner opens verification only after seven taps', (tester) async {
    await pumpHindiHome(tester);
    final banner = find.byKey(const ValueKey('permanent_owner_entry_banner'));
    expect(banner, findsOneWidget);
    for (var tap = 0; tap < 6; tap++) {
      await tester.tap(banner);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('एडमिन Google सुरक्षा'), findsNothing);
    await tester.tap(banner);
    await tester.pumpAndSettle();
    expect(find.text('एडमिन Google सुरक्षा'), findsOneWidget);
    expect(find.text('Google से सुरक्षित प्रवेश करें'), findsOneWidget);
  });

  testWidgets('owner banner tap count resets after the three-second window', (tester) async {
    await pumpHindiHome(tester);
    final banner = find.byKey(const ValueKey('permanent_owner_entry_banner'));
    for (var tap = 0; tap < 6; tap++) {
      await tester.tap(banner);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 3100)),
    );
    await tester.tap(banner);
    await tester.pumpAndSettle();
    expect(find.text('एडमिन Google सुरक्षा'), findsNothing);
  });
}
