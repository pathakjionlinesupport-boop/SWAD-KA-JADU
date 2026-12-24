import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'special_services_screen.dart';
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
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [AppTheme.forest, AppTheme.emerald, Color(0xFF123D31)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.gold, width: 1.3),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    Icon(Icons.grid_view_rounded, color: AppTheme.gold, size: 34),
                    SizedBox(width: 9),
                    Text('SWAD KA JADU', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  ]),
                  const SizedBox(height: 14),
                  Text(hi ? 'आपकी जरूरत, एक ही जगह' : 'Everyday services, in one place',
                    style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900, height: 1.18)),
                  const SizedBox(height: 7),
                  Text(hi ? 'अपनी जरूरत की सेवा चुनें और उसी सेवा की पूरी प्रक्रिया आगे बढ़ाएँ।' : 'Choose a service and continue through its dedicated journey.',
                    style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.5)),
                ]),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3A0710), Color(0xFF761B20), Color(0xFF123D31)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppTheme.gold, width: 1.8),
                    boxShadow: [BoxShadow(color: AppTheme.gold.withOpacity(.18), blurRadius: 16, offset: const Offset(0, 6))],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        width: 54, height: 54,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE8AD),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: AppTheme.gold, width: 1.5),
                        ),
                        child: const Icon(Icons.workspace_premium_rounded, color: Color(0xFF6E1720), size: 34),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('SWAD KA JADU', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Color(0xFFFFD978), fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1.0)),
                        Text(hi ? 'प्रीमियम डिजिटल सदस्यता कार्ड' : 'Premium Digital Membership Card',
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
                        Text(hi ? 'काम • सेवा • भरोसा — एक ही पहचान' : 'Work • Service • Trust — One Identity',
                          style: const TextStyle(color: Color(0xFFFFE8B0), fontSize: 11, fontWeight: FontWeight.w600)),
                      ])),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(color: const Color(0xFFFFD978), borderRadius: BorderRadius.circular(20)),
                        child: const Text('₹100', style: TextStyle(color: Color(0xFF4B1015), fontWeight: FontWeight.w900, fontSize: 17)),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4D9),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFFE7C46E), width: 1.2),
                      ),
                      child: Row(children: [
                        Container(
                          width: 48, height: 48,
                          decoration: BoxDecoration(color: const Color(0xFFE9D8B2), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.person_rounded, color: Color(0xFF6E1720), size: 34),
                        ),
                        const SizedBox(width: 11),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(hi ? 'आपकी पहचान, आपकी सदस्यता' : 'Your Identity. Your Membership.',
                            style: const TextStyle(color: Color(0xFF401016), fontSize: 14, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 3),
                          Text(hi ? 'यूनिक मेंबर आईडी • डिजिटल कार्ड • QR सत्यापन' : 'Unique Member ID • Digital Card • QR Verification',
                            style: const TextStyle(color: Color(0xFF59433A), fontSize: 11, fontWeight: FontWeight.w600)),
                        ])),
                        const Icon(Icons.verified_rounded, color: Color(0xFF16845B), size: 28),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    Text(hi ? 'काम देने वाले और काम पाने वाले—दोनों के लिए एक साझा सदस्यता पहचान।'
                      : 'One membership identity for both people offering work and people seeking work.',
                      style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4, fontWeight: FontWeight.w600)),
                  ]),
                ),
                const SizedBox(height: 12),
                Text(hi
                  ? 'SWAD KA JADU की सेवाओं का उपयोग करने और प्लेटफ़ॉर्म से काम पाने के लिए सक्रिय सदस्यता कार्ड अनिवार्य है।'
                  : 'An active membership card is required to use SWAD KA JADU services and receive work through the platform.',
                  style: TextStyle(color: dark ? Colors.white : AppTheme.forest, fontSize: 14, height: 1.45, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(hi
                  ? 'कार्ड से आपको यूनिक सदस्य आईडी और सत्यापन योग्य डिजिटल पहचान मिलती है।'
                  : 'Your card gives you a unique member ID and a verifiable digital identity.',
                  style: TextStyle(color: dark ? Colors.white70 : const Color(0xFF4D554F), fontSize: 13, height: 1.4)),
                const SizedBox(height: 4),
                Text(hi
                  ? 'बुकिंग, काम के अनुरोध और सदस्य सहायता का रिकॉर्ड एक ही सदस्यता से जुड़ा रहेगा।'
                  : 'Bookings, work requests and member support records stay linked to one membership.',
                  style: TextStyle(color: dark ? Colors.white70 : const Color(0xFF4D554F), fontSize: 13, height: 1.4)),
                const SizedBox(height: 4),
                Text(hi
                  ? '₹100 में डिजिटल कार्ड अपने मोबाइल में रखें और जरूरत पड़ने पर तुरंत दिखाएँ।'
                  : 'Get your digital card for ₹100, keep it on your phone and show it whenever needed.',
                  style: TextStyle(color: dark ? const Color(0xFFFFD978) : const Color(0xFF80601C), fontSize: 13, height: 1.4, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
            sliver: SliverList(delegate: SliverChildBuilderDelegate(
              (context, index) {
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
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: dark ? AppTheme.gold.withOpacity(.75) : const Color(0xFFD9B75C), width: 1.15),
                        ),
                        child: Row(children: [
                          Container(
                            width: 66, height: 66,
                            decoration: BoxDecoration(color: service.accent.withOpacity(dark ? .24 : .12), borderRadius: BorderRadius.circular(15)),
                            child: Icon(service.icon, color: dark ? service.accent.withOpacity(.98) : service.accent, size: 28),
                          ),
                          const SizedBox(width: 13),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(hi ? service.title : _englishTitle(index),
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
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
              },
              childCount: _services.length,
            )),
          ),
        ],
      ),
      bottomNavigationBar: CustomerBottomNavigationBar(
        selectedIndex: 4,
        onDestinationSelected: (index) {
          if (index == 5) return;
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            return;
          }
          final Widget? page = switch (index) {
            1 => CustomerMenuScreen(),
            3 => MyShopScreen(),
            _ => null,
          };
          if (page != null) {
            Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
          }
        },
      ),
    );
  }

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
