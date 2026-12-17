import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../theme/app_theme.dart';
import 'customer_flow.dart';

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
      // Keep the previously saved country internally; it is no longer
      // requested from customers on the welcome screen.
      countryCode: AppSettings.instance.country.value,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const CustomerLoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hindi = _language == 'hi';
    final height = MediaQuery.sizeOf(context).height;
    final compact = height < 700;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F0E8),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 22,
              vertical: compact ? 10 : 18,
            ),
            child: Column(
              children: [
                _HaridwarBrandBanner(compact: compact),
                SizedBox(height: compact ? 15 : 22),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        hindi ? 'हरिद्वार में आपका स्वागत है' : 'WELCOME TO HARIDWAR',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.forest,
                          fontSize: compact ? 21 : 24,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                          letterSpacing: hindi ? 0 : 1.1,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        hindi
                            ? 'माँ गंगा की पावन नगरी में आपकी यात्रा मंगलमय हो।\nस्वाद, सेवा और अपनापन — यही हमारी पहचान है।'
                            : 'May your journey in the sacred city of Maa Ganga be wonderful.\nTaste, service and warmth — that is our promise.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF76666A),
                          fontSize: compact ? 12 : 13,
                          height: 1.55,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: compact ? 17 : 24),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(17, 14, 17, 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(color: const Color(0xFFE8D9C8)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF49333A).withOpacity(.06),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hindi ? 'अपनी भाषा चुनें' : 'CHOOSE YOUR LANGUAGE',
                              style: const TextStyle(
                                color: AppTheme.forest,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .6,
                              ),
                            ),
                            const SizedBox(height: 9),
                            DropdownButtonFormField<String>(
                              value: _language,
                              isExpanded: true,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: const Color(0xFFFFFAF5),
                                prefixIcon: const Icon(Icons.translate_rounded),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(13),
                                  borderSide: const BorderSide(color: Color(0xFFE8D9C8)),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(13),
                                  borderSide: const BorderSide(color: Color(0xFFE8D9C8)),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                                DropdownMenuItem(value: 'en', child: Text('English')),
                              ],
                              onChanged: (value) => setState(() => _language = value ?? 'hi'),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: compact ? 14 : 20),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _continue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF56313D),
                            foregroundColor: Colors.white,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                hindi ? 'आगे बढ़ें' : 'CONTINUE',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .5,
                                ),
                              ),
                              const SizedBox(width: 9),
                              const Icon(Icons.arrow_forward_rounded, size: 19),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    hindi ? 'स्वाद का जादू • हरिद्वार' : 'SWAD KA JADU • HARIDWAR',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF9A8584),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HaridwarBrandBanner extends StatelessWidget {
  final bool compact;

  const _HaridwarBrandBanner({required this.compact});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: compact ? 140 : 190,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF261F32),
            Color(0xFF56313D),
            Color(0xFF9B5746),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF392531).withOpacity(.2),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -55,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(.08), width: 22),
              ),
            ),
          ),
          Positioned(
            right: 25,
            bottom: -33,
            child: Icon(
              Icons.waves_rounded,
              size: 145,
              color: const Color(0xFFB9DDE0).withOpacity(.13),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: compact ? 9 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5D9A6),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.temple_hindu_rounded,
                        color: Color(0xFF56313D),
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'SWAD KA JADU',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 7 : 18),
                const Text(
                  'हरिद्वार  •  गंगा नगरी',
                  style: TextStyle(
                    color: Color(0xFFF4CE8B),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .8,
                  ),
                ),
                SizedBox(height: compact ? 4 : 7),
                Text(
                  'स्वाद के साथ, अपनापन भी',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 17 : 22,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
                SizedBox(height: compact ? 3 : 6),
                const Text(
                  'शुद्ध शाकाहारी स्वाद • सच्ची मेहमाननवाज़ी',
                  style: TextStyle(
                    color: Color(0xFFEADBD5),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
