import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swad_ka_jadu/screens/welcome_screen.dart';
import 'package:swad_ka_jadu/services/app_settings.dart';

void main() {
  testWidgets('Hindi welcome screen uses Hindi copy throughout', (tester) async {
    AppSettings.instance.language.value = 'hi';
    await tester.pumpWidget(MaterialApp(home: WelcomeScreen()));

    expect(find.text('सेवा संगम'), findsOneWidget);
    expect(find.text('हर सेवा, एक ही जगह'), findsOneWidget);
    expect(find.text('आपका स्वागत है'), findsOneWidget);
    expect(find.text('अपनी भाषा चुनें'), findsOneWidget);
    expect(find.text('आगे बढ़ें'), findsOneWidget);
    expect(find.text('Every Service, One Destination'), findsNothing);
    expect(find.text('WELCOME'), findsNothing);
  });

  testWidgets('English welcome screen uses English copy throughout', (tester) async {
    AppSettings.instance.language.value = 'en';
    await tester.pumpWidget(MaterialApp(home: WelcomeScreen()));

    expect(find.text('SEVA SANGAM'), findsOneWidget);
    expect(find.text('Every Service, One Destination'), findsOneWidget);
    expect(find.text('WELCOME'), findsOneWidget);
    expect(find.text('Choose your language to continue.'), findsOneWidget);
    expect(find.text('GET STARTED'), findsOneWidget);
    expect(find.text('हर सेवा, एक ही जगह'), findsNothing);
    expect(find.text('आपका स्वागत है'), findsNothing);
  });
}
