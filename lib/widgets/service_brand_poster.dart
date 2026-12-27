import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ServiceBrand {
  const ServiceBrand(this.name, this.hindi, this.english, this.icon, this.color, this.dark);
  final String name;
  final String hindi;
  final String english;
  final IconData icon;
  final Color color;
  final Color dark;
}

const Map<String, ServiceBrand> serviceBrands = {
  'food': ServiceBrand('Swad Ka Jadu', 'स्वाद जो दिल को छू जाए', 'Taste That Touches The Heart', Icons.restaurant_menu_rounded, Color(0xFFC7442F), Color(0xFF76251F)),
  'ghar': ServiceBrand('Ghar Seva', 'भरोसे के कारीगर, आपके द्वार', 'Trusted Experts At Your Door', Icons.handyman_rounded, Color(0xFF16845B), Color(0xFF104B39)),
  'sanskar': ServiceBrand('Sanskar Seva', 'हर संस्कार, सही विधि के साथ', 'Every Ritual, Done The Right Way', Icons.temple_hindu_rounded, Color(0xFFB77919), Color(0xFF70450E)),
  'vivah': ServiceBrand('Vivah Sangam', 'जहाँ रिश्ते दिल से बनते हैं', 'Where Hearts Find Their Match', Icons.favorite_rounded, Color(0xFFB64A61), Color(0xFF702C40)),
  'daawat': ServiceBrand('Daawat', 'आपका कार्यक्रम, हमारी शान', 'Your Celebration, Our Pride', Icons.celebration_rounded, Color(0xFFB77919), Color(0xFF70450E)),
  'yatra': ServiceBrand('Haridwar Yatra', 'यात्रा आसान, दर्शन महान', 'Easy Journey, Divine Darshan', Icons.temple_buddhist_rounded, Color(0xFF2876A5), Color(0xFF173F60)),
  'rozgar': ServiceBrand('Rozgar Sangam', 'काम भी, काम करने वाले भी', 'Jobs And People, Connected', Icons.work_rounded, Color(0xFF536BC5), Color(0xFF293A7B)),
  'seva': ServiceBrand('SEVA SANGAM', 'हर सेवा, एक ही जगह', 'Every Service, One Destination', Icons.auto_awesome_rounded, AppTheme.forest, Color(0xFF09271F)),
};

class ServiceAppIcon extends StatelessWidget {
  const ServiceAppIcon({super.key, required this.brand, this.size = 58});
  final String brand;
  final double size;

  @override
  Widget build(BuildContext context) {
    final item = serviceBrands[brand] ?? serviceBrands['seva']!;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .13),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [item.color.withOpacity(.98), item.dark]),
        borderRadius: BorderRadius.circular(size * .27),
        border: Border.all(color: AppTheme.gold.withOpacity(.85), width: 1),
        boxShadow: [BoxShadow(color: item.dark.withOpacity(.2), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.13),
          borderRadius: BorderRadius.circular(size * .18),
          border: Border.all(color: Colors.white.withOpacity(.24)),
        ),
        child: Icon(item.icon, color: Colors.white, size: size * .48),
      ),
    );
  }
}

class ServiceBrandPoster extends StatelessWidget {
  const ServiceBrandPoster({super.key, required this.brand, this.compact = false});
  final String brand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final item = serviceBrands[brand] ?? serviceBrands['seva']!;
    final english = Localizations.localeOf(context).languageCode == 'en';
    return Semantics(
      label: '${item.name}. ${english ? item.english : item.hindi}',
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: compact ? 10 : 16),
        padding: EdgeInsets.all(compact ? 13 : 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [item.dark, item.color, Color.lerp(item.dark, Colors.black, .18)!]),
          borderRadius: BorderRadius.circular(compact ? 18 : 24),
          border: Border.all(color: AppTheme.gold.withOpacity(.9), width: 1.2),
          boxShadow: [BoxShadow(color: item.dark.withOpacity(.2), blurRadius: 18, offset: const Offset(0, 7))],
        ),
        child: Stack(children: [
          Positioned(right: -12, top: -20,
            child: Icon(item.icon, size: compact ? 100 : 138, color: Colors.white.withOpacity(.075))),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            ServiceAppIcon(brand: brand, size: compact ? 54 : 68),
            SizedBox(width: compact ? 12 : 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: const Color(0xFFFFD978), fontSize: compact ? 17 : 21,
                  fontWeight: FontWeight.w900, letterSpacing: .25)),
              SizedBox(height: 6),
              Text(english ? item.english : item.hindi,
                style: TextStyle(color: Colors.white, fontSize: compact ? 12 : 14,
                  fontWeight: FontWeight.w800, height: 1.35)),
              SizedBox(height: 6),
              Text('SEVA SANGAM', style: TextStyle(color: Colors.white.withOpacity(.76),
                fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.6)),
            ])),
          ]),
        ]),
      ),
    );
  }
}
