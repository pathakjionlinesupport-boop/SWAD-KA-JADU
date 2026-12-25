import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'special_services_screen.dart';
import 'service_provider_jobs_screen.dart';
import 'catering_services_screen.dart';
import 'haridwar_travel_booking_screen.dart';
import 'customer_extra_screens.dart';

class CustomerServicesScreen extends StatelessWidget {
  const CustomerServicesScreen({super.key});

  static const _services = <({IconData icon, String title, String subtitle, String tag, Color accent})>[
    (icon: Icons.handyman_rounded, title: 'घर और दुकान के काम', subtitle: 'बढ़ई, प्लंबर, इलेक्ट्रिशियन, पेंटर और अन्य कारीगर बुक करें।', tag: 'काम करवाएँ / काम पाएँ', accent: Color(0xFF16845B)),
    (icon: Icons.temple_hindu_rounded, title: 'पंडित एवं धार्मिक सेवाएँ', subtitle: 'पूजा, हवन, विवाह संस्कार, कथा और अन्य धार्मिक आयोजन।', tag: 'धार्मिक सेवाएँ', accent: Color(0xFFB77919)),
    (icon: Icons.favorite_rounded, title: 'विवाह परिचय', subtitle: 'वर-वधू का निजी परिचय पंजीकरण और सुरक्षित संपर्क प्रक्रिया।', tag: 'निजी परिचय', accent: Color(0xFFB64A61)),
    (icon: Icons.celebration_rounded, title: 'कैटरिंग एवं कार्यक्रम', subtitle: 'टिफिन, भंडारा, लंगर, समारोह और बड़े आयोजनों की भोजन सेवा।', tag: 'भोजन एवं आयोजन', accent: Color(0xFFB77919)),
    (icon: Icons.travel_explore_rounded, title: 'हरिद्वार यात्रा सुविधा', subtitle: 'लोकल गाड़ी, पिकअप-ड्रॉप और ठहरने के लिए अनुरोध भेजें।', tag: 'यात्रा एवं ठहराव', accent: Color(0xFF2876A5)),
  ];

