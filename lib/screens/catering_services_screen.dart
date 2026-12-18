import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'customer_extra_screens.dart';
import 'customer_flow.dart';
import 'catering_booking_screen.dart';

class CateringServicesScreen extends StatelessWidget {
  const CateringServicesScreen({super.key});

  static const _services = <({String title, String detail, IconData icon})>[
    (title: 'टिफिन सर्विस', detail: 'रोज़ाना घर, ऑफिस और यात्रियों के लिए भोजन।', icon: Icons.lunch_dining_rounded),
    (title: 'बल्क ऑर्डर', detail: 'समूह, संस्थान और बड़े ऑर्डर के लिए भोजन व्यवस्था।', icon: Icons.groups_rounded),
    (title: 'कस्टमाइज्ड थाली', detail: 'अपनी पसंद की सब्ज़ी, दाल, रोटी, चावल और साथ चुनें।', icon: Icons.dinner_dining_rounded),
    (title: 'कस्टमाइज्ड नाश्ता', detail: 'मीटिंग, कार्यक्रम या समूह के लिए मनपसंद नाश्ता।', icon: Icons.free_breakfast_rounded),
    (title: 'भंडारा और लंगर सेवा', detail: 'धार्मिक आयोजन, प्रसाद और सामूहिक भोजन।', icon: Icons.volunteer_activism_rounded),
    (title: 'कार्यक्रम कैटरिंग', detail: 'शादी, पार्टी, कथा और अन्य आयोजनों की भोजन सेवा।', icon: Icons.celebration_rounded),
  ];

  void _openRequest(BuildContext context, String service) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CateringBookingScreen(serviceType: service),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('कैटरिंग और टिफिन सेवाएँ')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AppTheme.gold.withOpacity(.65)),
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('स्वाद का जादू', style: TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1)),
            SizedBox(height: 6),
            Text('आपकी जरूरत, हमारी भोजन सेवा', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
            SizedBox(height: 5),
            Text('नीचे अपनी सेवा चुनें। अगली स्क्रीन पर उसी सेवा का अनुरोध भरें।',
              style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
          ]),
        ),
        const SizedBox(height: 12),
        ..._services.map((service) => Column(children: [
          InkWell(
            onTap: () => _openRequest(context, service.title),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 4),
              child: Row(children: [
                Icon(service.icon, color: AppTheme.emerald, size: 29),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(service.title, style: const TextStyle(color: AppTheme.forest, fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(service.detail, style: const TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.35)),
                ])),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.gold, size: 25),
              ]),
            ),
          ),
          const Divider(height: 1),
        ])),
      ],
    ),
    bottomNavigationBar: CustomerBottomNavigationBar(
      selectedIndex: 3,
      onDestinationSelected: (index) {
        if (index == 3) return;
        if (index == 0) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          return;
        }
        final Widget page = index == 1 ? const CustomerMenuScreen()
          : index == 2 ? const CustomerOrdersScreen() : const CartScreen();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
      },
    ),
  );
}
