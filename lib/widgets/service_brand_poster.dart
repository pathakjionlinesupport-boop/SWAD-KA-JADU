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
  'seva': ServiceBrand('SEVA SANGAM', 'हर सेवा, एक ही जगह', 'Every Service, One Destination', Icons.hub_rounded, Color(0xFF16815E), Color(0xFF123D32)),
  'food': ServiceBrand('Swad Ka Jadu', 'शुद्ध स्वाद, हर निवाले में', 'Pure Taste In Every Bite', Icons.restaurant_rounded, Color(0xFFB46A24), Color(0xFF63310F)),
  'ghar': ServiceBrand('Ghar Seva', 'भरोसे के कारीगर, आपके द्वार', 'Trusted Experts At Your Door', Icons.home_repair_service_rounded, Color(0xFF16845B), Color(0xFF073A2B)),
  'sanskar': ServiceBrand('Sanskar Seva', 'हर संस्कार, सही विधि के साथ', 'Every Ritual, Done The Right Way', Icons.temple_hindu_rounded, Color(0xFFD19A32), Color(0xFF56300A)),
  'vivah': ServiceBrand('Vivah Sangam', 'जहाँ रिश्ते दिल से बनते हैं', 'Where Hearts Find Their Match', Icons.favorite_rounded, Color(0xFFC94D70), Color(0xFF57182F)),
  'daawat': ServiceBrand('Daawat', 'आपका कार्यक्रम, हमारी शान', 'Your Celebration, Our Pride', Icons.room_service_rounded, Color(0xFFE06A35), Color(0xFF76240F)),
  'yatra': ServiceBrand('Haridwar Yatra', 'यात्रा आसान, दर्शन महान', 'Easy Journey, Divine Darshan', Icons.directions_car_filled_rounded, Color(0xFF3688C7), Color(0xFF102D59)),
  'rozgar': ServiceBrand('Rozgar Sangam', 'हुनर को मिले सही अवसर', 'Skills Meet Opportunity', Icons.work_rounded, Color(0xFF087E8B), Color(0xFF073B43)),
};

class ServiceAppIcon extends StatelessWidget {
  const ServiceAppIcon({super.key, required this.brand, this.size = 58});
  final String brand;
  final double size;

  @override
  Widget build(BuildContext context) {
    final item = serviceBrands[brand] ?? serviceBrands['food']!;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .10),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [item.color, item.dark]),
        borderRadius: BorderRadius.circular(size * .24),
        border: Border.all(color: AppTheme.gold.withOpacity(.85), width: 1),
        boxShadow: [BoxShadow(color: item.dark.withOpacity(.28), blurRadius: 13, offset: const Offset(0, 5))],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.12),
          borderRadius: BorderRadius.circular(size * .17),
          border: Border.all(color: Colors.white.withOpacity(.24)),
        ),
        child: Icon(item.icon, color: Colors.white, size: size * .57),
      ),
    );
  }
}

class ServiceBrandPoster extends StatelessWidget {
  const ServiceBrandPoster({super.key, required this.brand, this.compact = false, this.showBrandName = true});
  final String brand;
  final bool compact;
  final bool showBrandName;

  @override
  Widget build(BuildContext context) {
    final item = serviceBrands[brand] ?? serviceBrands['food']!;
    final english = Localizations.localeOf(context).languageCode == 'en';
    final width = MediaQuery.sizeOf(context).width;
    final tight = compact || width < 360;
    return Semantics(
      label: '${item.name}. ${english ? item.english : item.hindi}',
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: compact ? 10 : 16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [item.dark, item.color, Color.lerp(item.dark, AppTheme.forest, .35)!]),
          borderRadius: BorderRadius.circular(compact ? 21 : 25),
          border: Border.all(color: AppTheme.gold.withOpacity(.88), width: 1.2),
          boxShadow: [BoxShadow(color: item.dark.withOpacity(.24), blurRadius: 19, offset: const Offset(0, 7))],
        ),
        child: Stack(children: [
          Positioned(right: -34, top: -50, child: Container(
            width: tight ? 150 : 190, height: tight ? 150 : 190,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(.10), width: 18)),
          )),
          Positioned(right: 22, bottom: -38, child: Icon(item.icon, size: tight ? 112 : 142, color: Colors.white.withOpacity(.075))),
          Padding(
            padding: EdgeInsets.fromLTRB(tight ? 14 : 20, tight ? 15 : 20, tight ? 14 : 20, tight ? 15 : 20),
            child: Row(children: [
              Container(
                width: tight ? 58 : 72, height: tight ? 58 : 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFFFE7A5)]),
                  borderRadius: BorderRadius.circular(tight ? 18 : 22),
                  border: Border.all(color: Colors.white.withOpacity(.8), width: 1.3),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 12, offset: const Offset(0, 5))],
                ),
                child: Icon(item.icon, color: item.dark, size: tight ? 34 : 42),
              ),
              SizedBox(width: tight ? 13 : 17),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                if (showBrandName) Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: const Color(0xFFFFE2A0), fontSize: tight ? 17 : 21, fontWeight: FontWeight.w900, letterSpacing: .2)),
                if (showBrandName) SizedBox(height: 5),
                Text(english ? item.english : item.hindi, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: tight ? 14 : 16, fontWeight: FontWeight.w800, height: 1.3)),
                SizedBox(height: 8),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.verified_rounded, color: const Color(0xFFFFE2A0), size: 14),
                  SizedBox(width: 5),
                  Flexible(child: Text(english ? 'A SEVA SANGAM SERVICE' : 'सेवा संगम की सेवा', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withOpacity(.88), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .45))),
                ]),
              ])),
            ]),
          ),
        ]),
      ),
    );
  }
}
