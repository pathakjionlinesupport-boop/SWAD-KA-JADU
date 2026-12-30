import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_identity.dart';
import 'customer_flow.dart' show CustomerLoginScreen;

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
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
    final hi = _language == 'hi';
    return Scaffold(
      backgroundColor: const Color(0xFF082F24),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 36),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFF0C4935), Color(0xFF073326), Color(0xFF0B241C)],
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AppTheme.gold, width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 28, offset: Offset(0, 12))],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 104, height: 104,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Colors.white, Color(0xFFFFD978)]),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.gold, width: 3),
                  ),
                  child: BrandEmblem(size: 88),
                ),
                const SizedBox(height: 22),
                Text(hi ? 'सेवा संगम' : 'SEVA SANGAM',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFFFD978), fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 10),
                Text(hi ? 'हर जरूरत के लिए, एक भरोसेमंद जगह' : 'One trusted destination for everyday needs',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 42),
                Text(hi ? 'अपनी भाषा चुनें' : 'CHOOSE YOUR LANGUAGE',
                  style: const TextStyle(color: Color(0xFFFFD978), fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: .8)),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _languageButton('हिंदी', 'hi')),
                  const SizedBox(width: 12),
                  Expanded(child: _languageButton('English', 'en')),
                ]),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity, height: 60,
                  child: ElevatedButton(
                    onPressed: _continue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD978),
                      foregroundColor: const Color(0xFF073326),
                      elevation: 10,
                      shadowColor: AppTheme.gold.withOpacity(.55),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(hi ? 'आगे बढ़ें' : 'GET STARTED',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: .4)),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_forward_rounded, size: 22),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        )),
      ),
    );
  }

  Widget _languageButton(String label, String code) {
    final selected = _language == code;
    return OutlinedButton(
      onPressed: () => setState(() => _language = code),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: selected ? const Color(0xFFFFD978) : Colors.white.withOpacity(.07),
        foregroundColor: selected ? const Color(0xFF073326) : Colors.white,
        side: BorderSide(color: selected ? AppTheme.gold : Colors.white54, width: selected ? 2 : 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
    );
  }
}
