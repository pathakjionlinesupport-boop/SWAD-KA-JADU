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
      // Keep the previously saved country internally; it is no longer
      // requested from customers on the welcome screen.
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
    final height = MediaQuery.sizeOf(context).height;
    final compact = height < 700;

    return Scaffold(
      backgroundColor: AppTheme.adaptiveSurfaceColor,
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
                          color: AppTheme.adaptiveTextColor(AppTheme.forest),
                          fontSize: compact ? 21 : 24,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                          letterSpacing: hindi ? 0 : 1.1,
                        ),
                      ),
                      SizedBox(height: 9),
                      Text(
                        hindi
                            ? 'माँ गंगा की पावन नगरी में आपकी यात्रा मंगलमय हो।\nस्वाद, सेवा और अपनापन — यही हमारी पहचान है।'
                            : 'May your journey in the sacred city of Maa Ganga be wonderful.\nTaste, service and warmth — that is our promise.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.adaptiveTextColor(AppTheme.muted),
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
                          border: Border.all(color: AppTheme.border),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.forest.withOpacity(.06),
                              blurRadius: 18,
                              offset: Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hindi ? 'अपनी भाषा चुनें' : 'CHOOSE YOUR LANGUAGE',
                              style: TextStyle(
                                color: AppTheme.adaptiveTextColor(AppTheme.forest),
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .6,
                              ),
                            ),
                            SizedBox(height: 9),
                            DropdownButtonFormField<String>(
                              value: _language,
                              isExpanded: true,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Theme.of(context).inputDecorationTheme.fillColor,
                                prefixIcon: Icon(Icons.translate_rounded),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(13),
                                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(13),
                                  borderSide: BorderSide(color: AppTheme.adaptiveTextColor(Colors.black)),
                                ),
                              ),
                              items: [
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
                            backgroundColor: AppTheme.forest,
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
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .5,
                                ),
                              ),
                              SizedBox(width: 9),
                              Icon(Icons.arrow_forward_rounded, size: 19),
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
                    style: TextStyle(
                      color: AppTheme.adaptiveTextColor(AppTheme.forest),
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.forest,
            AppTheme.emerald,
            AppTheme.forest,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.forest.withOpacity(.2),
            blurRadius: 22,
            offset: Offset(0, 9),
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
              color: Colors.white.withOpacity(.13),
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
                        color: AppTheme.gold,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: BrandEmblem(size: 39),
                    ),
                    SizedBox(width: 12),
                    Expanded(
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
                Text(
                  'हरिद्वार  •  गंगा नगरी',
                  style: TextStyle(
                    color: AppTheme.gold,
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
                Text(
                  'शुद्ध शाकाहारी स्वाद • सच्ची मेहमाननवाज़ी',
                  style: TextStyle(
                    color: Colors.white,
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
