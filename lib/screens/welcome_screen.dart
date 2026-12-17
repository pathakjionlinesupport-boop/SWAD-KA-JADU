import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import 'customer_flow.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String _country = 'IN';
  String _language = 'hi';

  static const Map<String, String> _countries = {
    'IN': 'India',
    'NP': 'Nepal',
    'AE': 'United Arab Emirates',
    'GB': 'United Kingdom',
    'US': 'United States',
  };

  @override
  void initState() {
    super.initState();
    _country = AppSettings.instance.country.value;
    _language = AppSettings.instance.language.value;
  }

  Future<void> _continue() async {
    await AppSettings.instance.saveSelection(
      languageCode: _language,
      countryCode: _country,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const CustomerLoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hindi = _language == 'hi';
    return Scaffold(
      backgroundColor: AppTheme.forest,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const HomeHeader(),
                  const SizedBox(height: 24),
                  const Text(
                    'हरिद्वार की पावन धरती पर आपका हार्दिक स्वागत है',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, height: 1.25),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'माँ गंगा की नगरी में पधारने के लिए धन्यवाद। आपकी यात्रा में शुद्ध शाकाहारी स्वाद और अपनापन हमारा वादा है।',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    hindi ? 'स्वाद की दुनिया में आपका स्वागत है' : 'Welcome to a world of flavour',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    hindi ? 'शुरू करने से पहले अपना देश और पसंदीदा भाषा चुनें।' : 'Choose your country and preferred language to get started.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withOpacity(0.78), height: 1.5),
                  ),
                  const SizedBox(height: 30),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(24)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(hindi ? 'देश चुनें' : 'Select country', style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _country,
                          isExpanded: true,
                          decoration: const InputDecoration(border: OutlineInputBorder(), prefixIcon: Icon(Icons.public)),
                          items: _countries.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                          onChanged: (value) => setState(() => _country = value ?? 'IN'),
                        ),
                        const SizedBox(height: 18),
                        Text(hindi ? 'भाषा चुनें' : 'Select language', style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _language,
                          decoration: const InputDecoration(border: OutlineInputBorder(), prefixIcon: Icon(Icons.language)),
                          items: const [
                            DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                            DropdownMenuItem(value: 'en', child: Text('English')),
                          ],
                          onChanged: (value) => setState(() => _language = value ?? 'hi'),
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton(
                          onPressed: _continue,
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.forest, padding: const EdgeInsets.symmetric(vertical: 17)),
                          child: Text(hindi ? 'शुरू करें' : 'GET STARTED', style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    hindi ? 'आप बाद में भी भाषा बदल सकते हैं।' : 'You can change your language later.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