  void _open(BuildContext context, int index) {
    final Widget page = switch (index) {
      0 => const SpecialServicesScreen(),
      1 => const PanditBookingScreen(),
      2 => const MarriageIntroductionScreen(),
      3 => CateringServicesScreen(),
      _ => const HaridwarTravelBookingScreen(),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'सर्विसेज' : 'Services'), centerTitle: true),
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [AppTheme.forest, AppTheme.emerald, Color(0xFF123D31)]),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.gold, width: 1.3),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [Icon(Icons.grid_view_rounded, color: AppTheme.gold, size: 34), SizedBox(width: 9),
                Text('SWAD KA JADU', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.1))]),
              const SizedBox(height: 14),
              Text(hi ? 'आपकी जरूरत, एक ही जगह' : 'Everyday services, in one place',
                style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900, height: 1.18)),
              const SizedBox(height: 7),
              Text(hi ? 'अपनी जरूरत की सेवा चुनें और उसी सेवा की पूरी प्रक्रिया आगे बढ़ाएँ।' : 'Choose a service and continue through its dedicated journey.',
                style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.5)),
            ]),
          ),
        )),
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _classicCard(hi),
            const SizedBox(height: 13),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF20291F) : const Color(0xFFFFF7E5),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: const Color(0xFFC89A3A), width: 1.2),
              ),
              child: Column(children: [
                Text(hi ? 'अपनी पहचान को दीजिए एक नई शुरुआत!' : 'Give your identity a confident beginning!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, height: 1.3, fontWeight: FontWeight.w900,
                    color: dark ? const Color(0xFFFFD978) : const Color(0xFF67450B))),
                const SizedBox(height: 7),
                Text(hi
                  ? 'Classic सदस्यता कार्ड से SWAD KA JADU परिवार से जुड़ें। अपनी यूनिक सदस्य पहचान सँभालें और काम देने या काम पाने की दिशा में पहला कदम बढ़ाएँ। Gold और Premium कार्ड आगे चलकर सेवा एवं पात्रता के अनुसार एडमिन द्वारा दिए जा सकते हैं।'
                  : 'Join the SWAD KA JADU community with your Classic membership card. Keep your unique member identity and take the first step towards offering or finding work. Gold and Premium cards may be awarded later according to service and eligibility.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.5, color: dark ? Colors.white : const Color(0xFF4C463A))),
                const SizedBox(height: 8),
                Text(hi ? 'पहला कार्ड: CLASSIC  •  डिजिटल सदस्यता' : 'FIRST CARD: CLASSIC  •  DIGITAL MEMBERSHIP',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, letterSpacing: .4, fontWeight: FontWeight.w900,
                    color: dark ? const Color(0xFFFFD978) : const Color(0xFF80601C))),
              ]),
            ),
          ]),
        )),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
          sliver: SliverList(delegate: SliverChildBuilderDelegate((context, index) {
            final service = _services[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: dark ? const Color(0xFF171F1B) : const Color(0xFFFFFEFA),
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _open(context, index),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: dark ? AppTheme.gold.withOpacity(.75) : const Color(0xFFD9B75C), width: 1.15)),
                    child: Row(children: [
                      Container(width: 66, height: 66,
                        decoration: BoxDecoration(color: service.accent.withOpacity(dark ? .24 : .12), borderRadius: BorderRadius.circular(15)),
                        child: Icon(service.icon, color: service.accent, size: 28)),
                      const SizedBox(width: 13),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(hi ? service.title : _englishTitle(index), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                        const SizedBox(height: 4),
                        Text(hi ? service.subtitle : _englishSubtitle(index),
                          style: TextStyle(color: dark ? Colors.white70 : const Color(0xFF555D57), fontSize: 14, height: 1.45)),
                        const SizedBox(height: 7),
                        Text(hi ? service.tag : _englishTag(index),
                          style: TextStyle(color: dark ? const Color(0xFFFFD66B) : const Color(0xFF80601C), fontSize: 13, fontWeight: FontWeight.w800)),
                      ])),
                      const SizedBox(width: 7),
                      Icon(Icons.arrow_forward_ios_rounded, size: 17, color: dark ? AppTheme.gold : AppTheme.forest),
                    ]),
                  ),
                ),
              ),
            );
          }, childCount: _services.length)),
        ),
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _serviceActionCard(
              icon: Icons.engineering_rounded,
              title: hi ? 'काम पाने के लिए पंजीकरण' : 'Register to Find Work',
              detail: hi ? 'कारीगर और सेवा प्रदाता अपना हुनर, अनुभव और कार्यक्षेत्र दर्ज करें।'
                  : 'Workers and service providers can register their skills, experience and service area.',
              dark: dark,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const WorkerRegistrationScreen())),
            ),
            const SizedBox(height: 11),
            _serviceActionCard(
              icon: Icons.assignment_turned_in_rounded,
              title: hi ? 'मेरे असाइन किए गए काम' : 'My Assigned Jobs',
              detail: hi ? 'एडमिन द्वारा दिए गए काम और उनकी स्थिति देखें।'
                  : 'View jobs assigned by the admin and track their status.',
              dark: dark,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const ServiceProviderJobsScreen())),
            ),
          ]),
        )),
      ]),
      bottomNavigationBar: CustomerBottomNavigationBar(
        selectedIndex: 4,
        onDestinationSelected: (index) {
          if (index == 5) return;
          if (index == 0) { Navigator.of(context).popUntil((route) => route.isFirst); return; }
          final Widget? page = switch (index) {
            1 => CustomerMenuScreen(),
            3 => MyShopScreen(),
            _ => null,
          };
          if (page != null) Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
        },
      ),
    );
  }

  Widget _serviceActionCard({
    required IconData icon,
    required String title,
    required String detail,
    required bool dark,
    required VoidCallback onTap,
  }) => Material(
    color: dark ? const Color(0xFF17211B) : const Color(0xFFFFFEFA),
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.gold, width: 1.2),
        ),
        child: Row(children: [
          Icon(icon, color: dark ? AppTheme.gold : AppTheme.emerald, size: 32),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900,
              color: dark ? Colors.white : AppTheme.forest)),
            const SizedBox(height: 4),
            Text(detail, style: TextStyle(fontSize: 13, height: 1.4,
              color: dark ? Colors.white70 : const Color(0xFF555D57))),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, size: 17),
        ]),
      ),
    ),
  );

  Widget _classicCard(bool hi) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF0B4935), Color(0xFF167454), Color(0xFF082E24)]),
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: const Color(0xFFE6C46A), width: 1.7),
      boxShadow: [BoxShadow(color: const Color(0xFF0B4935).withOpacity(.22), blurRadius: 15, offset: const Offset(0, 6))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD978), size: 30),
        const SizedBox(width: 9),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('SWAD KA JADU', style: TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: .7)),
          Text('स्वाद • सेवा • विश्वास', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFFFFE7A8), borderRadius: BorderRadius.circular(20)),
          child: Text(hi ? 'पहला कार्ड' : 'FIRST CARD', style: const TextStyle(color: Color(0xFF174532), fontSize: 10, fontWeight: FontWeight.w900))),
      ]),
      const SizedBox(height: 17),
      Row(children: [
        Container(width: 58, height: 67, decoration: BoxDecoration(color: const Color(0xFFECE5D4),
          borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE6C46A))),
          child: const Icon(Icons.person_rounded, color: Color(0xFF426451), size: 42)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(hi ? 'डिजिटल सदस्यता कार्ड' : 'DIGITAL MEMBERSHIP CARD',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
          const SizedBox(height: 5),
          Text(hi ? 'सदस्य का नाम • फोटो • यूनिक आईडी' : 'Member name • Photo • Unique ID',
            style: const TextStyle(color: Color(0xFFE8F1EB), fontSize: 11, height: 1.35)),
          const SizedBox(height: 5),
          const Text('CLASSIC MEMBER', style: TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
        ])),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        const Icon(Icons.verified_user_rounded, color: Color(0xFFFFD978), size: 18),
        const SizedBox(width: 6),
        Expanded(child: Text(hi ? 'नमूना कार्ड • जारी होने पर वास्तविक विवरण दिखेंगे' : 'SAMPLE CARD • Actual details appear after issuance',
          style: const TextStyle(color: Color(0xFFE8F1EB), fontSize: 10, fontWeight: FontWeight.w600))),
        const Text('₹100', style: TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 17)),
      ]),
    ]),
  );

  String _englishTitle(int i) => const ['Home & Shop Services', 'Pandit & Religious Services', 'Marriage Introduction', 'Catering & Events', 'Haridwar Travel'][i];
  String _englishSubtitle(int i) => const [
    'Book carpenters, plumbers, electricians, painters and skilled workers.',
    'Book puja, havan, wedding rituals, kathas and religious ceremonies.',
    'Private bride and groom profile registration and assisted introductions.',
    'Tiffin, community meals, langar and event catering requests.',
    'Request local transport, pickup, drop and accommodation.',
  ][i];
  String _englishTag(int i) => const ['Work & Workforce', 'Religious Services', 'Private Profiles', 'Food & Events', 'Travel & Stay'][i];
}
