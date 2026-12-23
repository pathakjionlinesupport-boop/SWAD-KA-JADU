import 'package:flutter/material.dart';
import '../utils/service_localization.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'customer_extra_screens.dart';
import 'customer_flow.dart';
import 'catering_booking_screen.dart';
import 'special_services_screen.dart';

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

  Widget _serviceCard(BuildContext context, int index, {required double posterHeight}) {
    final service = _services[index];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface = isDark ? const Color(0xFF171B17) : const Color(0xFFFFFCF4);
    return Material(
      color: cardSurface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openRequest(context, service.title),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.gold, width: 1.35),
            boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.09), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          padding: const EdgeInsets.all(7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: posterHeight,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF242820) : const Color(0xFFFFF8E8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.gold, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  service.image,
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => Center(
                    child: Icon(service.icon, size: 46, color: AppTheme.adaptiveTextColor(AppTheme.emerald)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(7, 10, 5, 7),
                child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(serviceText(context, service.title), maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: isDark ? Colors.white : AppTheme.forest, fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(serviceText(context, service.detail), maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: isDark ? Colors.white70 : AppTheme.muted, fontSize: 14, height: 1.4)),
                  ])),
                  const SizedBox(width: 7),
                  Icon(Icons.arrow_forward_rounded, color: isDark ? AppTheme.gold : AppTheme.emerald, size: 20),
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
      appBar: AppBar(title: Text(serviceText(context, 'कैटरिंग और टिफिन सेवाएँ'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
        children: _content(context),
      ),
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
          width: double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF171B17) : const Color(0xFFFFFCF4),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.gold, width: 1.6),
            boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.12), blurRadius: 15, offset: const Offset(0, 5))],
          ),
          padding: const EdgeInsets.all(5),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 1.55,
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF242820) : const Color(0xFFFFF8E8),
                  border: Border.all(color: AppTheme.gold, width: 1.1),
                ),
                child: Image.asset(
                  'assets/images/22_main_services.jpg',
                  width: double.infinity,
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => Center(
                    child: Icon(Icons.room_service_rounded, color: AppTheme.gold, size: 52),
                  ),
                ),
              ),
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
                    Text(serviceText(context, 'हमारी विशेष सेवाएँ'), textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 21, fontWeight: FontWeight.w900)),
                    SizedBox(height: 3),
                    Text(serviceText(context, 'अपनी जरूरत के अनुसार विकल्प चुनें'), textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 14, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              SizedBox(width: 11),
              Icon(Icons.stars_rounded, color: AppTheme.gold, size: 30),
            ],
          ),
        ),
        SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 620;
            final columns = wide ? 2 : 1;
            final posterHeight = wide ? 190.0 : (constraints.maxWidth * .58).clamp(175.0, 245.0).toDouble();
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _services.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                mainAxisExtent: posterHeight + 112,
              ),
              itemBuilder: (context, index) => _serviceCard(context, index, posterHeight: posterHeight),
            );
          },
        ),
        SizedBox(height: 22),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: Theme.of(context).brightness == Brightness.dark
              ? [const Color(0xFF202820), const Color(0xFF303B2E)]
              : [const Color(0xFFFFF6DD), const Color(0xFFFFE9B8)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold, width: 1.3),
          ),
          child: Column(children: [
            Text(serviceText(context, 'पंडित • कारीगर • विवाह परिचय'), textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(serviceText(context, 'काम करवाएँ, काम पाएँ और निजी विवाह परिचय दर्ज करें'),
              textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 12),
        _specialServiceTile(context, Icons.temple_hindu_rounded, 'पंडित / पुरोहित बुकिंग',
          'शादी-विवाह, मुंडन, पूजा, हवन, कथा और सभी संस्कार', const PanditBookingScreen()),
        _specialServiceTile(context, Icons.construction_rounded, 'काम करवाने के लिए बुकिंग',
          'फर्नीचर, बढ़ई, राजमिस्त्री, मजदूर, पेंटर, बिजली, प्लंबर सहित सभी कारीगर', const SpecialServicesScreen()),
        _specialServiceTile(context, Icons.engineering_rounded, 'काम पाने के लिए पंजीकरण',
          'हुनरमंद व्यक्ति अपना प्रोफाइल दर्ज करके काम के अवसर प्राप्त करें', const SpecialServicesScreen()),
        _specialServiceTile(context, Icons.favorite_rounded, 'विवाह परिचय सेवा',
          'केवल वर-वधू का निजी परिचय पंजीकरण; काम या बुकिंग सेवाएँ इसमें नहीं हैं', const MarriageIntroductionScreen()),
        SizedBox(height: 17),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF000000), borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withOpacity(.7))),
          child: Row(children: [
            Icon(Icons.support_agent_rounded, color: AppTheme.gold, size: 29),
            SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(serviceText(context, 'आपका आयोजन, हमारी जिम्मेदारी'), style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
              SizedBox(height: 3),
              Text(serviceText(context, 'अनुरोध भेजें। मेन्यू, उपलब्धता और कीमत पर आपसे बात करके पुष्टि की जाएगी।'),
                style: TextStyle(color: Colors.white.withOpacity(.86), fontSize: 12, height: 1.4)),
            ])),
          ]),
        ),
      ];

  Widget _specialServiceTile(BuildContext context, IconData icon, String title, String detail, Widget destination) =>
      Card(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: AppTheme.gold, width: 1),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFFFF1CE),
            child: Icon(icon, color: AppTheme.forest),
          ),
          title: Text(serviceText(context, title), style: const TextStyle(fontWeight: FontWeight.w900)),
          subtitle: Padding(padding: const EdgeInsets.only(top: 3), child: Text(serviceText(context, detail))),
          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => destination),
          ),
        ),
      );

  Widget _navigation(BuildContext context) => CustomerBottomNavigationBar(
      selectedIndex: 4,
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
