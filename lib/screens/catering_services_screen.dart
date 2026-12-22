import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_identity.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'customer_extra_screens.dart';
import 'customer_flow.dart';
import 'catering_booking_screen.dart';

class CateringServicesScreen extends StatelessWidget {
  CateringServicesScreen({super.key, this.embedded = false});
  final bool embedded;

  static const _services = <({String title, String detail, String image, String tag, IconData icon})>[
    (title: 'टिफिन सर्विस', detail: 'घर जैसा स्वाद, हर दिन की थाली में।', image: 'assets/images/16_tiffin_service.jpg', tag: 'रोज़ाना भोजन', icon: Icons.lunch_dining_rounded),
    (title: 'बल्क ऑर्डर', detail: 'बड़े समूह की भूख के लिए स्वाद का इंतज़ाम।', image: 'assets/images/17_bulk_order.jpg', tag: 'समूह सेवा', icon: Icons.groups_rounded),
    (title: 'कस्टमाइज्ड थाली', detail: 'अपनी पसंद की थाली, अपने स्वाद का आनंद।', image: 'assets/images/18_custom_thali.jpg', tag: 'अपनी पसंद', icon: Icons.dinner_dining_rounded),
    (title: 'कस्टमाइज्ड नाश्ता', detail: 'हर मुलाकात की शुरुआत स्वादिष्ट नाश्ते से।', image: 'assets/images/19_custom_breakfast.jpg', tag: 'सुबह की दावत', icon: Icons.free_breakfast_rounded),
    (title: 'भंडारा और लंगर सेवा', detail: 'श्रद्धा से परोसा भोजन, सेवा का सच्चा आनंद।', image: 'assets/images/20_bhandara_langar.jpg', tag: 'सेवा और श्रद्धा', icon: Icons.volunteer_activism_rounded),
    (title: 'कार्यक्रम कैटरिंग', detail: 'आपके खास आयोजन में स्वाद की यादगार खुशबू।', image: 'assets/images/21_event_catering.jpg', tag: 'खास आयोजन', icon: Icons.celebration_rounded),
  ];

  void _openRequest(BuildContext context, String service) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CateringBookingScreen(serviceType: service),
    ));
  }

  Widget _serviceCard(BuildContext context, int index) {
    final service = _services[index];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface = isDark ? Colors.black : Colors.white;
    return Material(
      color: cardSurface,
      borderRadius: BorderRadius.circular(19),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openRequest(context, service.title),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            color: cardSurface,
            border: Border.all(color: isDark ? const Color(0xFF424242) : AppTheme.gold.withOpacity(.35)),
            boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.055), blurRadius: 13, offset: Offset(0, 5))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: Image.asset(service.image, fit: BoxFit.cover, gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => Container(color: AppTheme.adaptiveSurfaceColor,
                        child: Icon(service.icon, size: 48, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
                    ),
                  ),
                  Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Colors.black.withOpacity(.02), Colors.black.withOpacity(.48)])))),
                  Positioned(left: 10, top: 10, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: isDark ? Colors.black : AppTheme.forest.withOpacity(.92), borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: AppTheme.gold.withOpacity(.8))),
                    child: Text(service.tag, style: TextStyle(color: AppTheme.gold, fontSize: 11.5, fontWeight: FontWeight.w900)),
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
                      style: TextStyle(color: isDark ? Colors.white : AppTheme.forest, fontSize: 16, fontWeight: FontWeight.w900)),
                    SizedBox(height: 4),
                    Text(service.detail, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: isDark ? Colors.white70 : AppTheme.muted, fontSize: 12, height: 1.4)),
                  ])),
                  SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black : Colors.white,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.arrow_forward_rounded,
                      color: isDark ? Colors.white : AppTheme.emerald, size: 18),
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
  Widget build(BuildContext context) {
    if (!embedded) return Scaffold(
      appBar: AppBar(title: Text('कैटरिंग और टिफिन सेवाएँ')),
      body: SizedBox.shrink(),
      bottomNavigationBar: _navigation(context),
    );
    return ListView(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
      children: _content(context),
    );
  }

  List<Widget> _content(BuildContext context) => [
        Container(
          height: 214,
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: Theme.of(context).brightness == Brightness.dark
                ? [Colors.black, Colors.black, Colors.black]
                : [AppTheme.forest, AppTheme.emerald, AppTheme.forest]),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: AppTheme.gold.withOpacity(.8), width: 1.2),
            boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.16), blurRadius: 18, offset: Offset(0, 8))],
          ),
          child: Stack(children: [
            Positioned.fill(child: Opacity(opacity: .20, child: Image.asset('assets/images/22_main_services.jpg', fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => const SizedBox.shrink()))),
            Positioned(right: -18, top: -26, child: Icon(Icons.restaurant_rounded, size: 170, color: Colors.white.withOpacity(.055))),
            Positioned(right: 16, bottom: 13, child: Icon(Icons.soup_kitchen_rounded, size: 76, color: AppTheme.gold.withOpacity(.16))),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 15),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: AppTheme.gold.withOpacity(.16), shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.gold.withOpacity(.65))),
                    child: BrandEmblem(size: 34)),
                  SizedBox(width: 8),
                  BrandWordmark(compact: true),
                ]),
                Spacer(),
                Text('हर आयोजन में\nस्वाद का शाही अंदाज़', style: TextStyle(color: Colors.white, fontSize: 24, height: 1.16, fontWeight: FontWeight.w900)),
                SizedBox(height: 7),
                Text('ताज़ा भोजन • मनपसंद मेन्यू • आपकी जरूरत के अनुसार सेवा',
                  style: TextStyle(color: Colors.white.withOpacity(.88), fontSize: 11.5, height: 1.4)),
                SizedBox(height: 12),
                Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(30)),
                  child: Text('अपनी सेवा चुनें  →', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 11, fontWeight: FontWeight.w900))),
              ]),
            ),
          ]),
        ),
        SizedBox(height: 19),
        Row(children: [
          Container(width: 4, height: 27, decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(4))),
          SizedBox(width: 9),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('हमारी विशेष सेवाएँ', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 18, fontWeight: FontWeight.w900)),
            Text('अपनी जरूरत के अनुसार विकल्प चुनें', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11.5)),
          ])),
          Icon(Icons.stars_rounded, color: AppTheme.gold, size: 22),
        ]),
        SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: _services.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, crossAxisSpacing: 11, mainAxisSpacing: 12, mainAxisExtent: 250,
          ),
          itemBuilder: (context, index) => _serviceCard(context, index),
        ),
        SizedBox(height: 17),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF000000), borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withOpacity(.7))),
          child: Row(children: [
            Icon(Icons.support_agent_rounded, color: AppTheme.gold, size: 29),
            SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('आपका आयोजन, हमारी जिम्मेदारी', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
              SizedBox(height: 3),
              Text('अनुरोध भेजें। मेन्यू, उपलब्धता और कीमत पर आपसे बात करके पुष्टि की जाएगी।',
                style: TextStyle(color: Colors.white.withOpacity(.86), fontSize: 12, height: 1.4)),
            ])),
          ]),
        ),
      ];

  Widget _navigation(BuildContext context) => CustomerBottomNavigationBar(
      selectedIndex: 3,
      onDestinationSelected: (index) {
        if (index == 3) return;
        if (index == 0) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          return;
        }
        final Widget page = index == 1 ? CustomerMenuScreen()
          : index == 2 ? CustomerOrdersScreen() : CartScreen();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
      },
    );
}
