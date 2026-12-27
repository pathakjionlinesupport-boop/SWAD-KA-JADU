import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/device_location_service.dart';
import '../theme/app_theme.dart';
import 'customer_settings_screen.dart';
import '../widgets/customer_chat_action.dart';
import 'special_services_screen.dart';
import 'service_provider_jobs_screen.dart';
import 'catering_services_screen.dart';
import 'haridwar_travel_booking_screen.dart';
import 'customer_booking_status_screen.dart';

class CustomerServicesScreen extends StatefulWidget {
  const CustomerServicesScreen({super.key});

  @override
  State<CustomerServicesScreen> createState() => _CustomerServicesScreenState();
}

class _CustomerServicesScreenState extends State<CustomerServicesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _saveOpeningLocation());
  }

  Future<void> _saveOpeningLocation() async {
    try {
      final location = await DeviceLocationService.current();
      const storage = FlutterSecureStorage();
      await storage.write(key: 'swad_last_gps_address_v1', value: location.address);
      await storage.write(key: 'swad_last_gps_latitude_v1', value: location.latitude.toString());
      await storage.write(key: 'swad_last_gps_longitude_v1', value: location.longitude.toString());
    } catch (error) {
      debugPrint('Opening GPS capture unavailable: $error');
    }
  }

  static const _services = <({IconData icon, String title, String subtitle, String tag, String brand, String taglineHi, String taglineEn, Color accent})>[
    (icon: Icons.handyman_rounded, title: 'घर और दुकान के काम', subtitle: 'बढ़ई, प्लंबर, इलेक्ट्रिशियन, पेंटर और अन्य कारीगर बुक करें।', tag: 'काम करवाएँ / काम पाएँ', brand: 'Ghar Seva', taglineHi: 'भरोसे के कारीगर, आपके द्वार', taglineEn: 'Trusted Experts At Your Door', accent: Color(0xFF16845B)),
    (icon: Icons.temple_hindu_rounded, title: 'पंडित एवं धार्मिक सेवाएँ', subtitle: 'पूजा, हवन, विवाह संस्कार, कथा और अन्य धार्मिक आयोजन।', tag: 'धार्मिक सेवाएँ', brand: 'Sanskar Seva', taglineHi: 'हर संस्कार, सही विधि के साथ', taglineEn: 'Every Ritual, Done The Right Way', accent: Color(0xFFB77919)),
    (icon: Icons.favorite_rounded, title: 'विवाह परिचय', subtitle: 'वर-वधू का निजी परिचय पंजीकरण और सुरक्षित संपर्क प्रक्रिया।', tag: 'निजी परिचय', brand: 'Vivah Sangam', taglineHi: 'जहाँ रिश्ते दिल से बनते हैं', taglineEn: 'Where Hearts Find Their Match', accent: Color(0xFFB64A61)),
    (icon: Icons.celebration_rounded, title: 'कैटरिंग एवं कार्यक्रम', subtitle: 'टिफिन, भंडारा, लंगर, समारोह और बड़े आयोजनों की भोजन सेवा।', tag: 'भोजन एवं आयोजन', brand: 'Daawat', taglineHi: 'आपका कार्यक्रम, हमारी शान', taglineEn: 'Your Celebration, Our Pride', accent: Color(0xFFB77919)),
    (icon: Icons.travel_explore_rounded, title: 'हरिद्वार यात्रा सुविधा', subtitle: 'लोकल गाड़ी, पिकअप-ड्रॉप और ठहरने के लिए अनुरोध भेजें।', tag: 'यात्रा एवं ठहराव', brand: 'Haridwar Yatra', taglineHi: 'यात्रा आसान, दर्शन महान', taglineEn: 'Easy Journey, Divine Darshan', accent: Color(0xFF2876A5)),
  ];

  Widget _publishedPoster() => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.doc('publishedPosters/current').snapshots(),
    builder: (context, snapshot) {
      final data = snapshot.data?.data();
      final encoded = data?['imageBase64'];
      if (snapshot.hasError || data?['active'] != true || encoded is! String || encoded.isEmpty) {
        return const SizedBox.shrink();
      }
      try {
        final bytes = base64Decode(encoded);
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.memory(bytes, width: double.infinity, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
        );
      } catch (_) {
        return const SizedBox.shrink();
      }
    },
  );

  Future<void> _open(BuildContext context, int index) async {
    Map<String, dynamic> data = <String, dynamic>{};
    try { data = (await FirebaseFirestore.instance.doc('serviceControls/current').get()).data() ?? <String, dynamic>{}; } catch (_) { try { data = (await FirebaseFirestore.instance.doc('serviceControls/current').get(const GetOptions(source: Source.cache))).data() ?? <String, dynamic>{}; } catch (_) { /* Keep local defaults if no cached control exists. */ } }
    final keys = switch (index) {
      0 => <String>['work'],
      1 => <String>['pandit'],
      2 => <String>['marriage'],
      3 => <String>['catering'],
      _ => <String>['vehicle', 'room'],
    };
    final available = keys.any((key) => data[key] != false);
    if (!available) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('यह सेवा अभी Admin द्वारा बंद है।')));
      return;
    }
    final Widget page = switch (index) {
      0 => const SpecialServicesScreen(),
      1 => const PanditBookingScreen(),
      2 => const MarriageIntroductionScreen(),
      3 => CateringServicesScreen(),
      _ => const HaridwarTravelBookingScreen(),
    };
    if (context.mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _openControlledAction(BuildContext context, String key, Widget page) async {
    Map<String, dynamic> data = <String, dynamic>{};
    try {
      data = (await FirebaseFirestore.instance.doc('serviceControls/current').get()).data() ?? <String, dynamic>{};
    } catch (_) {
      try { data = (await FirebaseFirestore.instance.doc('serviceControls/current').get(const GetOptions(source: Source.cache))).data() ?? <String, dynamic>{}; } catch (_) {}
    }
    if (data[key] == false) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('यह सेवा अभी Admin द्वारा बंद है।')));
      return;
    }
    if (context.mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF14211B) : Colors.white;
    final textColor = dark ? Colors.white : AppTheme.forest;
    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'सर्विसेज' : 'Services'),
        centerTitle: false,
        actions: [
          const CustomerChatAction(),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: hi ? 'सेटिंग्स' : 'Settings',
              icon: const Icon(Icons.settings_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CustomerSettingsScreen()),
              ),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _publishedPoster(),
              Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 21, 20, 19),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: dark
                            ? const [Color(0xFF1C5943), Color(0xFF102E25)]
                            : const [Color(0xFF174D3C), Color(0xFF0D3329)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppTheme.gold.withOpacity(.85), width: 1.1),
                      boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.18), blurRadius: 18, offset: const Offset(0, 7))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            width: 42, height: 42,
                            decoration: BoxDecoration(color: AppTheme.gold.withOpacity(.18), borderRadius: BorderRadius.circular(14)),
                            child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD978), size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text('SEVA SANGAM', style: const TextStyle(color: Color(0xFFFFD978), fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.1))),
                          const Icon(Icons.verified_rounded, color: Color(0xFFFFD978), size: 21),
                        ]),
                        const SizedBox(height: 16),
                        Text(
                          hi ? 'हर सेवा, एक ही जगह' : 'Every Service, One Destination',
                          style: const TextStyle(color: Colors.white, fontSize: 20, height: 1.28, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          hi ? 'SEVA SANGAM — आपकी हर जरूरत के लिए भरोसेमंद सेवा मंच।' : 'SEVA SANGAM — a trusted destination for everyday services.',
                          style: const TextStyle(color: Color(0xFFE1EEE6), fontSize: 12, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _classicCard(hi),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(child: Text(hi ? 'आपके लिए सेवाएँ' : 'Explore services', style: TextStyle(color: textColor, fontSize: 19, fontWeight: FontWeight.w900))),
                      Text(hi ? '05 सेवाएँ' : '05 SERVICES', style: TextStyle(color: dark ? AppTheme.gold : AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .8)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(hi ? 'अपनी जरूरत के अनुसार सेवा चुनें' : 'Select what you need today', style: TextStyle(color: dark ? Colors.white60 : AppTheme.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final service = _services[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: surface,
                    borderRadius: BorderRadius.circular(20),
                    elevation: dark ? 0 : 1.5,
                    shadowColor: AppTheme.forest.withOpacity(.08),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _open(context, index),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 15, 13, 15),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: dark ? const Color(0xFF3D5C4B) : const Color(0xFFE8E0D1), width: 1),
                        ),
                        child: Row(children: [
                          Container(
                            width: 58, height: 58,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft, end: Alignment.bottomRight,
                                colors: [service.accent.withOpacity(dark ? .34 : .16), service.accent.withOpacity(dark ? .16 : .07)],
                              ),
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: Icon(service.icon, color: service.accent, size: 27),
                          ),
                          const SizedBox(width: 13),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(service.brand, style: TextStyle(color: service.accent, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: .25)),
                              const SizedBox(height: 3),
                              Text(hi ? service.taglineHi : service.taglineEn, style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 12, height: 1.25)),
                              const SizedBox(height: 5),
                              Text(hi ? service.title : _englishTitle(index), style: TextStyle(color: textColor.withOpacity(.86), fontWeight: FontWeight.w700, fontSize: 12, height: 1.25)),
                              const SizedBox(height: 5),
                              Text(hi ? service.subtitle : _englishSubtitle(index), style: TextStyle(color: dark ? Colors.white70 : const Color(0xFF66716A), fontSize: 11.5, height: 1.4)),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                decoration: BoxDecoration(color: service.accent.withOpacity(dark ? .22 : .09), borderRadius: BorderRadius.circular(20)),
                                child: Text(hi ? service.tag : _englishTag(index), style: TextStyle(color: service.accent, fontSize: 10, fontWeight: FontWeight.w900)),
                              ),
                            ],
                          )),
                          const SizedBox(width: 8),
                          Container(
                            width: 30, height: 30,
                            decoration: BoxDecoration(color: dark ? const Color(0xFF263B30) : const Color(0xFFF5F1E8), shape: BoxShape.circle),
                            child: Icon(Icons.arrow_forward_rounded, size: 17, color: dark ? AppTheme.gold : AppTheme.forest),
                          ),
                        ]),
                      ),
                    ),
                  ),
                );
              }, childCount: _services.length),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 26),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(hi ? 'मेरी बुकिंग और काम' : 'My bookings & work', style: TextStyle(color: textColor, fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                _serviceActionCard(
                  icon: Icons.receipt_long_rounded,
                  title: hi ? 'मेरी बुकिंग / मेरी स्थिति' : 'My Bookings / Status',
                  detail: hi ? 'खाना, काम, विवाह, कैटरिंग और यात्रा की स्थिति देखें।' : 'Track food, work, marriage, catering and travel requests.',
                  dark: dark,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerBookingStatusScreen())),
                ),
                const SizedBox(height: 10),
                _serviceActionCard(
                  icon: Icons.engineering_rounded,
                  title: hi ? 'काम पाने के लिए पंजीकरण' : 'Register to Find Work',
                  detail: hi ? 'काम भी, काम करने वाले भी' : 'Jobs And People, Connected',
                  dark: dark,
                  onTap: () => _openControlledAction(context, 'workerRegistration', const WorkerRegistrationScreen()),
                ),
                const SizedBox(height: 10),
                _serviceActionCard(
                  icon: Icons.assignment_turned_in_rounded,
                  title: hi ? 'मेरे असाइन किए गए काम' : 'My Assigned Jobs',
                  detail: hi ? 'एडमिन द्वारा दिए गए काम और उनकी स्थिति देखें।' : 'View jobs assigned by the admin and track their status.',
                  dark: dark,
                  onTap: () => _openControlledAction(context, 'work', const ServiceProviderJobsScreen()),
                ),
              ]),
            ),
          ),
        ],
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

  Widget _classicCard(bool hi) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return _classicCardContent(hi, null);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('membershipCards').doc(uid).snapshots(),
      builder: (context, snapshot) => _classicCardContent(hi, snapshot.data?.data()),
    );
  }

  Widget _classicCardContent(bool hi, Map<String, dynamic>? card) {
    final issued = card != null && card['tier'] == 'classic';
    final active = issued && card['status'] == 'active';
    final cardId = (card?['cardId'] ?? '').toString();
    return Container(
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
            Text('SEVA SANGAM', style: TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: .7)),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFFFE7A8), borderRadius: BorderRadius.circular(20)),
            child: Text(active ? (hi ? 'सक्रिय कार्ड' : 'ACTIVE CARD') : (hi ? 'पहला कार्ड' : 'FIRST CARD'),
              style: const TextStyle(color: Color(0xFF174532), fontSize: 10, fontWeight: FontWeight.w900))),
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
            Text(active ? cardId : (hi ? 'एडमिन की जाँच के बाद Classic कार्ड जारी होगा' : 'Classic card will appear after admin approval'),
              style: const TextStyle(color: Color(0xFFE8F1EB), fontSize: 11, height: 1.35)),
            const SizedBox(height: 5),
            const Text('CLASSIC MEMBER', style: TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
          ])),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Icon(active ? Icons.verified_user_rounded : Icons.pending_outlined, color: const Color(0xFFFFD978), size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(active
            ? (hi ? 'आपका Classic कार्ड सक्रिय है • सर्विस शुल्क 0%' : 'Classic card active • 0% service fee')
            : (hi ? 'कार्ड जारी होने तक सामान्य 20% सेवा शुल्क लागू होगा' : 'Standard 20% service fee until card activation'),
            style: const TextStyle(color: Color(0xFFE8F1EB), fontSize: 10, fontWeight: FontWeight.w600))),
          Text(active ? (hi ? 'सक्रिय' : 'ACTIVE') : (hi ? 'लंबित' : 'PENDING'),
            style: const TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 12)),
        ]),
      ]),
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
