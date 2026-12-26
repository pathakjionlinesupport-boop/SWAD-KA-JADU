import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_identity.dart';
import 'customer_flow.dart' show CustomerLoginScreen;

class WelcomeScreen extends StatefulWidget {
  WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String _language = 'hi';

  @override
  void initState() {
    super.initState();
    _language = AppSettings.instance.language.value;
  }

  Future<void> _continue() async {
    await AppSettings.instance.saveSelection(
      languageCode: _language,
      countryCode: AppSettings.instance.country.value,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => CustomerLoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hindi = _language == 'hi';
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: AppTheme.adaptiveSurfaceColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 36),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 27, 20, 25),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppTheme.forest, AppTheme.emerald, AppTheme.crimson],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppTheme.gold.withOpacity(.9), width: 1.3),
                      boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.2), blurRadius: 22, offset: Offset(0, 9))],
                    ),
                    child: Stack(
                      children: [
                        Positioned(right: -22, top: -25,
                          child: Icon(Icons.auto_awesome_rounded, size: 125, color: Colors.white.withOpacity(.07))),
                        Column(children: [
                          Container(width: 82, height: 82,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [Colors.white, AppTheme.gold]),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(.9), width: 2),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 13, offset: Offset(0, 5))],
                            ),
                            child: BrandEmblem(size: 70)),
                          SizedBox(height: 15),
                          Text('SEVA SANGAM', textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 1.25)),
                          SizedBox(height: 8),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                            decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(30)),
                            child: Text(hindi ? 'काम • बुकिंग • रिश्ते' : 'WORK • BOOKINGS • RELATIONSHIPS',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.forest, fontSize: 14, fontWeight: FontWeight.w900))),
                          SizedBox(height: 12),
                          Text(hindi ? 'सेवाएँ • अवसर • परिचय' : 'SERVICES • OPPORTUNITIES • INTRODUCTIONS',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .7)),
                          SizedBox(height: 5),
                          Text(hindi ? 'काम देने और पाने से लेकर भरोसेमंद बुकिंग और रिश्तों तक।' : 'Connecting work, bookings and meaningful relationships.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white.withOpacity(.9), fontSize: 12, height: 1.4)),
                        ]),
                      ],
                    ),
                  ),
                  SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: dark ? Colors.black : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppTheme.gold.withOpacity(.55)),
                      boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.07), blurRadius: 16, offset: Offset(0, 6))],
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(hindi ? 'आपका स्वागत है' : 'WELCOME',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 22, fontWeight: FontWeight.w900)),
                      SizedBox(height: 6),
                      Text(hindi ? 'अपनी भाषा चुनें' : 'Choose your language to continue.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12.5)),
                      SizedBox(height: 17),
                      Text(hindi ? 'भाषा चुनें' : 'SELECT LANGUAGE',
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: .6)),
                      SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _language,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Theme.of(context).inputDecorationTheme.fillColor,
                          prefixIcon: Icon(Icons.translate_rounded),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                          DropdownMenuItem(value: 'en', child: Text('English')),
                        ],
                        onChanged: (value) => setState(() => _language = value ?? 'hi'),
                      ),
                      SizedBox(height: 17),
                      SizedBox(
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _continue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.forest,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          ),
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(hindi ? 'आगे बढ़ें' : 'GET STARTED',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: .4)),
                            SizedBox(width: 9),
                            Icon(Icons.arrow_forward_rounded, size: 20),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                  SizedBox(height: 18),
                  Text(hindi ? 'काम • बुकिंग • विवाह परिचय' : 'WORK • BOOKINGS • MARRIAGE INTRODUCTIONS',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: .35)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
