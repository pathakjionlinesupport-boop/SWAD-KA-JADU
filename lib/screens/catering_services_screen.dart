import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'customer_extra_screens.dart';
import 'customer_flow.dart';
import 'catering_booking_screen.dart';

class CateringServicesScreen extends StatelessWidget {
  const CateringServicesScreen({super.key});

  static const _services = <({String title, String detail, String image, String tag, IconData icon})>[
    (title: 'टिफिन सर्विस', detail: 'घर, ऑफिस और यात्रियों के लिए रोज़ाना ताज़ा भोजन।', image: 'assets/images/dishes/dish_01.jpg', tag: 'रोज़ाना भोजन', icon: Icons.lunch_dining_rounded),
    (title: 'बल्क ऑर्डर', detail: 'समूह, संस्थान और बड़े ऑर्डर के लिए व्यवस्थित भोजन।', image: 'assets/images/dishes/dish_08.jpg', tag: 'समूह सेवा', icon: Icons.groups_rounded),
    (title: 'कस्टमाइज्ड थाली', detail: 'अपनी पसंद की सब्ज़ी, दाल, रोटी, चावल और साथ चुनें।', image: 'assets/images/dishes/dish_14.jpg', tag: 'अपनी पसंद', icon: Icons.dinner_dining_rounded),
    (title: 'कस्टमाइज्ड नाश्ता', detail: 'मीटिंग, कार्यक्रम या समूह के लिए स्वादिष्ट नाश्ता।', image: 'assets/images/dishes/dish_20.jpg', tag: 'सुबह की दावत', icon: Icons.free_breakfast_rounded),
    (title: 'भंडारा और लंगर सेवा', detail: 'धार्मिक आयोजन, प्रसाद और सामूहिक भोजन की व्यवस्था।', image: 'assets/images/dishes/dish_27.jpg', tag: 'सेवा और श्रद्धा', icon: Icons.volunteer_activism_rounded),
    (title: 'कार्यक्रम कैटरिंग', detail: 'शादी, पार्टी, कथा और खास अवसरों के लिए कैटरिंग।', image: 'assets/images/dishes/dish_35.jpg', tag: 'खास आयोजन', icon: Icons.celebration_rounded),
  ];

  void _openRequest(BuildContext context, String service) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CateringBookingScreen(serviceType: service),
    ));
  }

  Widget _serviceCard(BuildContext context, int index) {
    final service = _services[index];
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openRequest(context, service.title),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: AppTheme.gold.withOpacity(.35)),
            boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.055), blurRadius: 13, offset: const Offset(0, 5))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 126,
                    width: double.infinity,
                    child: Image.asset(service.image, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: AppTheme.cream,
                        child: Icon(service.icon, size: 48, color: AppTheme.emerald))),
                  ),
                  Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Colors.black.withOpacity(.02), Colors.black.withOpacity(.48)])))),
                  Positioned(left: 10, top: 10, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: AppTheme.forest.withOpacity(.92), borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: AppTheme.gold.withOpacity(.8))),
                    child: Text(service.tag, style: const TextStyle(color: AppTheme.gold, fontSize: 10, fontWeight: FontWeight.w900)),
                  )),
                  Positioned(right: 10, bottom: 9, child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.95), shape: BoxShape.circle),
                    child: Icon(service.icon, color: AppTheme.forest, size: 19),
                  )),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 10, 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(service.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppTheme.forest, fontSize: 14, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(service.detail, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppTheme.muted, fontSize: 10.5, height: 1.35)),
                  ])),
                  const SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(11)),
                    child: const Icon(Icons.arrow_forward_rounded, color: AppTheme.emerald, size: 18),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFFFCF5),
    appBar: AppBar(
      title: const Text('कैटरिंग और टिफिन सेवाएँ'),
      centerTitle: false,
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
      children: [
        Container(
          height: 214,
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF123D2D), Color(0xFF087A54), Color(0xFF0C4936)]),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: AppTheme.gold.withOpacity(.8), width: 1.2),
            boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.16), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: Stack(children: [
            Positioned(right: -18, top: -26, child: Icon(Icons.restaurant_rounded, size: 170, color: Colors.white.withOpacity(.055))),
            Positioned(right: 16, bottom: 13, child: Icon(Icons.soup_kitchen_rounded, size: 76, color: AppTheme.gold.withOpacity(.16))),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 15),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: AppTheme.gold.withOpacity(.16), shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.gold.withOpacity(.65))),
                    child: const Icon(Icons.workspace_premium_rounded, color: AppTheme.gold, size: 19)),
                  const SizedBox(width: 8),
                  const Text('SWAD KA JADU  •  CATERING', style: TextStyle(color: AppTheme.gold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                ]),
                const Spacer(),
                const Text('हर आयोजन में\nस्वाद का शाही अंदाज़', style: TextStyle(color: Colors.white, fontSize: 23, height: 1.13, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                const Text('ताज़ा भोजन • मनपसंद मेन्यू • आपकी जरूरत के अनुसार सेवा',
                  style: TextStyle(color: Colors.white.withOpacity(.88), fontSize: 10.5, height: 1.35)),
                const SizedBox(height: 12),
                Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(30)),
                  child: const Text('अपनी सेवा चुनें  →', style: TextStyle(color: AppTheme.forest, fontSize: 11, fontWeight: FontWeight.w900))),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 19),
        Row(children: [
          Container(width: 4, height: 27, decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 9),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('हमारी विशेष सेवाएँ', style: TextStyle(color: AppTheme.forest, fontSize: 17, fontWeight: FontWeight.w900)),
            Text('अपनी जरूरत के अनुसार विकल्प चुनें', style: TextStyle(color: AppTheme.muted, fontSize: 10.5)),
          ])),
          const Icon(Icons.stars_rounded, color: AppTheme.gold, size: 22),
        ]),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _services.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, crossAxisSpacing: 11, mainAxisSpacing: 12, mainAxisExtent: 220,
          ),
          itemBuilder: (context, index) => _serviceCard(context, index),
        ),
        const SizedBox(height: 17),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withOpacity(.55))),
          child: const Row(children: [
            Icon(Icons.support_agent_rounded, color: AppTheme.emerald, size: 29),
            SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('आपका आयोजन, हमारी जिम्मेदारी', style: TextStyle(color: AppTheme.forest, fontSize: 12, fontWeight: FontWeight.w900)),
              SizedBox(height: 3),
              Text('अनुरोध भेजें। मेन्यू, उपलब्धता और कीमत पर आपसे बात करके पुष्टि की जाएगी।',
                style: TextStyle(color: AppTheme.muted, fontSize: 10.5, height: 1.35)),
            ])),
          ]),
        ),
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
