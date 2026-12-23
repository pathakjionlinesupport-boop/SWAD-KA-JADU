import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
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
              SizedBox(
                height: 130,
                width: double.infinity,
                child: Image.asset(service.image, fit: BoxFit.contain, gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => Container(color: AppTheme.adaptiveSurfaceColor,
                    child: Icon(service.icon, size: 48, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
                ),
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
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 26),
      children: _content(context),
    );
  }

  List<Widget> _content(BuildContext context) => [
        Container(
          height: 248,
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: Theme.of(context).brightness == Brightness.dark
                ? [Colors.black, Colors.black, Colors.black]
                : [AppTheme.forest, AppTheme.emerald, AppTheme.forest]),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: AppTheme.gold.withOpacity(.8), width: 1.2),
            boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.16), blurRadius: 18, offset: Offset(0, 8))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/22_main_services.jpg',
            width: double.infinity,
            height: 248,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => Container(
              color: AppTheme.forest,
              alignment: Alignment.center,
              child: Icon(Icons.room_service_rounded, color: AppTheme.gold, size: 52),
            ),
          ),
        ),
        SizedBox(height: 19),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: Theme.of(context).brightness == Brightness.dark
                  ? [const Color(0xFF202820), const Color(0xFF303B2E)]
                  : [const Color(0xFFFFF6DD), const Color(0xFFFFE9B8)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withOpacity(.85), width: 1.2),
          ),
          child: Row(
            children: [
              Icon(Icons.workspace_premium_rounded, color: AppTheme.gold, size: 30),
              SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text('हमारी विशेष सेवाएँ', textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 21, fontWeight: FontWeight.w900)),
                    SizedBox(height: 3),
                    Text('अपनी जरूरत के अनुसार विकल्प चुनें', textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              SizedBox(width: 11),
              Icon(Icons.stars_rounded, color: AppTheme.gold, size: 30),
            ],
          ),
        ),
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
