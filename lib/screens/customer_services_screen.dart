import 'dart:convert';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/device_location_service.dart';
import '../services/daily_update_engine.dart';
import '../services/app_settings.dart';
import '../services/platform_catalogue_service.dart';
import '../theme/app_theme.dart';
import 'customer_settings_screen.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/brand_identity.dart';
import '../widgets/customer_profile_avatar.dart';
import '../widgets/food_city_access_gate.dart';
import 'special_services_screen.dart';
import 'catering_services_screen.dart';
import 'catering_booking_screen.dart';
import 'haridwar_travel_booking_screen.dart';
import 'customer_booking_status_screen.dart';
import 'service_provider_jobs_screen.dart';
import 'restaurant_marketplace_screen.dart';
import 'customer_government_schemes_screen.dart';

class CustomerServicesScreen extends StatefulWidget {
  const CustomerServicesScreen({super.key});

  static List<String> get serviceBrandOrder =>
      _CustomerServicesScreenState.serviceBrandOrder;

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
    (icon: Icons.restaurant_menu_rounded, title: 'शुद्ध शाकाहारी भोजन', subtitle: 'देश और शहर के अनुसार भोजन अनुरोध।', tag: 'भोजन सेवा', brand: 'Swad Ka Jadu', taglineHi: 'शुद्ध स्वाद, हर निवाले में', taglineEn: 'Pure Taste In Every Bite', accent: Color(0xFF8B4DB8)),
    (icon: Icons.handyman_rounded, title: 'घर और दुकान के काम', subtitle: 'बढ़ई, प्लंबर, इलेक्ट्रिशियन, पेंटर और अन्य कारीगर बुक करें।', tag: 'काम करवाएँ / काम पाएँ', brand: 'Ghar Seva', taglineHi: 'भरोसे के कारीगर, आपके द्वार', taglineEn: 'Trusted Experts At Your Door', accent: Color(0xFF16845B)),
    (icon: Icons.temple_hindu_rounded, title: 'पंडित एवं धार्मिक सेवाएँ', subtitle: 'पूजा, हवन, विवाह संस्कार, कथा और अन्य धार्मिक आयोजन।', tag: 'धार्मिक सेवाएँ', brand: 'Sanskar Seva', taglineHi: 'हर संस्कार, सही विधि के साथ', taglineEn: 'Every Ritual, Done The Right Way', accent: Color(0xFFB77919)),
    (icon: Icons.favorite_rounded, title: 'विवाह परिचय', subtitle: 'वर-वधू का निजी परिचय पंजीकरण और सुरक्षित संपर्क प्रक्रिया।', tag: 'निजी परिचय', brand: 'Vivah Sangam', taglineHi: 'जहाँ रिश्ते दिल से बनते हैं', taglineEn: 'Where Hearts Find Their Match', accent: Color(0xFFB64A61)),
    (icon: Icons.celebration_rounded, title: 'कैटरिंग एवं कार्यक्रम', subtitle: 'टिफिन, भंडारा, लंगर, समारोह और बड़े आयोजनों की भोजन सेवा।', tag: 'भोजन एवं आयोजन', brand: 'Daawat', taglineHi: 'आपका कार्यक्रम, हमारी शान', taglineEn: 'Your Celebration, Our Pride', accent: Color(0xFFB34E20)),
    (icon: Icons.travel_explore_rounded, title: 'हरिद्वार यात्रा सुविधा', subtitle: 'देश और शहर के अनुसार वाहन और ठहराव अनुरोध।', tag: 'यात्रा एवं ठहराव', brand: 'Haridwar Yatra', taglineHi: 'यात्रा आसान, दर्शन महान', taglineEn: 'Easy Journey, Divine Darshan', accent: Color(0xFF2876A5)),
    (icon: Icons.engineering_rounded, title: 'रोजगार एवं कारीगर', subtitle: 'काम खोजें या अपनी सेवा पंजीकृत करें।', tag: 'रोजगार', brand: 'Rozgar Sangam', taglineHi: 'हुनर को मिले सही अवसर', taglineEn: 'Skills Meet Opportunity', accent: Color(0xFFCE6A24)),
  ];

  static List<String> get serviceBrandOrder =>
      _services.map((service) => service.brand).toList(growable: false);

  List<({String title, IconData icon})> _subServices(int index) => switch (index) {
    0 => const [
      (title: 'टिफिन सर्विस', icon: Icons.lunch_dining_rounded),
      (title: 'बल्क ऑर्डर', icon: Icons.groups_rounded),
      (title: 'कस्टम थाली', icon: Icons.dinner_dining_rounded),
      (title: 'कस्टम नाश्ता', icon: Icons.free_breakfast_rounded),
      (title: 'मेन्यू और व्यंजन', icon: Icons.restaurant_menu_rounded),
    ],
    1 => const [
      (title: 'इलेक्ट्रिशियन', icon: Icons.electrical_services_rounded),
      (title: 'प्लंबर', icon: Icons.plumbing_rounded),
      (title: 'बढ़ई / फर्नीचर', icon: Icons.chair_alt_rounded),
      (title: 'पेंटर / पुताई', icon: Icons.format_paint_rounded),
      (title: 'राजमिस्त्री', icon: Icons.foundation_rounded),
      (title: 'AC / फ्रिज रिपेयर', icon: Icons.ac_unit_rounded),
      (title: 'RO रिपेयर', icon: Icons.water_drop_rounded),
      (title: 'घर की सफाई', icon: Icons.cleaning_services_rounded),
      (title: 'घर का कुक', icon: Icons.soup_kitchen_rounded),
      (title: 'धुलाई / प्रेस', icon: Icons.local_laundry_service_rounded),
      (title: 'माली', icon: Icons.yard_rounded),
      (title: 'कीट नियंत्रण', icon: Icons.pest_control_rounded),
      (title: 'पैकिंग / शिफ्टिंग', icon: Icons.inventory_2_rounded),
      (title: 'सिक्योरिटी गार्ड', icon: Icons.security_rounded),
      (title: 'कार / बाइक मैकेनिक', icon: Icons.car_repair_rounded),
      (title: 'दर्जी', icon: Icons.design_services_rounded),
      (title: 'ब्यूटी / मेकअप', icon: Icons.face_retouching_natural_rounded),
      (title: 'ड्राइवर', icon: Icons.directions_car_filled_rounded),
      (title: 'ऑफिस / दुकान सफाई', icon: Icons.store_mall_directory_rounded),
      (title: 'CCTV / नेटवर्क', icon: Icons.cable_rounded),
    ],
    2 => const [
      (title: 'शादी / विवाह संस्कार', icon: Icons.favorite_rounded),
      (title: 'सगाई / तिलक', icon: Icons.celebration_rounded),
      (title: 'मुंडन संस्कार', icon: Icons.child_care_rounded),
      (title: 'नामकरण संस्कार', icon: Icons.child_friendly_rounded),
      (title: 'गृह प्रवेश / वास्तु पूजा', icon: Icons.home_rounded),
      (title: 'पूजा / हवन', icon: Icons.local_fire_department_rounded),
      (title: 'सत्यनारायण कथा', icon: Icons.menu_book_rounded),
      (title: 'भागवत कथा', icon: Icons.auto_stories_rounded),
      (title: 'श्राद्ध / पितृ कर्म', icon: Icons.spa_rounded),
      (title: 'जनेऊ / उपनयन संस्कार', icon: Icons.self_improvement_rounded),
      (title: 'दैनिक पूजा', icon: Icons.temple_hindu_rounded),
      (title: 'अन्य धार्मिक कार्यक्रम', icon: Icons.more_horiz_rounded),
    ],
    3 => const [
      (title: 'वर परिचय', icon: Icons.person_rounded),
      (title: 'वधू परिचय', icon: Icons.person_2_rounded),
    ],
    4 => const [
      (title: 'भंडारा', icon: Icons.volunteer_activism_rounded),
      (title: 'लंगर सेवा', icon: Icons.soup_kitchen_rounded),
      (title: 'प्रसाद वितरण', icon: Icons.temple_hindu_rounded),
      (title: 'कैटरिंग सेवा', icon: Icons.room_service_rounded),
      (title: 'कथा / सत्संग भोजन', icon: Icons.menu_book_rounded),
      (title: 'तीर्थयात्री समूह भोजन', icon: Icons.groups_rounded),
      (title: 'शादी / विवाह भोजन', icon: Icons.favorite_rounded),
      (title: 'जन्मदिन / पार्टी', icon: Icons.cake_rounded),
      (title: 'सगाई / सालगिरह', icon: Icons.celebration_rounded),
      (title: 'अन्य आयोजन', icon: Icons.more_horiz_rounded),
    ],
    5 => const [
      (title: 'लोकल गाड़ी / टैक्सी', icon: Icons.local_taxi_rounded),
      (title: 'कमरा / ठहराव', icon: Icons.hotel_rounded),
    ],
    _ => const [
      (title: 'कारीगर पंजीकरण', icon: Icons.engineering_rounded),
      (title: 'मेरे असाइन किए काम', icon: Icons.assignment_turned_in_rounded),
    ],
  };

  void _openSubService(BuildContext context, int serviceIndex, String subserviceId, String title) {
    final Widget page = switch (serviceIndex) {
      0 => subserviceId == 'meals'
        ? const RestaurantMarketplaceScreen()
        : FoodCityAccessGate(child: CateringBookingScreen(serviceType: title, brand: 'food', foodOnly: true)),
      1 => SpecialServicesScreen(initialCategory: title),
      2 => PanditBookingScreen(initialWork: title),
      3 => MarriageIntroductionScreen(initialGender: title.toLowerCase().contains('वधू') ? 'वधू' : title),
      4 => CateringBookingScreen(serviceType: title),
      5 => HaridwarTravelBookingScreen(initialKind: subserviceId == 'room' ? 'room' : 'vehicle'),
      _ => subserviceId == 'job_opportunities'
        ? const ServiceProviderJobsScreen()
        : const WorkerRegistrationScreen(),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Widget _subServiceRail(BuildContext context, int serviceIndex, bool hi, bool dark) =>
    StreamBuilder<List<PlatformServiceDefinition>>(
      stream: PlatformCatalogueService.instance.watchServices(),
      builder: (context, snapshot) {
        final services = snapshot.data ?? PlatformCatalogueService.defaults;
        if (serviceIndex >= services.length) return const SizedBox.shrink();
        final service = services[serviceIndex];
        final options = service.subservices.where((item) => item.enabled).toList();
        if (options.isEmpty) return const SizedBox.shrink();
        final legacy = _subServices(serviceIndex);
        return SizedBox(
          height: 78,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: options.length,
            separatorBuilder: (_, __) => const SizedBox(width: 9),
            itemBuilder: (context, index) {
              final item = options[index];
              final matches = legacy.where((old) => old.title == item.name).toList();
              final icon = matches.isEmpty ? Icons.miscellaneous_services_rounded : matches.first.icon;
              return Material(
                color: dark ? const Color(0xFF203329) : const Color(0xFFF5F8F1),
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => _openSubService(context, serviceIndex, item.id, item.name),
                  child: Container(
                    width: 112,
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: AppTheme.gold.withOpacity(.65)),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(icon, size: 23, color: dark ? AppTheme.gold : AppTheme.emerald),
                      const SizedBox(height: 5),
                      Text(item.name, textAlign: TextAlign.center, maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, height: 1.1, fontWeight: FontWeight.w800,
                          color: dark ? Colors.white : AppTheme.forest)),
                    ]),
                  ),
                ),
              );
            },
          ),
        );
      },
    );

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
      0 => <String>['food', 'restaurantMarketplace'],
      1 => <String>['work'],
      2 => <String>['pandit'],
      3 => <String>['marriage'],
      4 => <String>['catering'],
      5 => <String>['vehicle', 'room'],
      _ => <String>['workerRegistration'],
    };
    final available = keys.any((key) => data[key] != false);
    if (!available) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Localizations.localeOf(context).languageCode != 'en' ? 'यह सेवा Admin द्वारा पूरी तरह बंद है।' : 'This service is globally disabled by Admin.')));
      return;
    }
    const serviceIds = ['swad_ka_jadu','ghar_seva','sanskar_seva','vivah_sangam','daawat','haridwar_yatra','rozgar_sangam'];
    final locationAvailable = await PlatformCatalogueService.instance.isServiceEnabledAtLocation(
      countryCode: AppSettings.instance.country.value,
      city: AppSettings.instance.city.value,
      serviceId: serviceIds[index],
    );
    if (!locationAvailable && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        Localizations.localeOf(context).languageCode != 'en'
          ? 'इस देश/शहर में सेवा अभी चालू नहीं है। आपका अनुरोध फिर भी Admin को उपलब्धता जाँचने के लिए भेजा जा सकता है।'
          : 'This service is not live in this country/city yet. You can still submit a request for Admin availability review.',
      )));
    }
    final Widget page = switch (index) {
      0 => const RestaurantMarketplaceScreen(),
      1 => const SpecialServicesScreen(),
      2 => const PanditBookingScreen(),
      3 => const MarriageIntroductionScreen(),
      4 => CateringServicesScreen(),
      5 => const HaridwarTravelBookingScreen(),
      _ => const WorkerRegistrationScreen(),
    };
    if (context.mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textColor = dark ? Colors.white : AppTheme.forest;
    return Scaffold(
      appBar: AppBar(
        title: Row(mainAxisSize: MainAxisSize.min, children: [BrandEmblem(size: 30), const SizedBox(width: 9), Text(hi ? 'सेवा संगम' : 'SEVA SANGAM', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .3))]),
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
                  const SizedBox(height: 14),
                  _classicCard(hi),
                  const SizedBox(height: 12),
                  const HomeUtilityStrip(),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(child: Text(hi ? 'आपके लिए सेवाएँ' : 'Explore services', style: TextStyle(color: textColor, fontSize: 19, fontWeight: FontWeight.w900))),
                      Text(hi ? '7 सेवाएँ + सरकारी योजनाएँ' : '7 SERVICES + GOVERNMENT SCHEMES', style: TextStyle(color: dark ? AppTheme.gold : AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .8)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(hi ? 'अपनी जरूरत के अनुसार सेवा चुनें' : 'Select what you need today', style: TextStyle(color: dark ? Colors.white60 : AppTheme.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
              child: Material(
                color: dark ? const Color(0xFF17251E) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerGovernmentSchemesScreen())),
                  child: Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 3),
                      child: Row(children: [
                        Expanded(child: Text(hi ? 'सरकारी योजनाएँ' : 'Government Schemes', style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w900))),
                        Icon(Icons.arrow_forward_rounded, color: dark ? AppTheme.gold : AppTheme.emerald, size: 20),
                      ])),
                  ])),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final service = _services[index];
                const namesHi = ['स्वाद का जादू', 'घर सेवा', 'संस्कार सेवा', 'विवाह संगम', 'दावत', 'हरिद्वार यात्रा', 'रोज़गार संगम'];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: dark ? const Color(0xFF17251E) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _open(context, index),
                      child: Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 3),
                          child: Row(children: [
                            Expanded(child: Text(hi ? namesHi[index] : service.brand,
                              style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w900))),
                            Icon(Icons.arrow_forward_rounded, color: dark ? AppTheme.gold : AppTheme.emerald, size: 20),
                          ])),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 8, 6, 5),
                          child: _subServiceRail(context, index, hi, dark),
                        ),
                      ])),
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
                                _serviceActionCard(
                  icon: Icons.receipt_long_rounded,
                  title: hi ? 'मेरी बुकिंग' : 'My Bookings',
                  detail: hi ? 'खाना, काम, विवाह, कैटरिंग और यात्रा की स्थिति देखें।' : 'Track food, work, marriage, catering and travel requests.',
                  dark: dark,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerBookingStatusScreen())),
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
      stream: FirebaseFirestore.instance.collection('customerIdentityLinks').doc(uid).snapshots(),
      builder: (context, linkSnapshot) {
        final legacyUid = linkSnapshot.data?.data()?['legacyUid'] as String? ?? uid;
        final expectedNumber = linkSnapshot.data?.data()?['customerNumber'];
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('membershipCards').doc(legacyUid).snapshots(),
          builder: (context, cardSnapshot) {
            final card = cardSnapshot.data?.data();
            if (expectedNumber is int && card != null && card['customerNumber'] != expectedNumber) {
              return _classicCardContent(hi, null);
            }
            return _classicCardContent(hi, card);
          },
        );
      },
    );
  }

  Widget _classicCardContent(bool hi, Map<String, dynamic>? card) {
    final issued = card != null && card['tier'] == 'classic';
    final active = issued && card['status'] == 'active';
    final cardId = (card?['cardId'] ?? '').toString();
    return Container(
      padding: const EdgeInsets.all(10),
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
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(hi ? 'सेवा संगम' : 'SEVA SANGAM', style: const TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: .7)),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFFFE7A8), borderRadius: BorderRadius.circular(20)),
            child: Text(active ? (hi ? 'सक्रिय कार्ड' : 'ACTIVE CARD') : (hi ? 'पहला कार्ड' : 'FIRST CARD'),
              style: const TextStyle(color: Color(0xFF174532), fontSize: 10, fontWeight: FontWeight.w900))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          const CustomerProfileAvatar(size: 48),
          const SizedBox(width: 9),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(((card?['customerName'] ?? card?['name'])?.toString().trim().isNotEmpty == true)
                  ? (card?['customerName'] ?? card?['name']).toString().trim()
                  : ((FirebaseAuth.instance.currentUser?.displayName?.trim().isNotEmpty == true)
                      ? FirebaseAuth.instance.currentUser!.displayName!.trim()
                      : ((FirebaseAuth.instance.currentUser?.email?.contains('@') == true)
                          ? FirebaseAuth.instance.currentUser!.email!.split('@').first
                          : (hi ? 'प्रिय ग्राहक' : 'Valued Customer'))),
              style: const TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 15)),
            const SizedBox(height: 3),
            Text(hi ? 'डिजिटल सदस्यता कार्ड' : 'DIGITAL MEMBERSHIP CARD',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
            const SizedBox(height: 5),
            Text(active ? cardId : (hi ? 'एडमिन की जाँच के बाद क्लासिक सदस्यता कार्ड जारी होगा' : 'Classic card will appear after admin approval'),
              style: const TextStyle(color: Color(0xFFE8F1EB), fontSize: 11, height: 1.35)),
            const SizedBox(height: 5),
            Text(hi ? 'क्लासिक सदस्य' : 'CLASSIC MEMBER', style: const TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
          ])),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Icon(active ? Icons.verified_user_rounded : Icons.pending_outlined, color: const Color(0xFFFFD978), size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(active
            ? (hi ? 'आपकी क्लासिक सदस्यता सक्रिय है • सेवा शुल्क 0%' : 'Classic card active • 0% service fee')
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

class HomeUtilityStrip extends StatefulWidget {
  const HomeUtilityStrip({super.key});
  @override
  State<HomeUtilityStrip> createState() => _HomeUtilityStripState();
}

class _HomeUtilityStripState extends State<HomeUtilityStrip> {
  static const _storage = FlutterSecureStorage();
  String _note = '';
  String _alarmTime = '';

  @override
  void initState() {
    super.initState();
    _storage.read(key: 'seva_home_note_v1').then((value) {
      if (mounted) setState(() => _note = value ?? '');
    });
    _storage.read(key: 'seva_home_alarm_v1').then((value) {
      if (mounted) setState(() => _alarmTime = value ?? '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final items = [
      (hi ? 'मौसम' : 'Weather', Icons.wb_sunny_rounded, _weather),
      (hi ? 'कंपास' : 'Compass', Icons.explore_rounded, _compass),
      (hi ? 'टाइमर' : 'Timer', Icons.timer_rounded, _timer),
      (hi ? 'अलार्म' : 'Alarm', Icons.alarm_rounded, _alarm),
      (hi ? 'नोट्स' : 'Notes', Icons.sticky_note_2_rounded, _notes),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF14211B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gold.withOpacity(.55)),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: items.map((item) =>
        Expanded(child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: item.$3,
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(item.$2, color: AppTheme.emerald, size: 23),
            const SizedBox(height: 4),
            Text(item.$1, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 10, fontWeight: FontWeight.w800)),
          ])),
        )),
      ).toList()),
    );
  }

  Future<void> _weather() async {
    final item = dailyServiceCatalogue.firstWhere((entry) => entry.id == 'मौसम-खेती-01');
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DailyServiceContentScreen(item: item),
    ));
  }

  Future<void> _compass() async {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text(hi ? 'कंपास' : 'Compass'),
      content: SizedBox(height: 190, child: Center(child: Stack(alignment: Alignment.center, children: [
        Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppTheme.gold, width: 2))),
        const Icon(Icons.navigation_rounded, size: 82, color: AppTheme.emerald),
        Positioned(top: 4, child: Text(hi ? 'उत्तर' : 'N', style: const TextStyle(fontWeight: FontWeight.w900))),
        Positioned(bottom: 4, child: Text(hi ? 'दक्षिण' : 'S', style: const TextStyle(fontWeight: FontWeight.w900))),
        Positioned(left: 5, child: Text(hi ? 'पश्चिम' : 'W', style: const TextStyle(fontWeight: FontWeight.w900))),
        Positioned(right: 5, child: Text(hi ? 'पूर्व' : 'E', style: const TextStyle(fontWeight: FontWeight.w900))),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(hi ? 'बंद करें' : 'Close'))],
    ));
  }

  Future<void> _timer() async {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    int seconds = 60;
    Timer? ticker;
    bool running = false;
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) =>
      AlertDialog(
        title: Text(hi ? 'टाइमर' : 'Timer'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: AppTheme.emerald)),
          Slider(value: seconds.toDouble(), min: 10, max: 600, divisions: 59,
            onChanged: running ? null : (v) => refresh(() => seconds = v.round())),
        ]),
        actions: [
          TextButton(onPressed: () { ticker?.cancel(); refresh(() { running = false; seconds = 60; }); }, child: Text(hi ? 'रीसेट' : 'Reset')),
          ElevatedButton(onPressed: () {
            if (running) { ticker?.cancel(); refresh(() => running = false); return; }
            refresh(() => running = true);
            ticker = Timer.periodic(const Duration(seconds: 1), (t) {
              if (seconds <= 1) { t.cancel(); refresh(() { seconds = 0; running = false; }); }
              else { refresh(() => seconds--); }
            });
          }, child: Text(running ? (hi ? 'रोकें' : 'Pause') : (hi ? 'शुरू करें' : 'Start'))),
        ],
      ),
    )).whenComplete(() => ticker?.cancel());
  }

  Future<void> _alarm() async {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final previous = _alarmTime;
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked == null) return;
    final value = picked.format(context);
    await _storage.write(key: 'seva_home_alarm_v1', value: value);
    if (mounted) setState(() => _alarmTime = value);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(hi ? 'अलार्म का समय $value सेव हुआ। पिछला समय: ${previous.isEmpty ? 'नहीं था' : previous}' : 'Alarm time $value saved. Previous: ${previous.isEmpty ? 'none' : previous}.')));
  }

  Future<void> _notes() async {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final controller = TextEditingController(text: _note);
    final saved = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(hi ? 'मेरे नोट्स' : 'My Notes'),
      content: TextField(controller: controller, autofocus: true, maxLines: 6,
        decoration: InputDecoration(hintText: hi ? 'अपना नोट लिखें…' : 'Write a note…')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(hi ? 'रद्द करें' : 'Cancel')),
        ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(hi ? 'सेव करें' : 'Save')),
      ],
    ));
    if (saved == true) {
      _note = controller.text;
      await _storage.write(key: 'seva_home_note_v1', value: _note);
      if (mounted) setState(() {});
    }
    controller.dispose();
  }
}
