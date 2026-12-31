import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ServiceBrand {
  const ServiceBrand(this.name, this.hindi, this.english, this.icon, this.artwork, this.color, this.dark);
  final String name;
  final String hindi;
  final String english;
  final IconData icon;
  final IconData artwork;
  final Color color;
  final Color dark;
}

const Map<String, ServiceBrand> serviceBrands = {
  'food': ServiceBrand('Swad Ka Jadu', 'शुद्ध शाकाहारी स्वाद', 'Pure vegetarian dining', Icons.restaurant_rounded, Icons.ramen_dining_rounded, Color(0xFFB46A24), Color(0xFF63310F)),
  'ghar': ServiceBrand('Ghar Seva', 'भरोसेमंद घर की सेवाएँ', 'Trusted home services', Icons.home_rounded, Icons.handyman_rounded, Color(0xFF16845B), Color(0xFF073A2B)),
  'sanskar': ServiceBrand('Sanskar Seva', 'हर संस्कार, सही विधि से', 'Traditions, beautifully cared for', Icons.temple_hindu_rounded, Icons.local_florist_rounded, Color(0xFFD19A32), Color(0xFF56300A)),
  'vivah': ServiceBrand('Vivah Sangam', 'रिश्तों की नई शुरुआत', 'Where meaningful bonds begin', Icons.favorite_rounded, Icons.diversity_3_rounded, Color(0xFFC94D70), Color(0xFF57182F)),
  'daawat': ServiceBrand('Daawat', 'यादगार आयोजनों का स्वाद', 'Food for memorable occasions', Icons.room_service_rounded, Icons.dinner_dining_rounded, Color(0xFFE06A35), Color(0xFF76240F)),
  'yatra': ServiceBrand('Haridwar Yatra', 'सुकून भरी पावन यात्रा', 'A smoother sacred journey', Icons.directions_car_filled_rounded, Icons.temple_buddhist_rounded, Color(0xFF3688C7), Color(0xFF102D59)),
  'rozgar': ServiceBrand('Rozgar Sangam', 'हुनर से अवसर तक', 'Turning skills into opportunity', Icons.work_rounded, Icons.work_history_rounded, Color(0xFF087E8B), Color(0xFF073B43)),
  'government': ServiceBrand('Government Schemes', 'योजनाएँ और रोजगार के अवसर', 'Public schemes and career opportunities', Icons.account_balance_rounded, Icons.account_balance_rounded, Color(0xFFB38A32), Color(0xFF49360E)),
};

const ServiceBrand _genericServiceBrand = ServiceBrand('Seva Sangam', 'सेवा का भरोसा', 'Trusted service support', Icons.volunteer_activism_rounded, Icons.handshake_rounded, Color(0xFF16845B), Color(0xFF073A2B));

class ServiceAppIcon extends StatelessWidget {
  const ServiceAppIcon({super.key, required this.brand, this.size = 58});
  final String brand;
  final double size;

  @override
  Widget build(BuildContext context) {
    final item = serviceBrands[brand] ?? _genericServiceBrand;
    return Container(
      width: size, height: size,
      padding: EdgeInsets.all(size * .10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF176347), Color(0xFF062D22)]),
        borderRadius: BorderRadius.circular(size * .24),
        border: Border.all(color: AppTheme.gold.withOpacity(.85), width: 1),
        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 13, offset: Offset(0, 5))],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.gold.withOpacity(.13),
          borderRadius: BorderRadius.circular(size * .17),
          border: Border.all(color: AppTheme.gold.withOpacity(.35)),
        ),
        child: Icon(item.icon, color: AppTheme.gold, size: size * .57),
      ),
    );
  }
}


class RozgarJobPosterSlider extends StatefulWidget {
  const RozgarJobPosterSlider({super.key});
  @override
  State<RozgarJobPosterSlider> createState() => _RozgarJobPosterSliderState();
}

class _RozgarJobPosterSliderState extends State<RozgarJobPosterSlider> {
  final PageController _controller = PageController(viewportFraction: .92);
  int _page = 0;
  static const _slides = <({String asset, String titleHi, String subtitleHi, String titleEn, String subtitleEn, IconData icon})>[
    (asset: 'assets/images/services/rozgar_job_slider_01.jpg', titleHi: 'नौकरी के नए अवसर', subtitleHi: 'योग्यता के अनुसार काम खोजें।', titleEn: 'New job opportunities', subtitleEn: 'Find work that matches your qualifications.', icon: Icons.work_outline_rounded),
    (asset: 'assets/images/services/rozgar_job_slider_02.jpg', titleHi: 'सरकारी और निजी भर्ती', subtitleHi: 'आवेदन से पहले आधिकारिक सूचना जाँचें।', titleEn: 'Government and private recruitment', subtitleEn: 'Check the official notice before applying.', icon: Icons.account_balance_rounded),
    (asset: 'assets/images/services/rozgar_job_slider_03.jpg', titleHi: 'कारीगर और स्थानीय काम', subtitleHi: 'अपना हुनर दर्ज करें और अवसर पाएँ।', titleEn: 'Skilled trades and local work', subtitleEn: 'Register your skills to find local opportunities.', icon: Icons.engineering_rounded),
  ];

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Column(children: [
    SizedBox(height: 142, child: PageView.builder(
      controller: _controller,
      itemCount: _slides.length,
      onPageChanged: (value) => setState(() => _page = value),
      itemBuilder: (context, index) {
        final item = _slides[index];
        final english = Localizations.localeOf(context).languageCode == 'en';
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(fit: StackFit.expand, children: [
              Image.asset(item.asset, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: const BoxDecoration(gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF0B4935), Color(0xFF073126), Color(0xFF08243C)])),
                  child: Center(child: Icon(item.icon, size: 64, color: const Color(0xFFFFD978).withOpacity(.35))),
                )),
              Container(decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.centerLeft, end: Alignment.centerRight,
                colors: [const Color(0xFF06271D).withOpacity(.92), const Color(0xFF06271D).withOpacity(.18)]))),
              Padding(padding: const EdgeInsets.all(16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(english ? 'ROZGAR SANGAM' : 'रोजगार संगम', style: const TextStyle(color: Color(0xFFFFD978), fontSize: 10, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(english ? item.titleEn : item.titleHi, style: const TextStyle(color: Color(0xFFFFD978), fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  Text(english ? item.subtitleEn : item.subtitleHi, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              )),
            ]),
          ),
        );
      },
    )),
    const SizedBox(height: 7),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(_slides.length, (index) =>
      AnimatedContainer(duration: const Duration(milliseconds: 180), margin: const EdgeInsets.symmetric(horizontal: 3),
        width: _page == index ? 18 : 6, height: 6,
        decoration: BoxDecoration(color: _page == index ? AppTheme.gold : AppTheme.muted.withOpacity(.5),
          borderRadius: BorderRadius.circular(8))))),
  ]);
}

class ServiceBrandPoster extends StatelessWidget {
  const ServiceBrandPoster({super.key, required this.brand, this.compact = false, this.showBrandName = true, this.titleOverride});
  final String brand;
  final bool compact;
  final bool showBrandName;
  final String? titleOverride;

  @override
  Widget build(BuildContext context) {
    final item = serviceBrands[brand] ?? serviceBrands['food']!;
    final english = Localizations.localeOf(context).languageCode == 'en';
    const hindiNames = <String, String>{
      'food': 'स्वाद का जादू',
      'ghar': 'घर सेवा',
      'sanskar': 'संस्कार सेवा',
      'vivah': 'विवाह संगम',
      'daawat': 'दावत',
      'yatra': 'हरिद्वार यात्रा',
      'rozgar': 'रोज़गार संगम',
      'government': 'सरकारी योजनाएँ',
    };
    final displayName = titleOverride ?? (english ? item.name : (hindiNames[brand] ?? item.hindi));
    final String? imageAsset = switch (brand) {
      'food' => 'assets/images/15_thali_meals.jpg',
      'ghar' => 'assets/images/services/ghar_seva_hero.jpg',
      'sanskar' => 'assets/images/services/sanskar_seva_hero.jpg',
      'vivah' => 'assets/images/services/vivah_sangam_hero.jpg',
      'daawat' => 'assets/images/21_event_catering.jpg',
      'yatra' => 'assets/images/services/haridwar_yatra_hero.jpg',
      'rozgar' => 'assets/images/services/rozgar_sangam_hero.jpg',
      'government' => 'assets/images/services/sarkari_yojana_hero.jpg',
      _ => null,
    };
    final tight = compact || MediaQuery.sizeOf(context).width < 360;
    final gold = const Color(0xFFFFD978);
    return Semantics(
      label: '${displayName}. ${english ? item.english : item.hindi}',
      child: Container(
        width: double.infinity,
        height: tight ? 88 : 122,
        margin: EdgeInsets.only(bottom: compact ? 5 : 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF0A4935), Color(0xFF0B3024), Color(0xFF061F18)]),
          borderRadius: BorderRadius.circular(compact ? 18 : 24),
          border: Border.all(color: gold.withOpacity(.88), width: 1.2),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 15, offset: Offset(0, 6))],
        ),
        child: Stack(children: [
          if (imageAsset != null)
            Positioned.fill(child: Image.asset(imageAsset, fit: BoxFit.cover,
              color: Colors.black.withOpacity(.34), colorBlendMode: BlendMode.darken,
              errorBuilder: (_, __, ___) => const SizedBox.shrink())),
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight,
              colors: [const Color(0xFF06271D).withOpacity(.88), const Color(0xFF06271D).withOpacity(.48)]),
          ))),
          Positioned(right: -28, top: -45, child: Container(
            width: tight ? 132 : 180, height: tight ? 132 : 180,
            decoration: BoxDecoration(shape: BoxShape.circle,
              border: Border.all(color: gold.withOpacity(.10), width: 15)),
          )),
          Positioned(right: 14, bottom: tight ? -24 : -36, child: Icon(item.artwork,
            size: tight ? 108 : 150, color: gold.withOpacity(.16))),
          Positioned(right: tight ? 50 : 76, bottom: tight ? -18 : -25,
            child: Icon(item.artwork, size: tight ? 62 : 88, color: Colors.white.withOpacity(.10))),
          Padding(
            padding: EdgeInsets.fromLTRB(tight ? 12 : 18, tight ? 10 : 17, tight ? 12 : 18, tight ? 10 : 17),
            child: Row(children: [
              Container(
                width: tight ? 54 : 70, height: tight ? 54 : 70,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFFFFF7D9), Color(0xFFFFD978)]),
                  borderRadius: BorderRadius.circular(tight ? 16 : 21),
                  border: Border.all(color: Colors.white.withOpacity(.8), width: 1.2),
                  boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: Icon(item.icon, color: const Color(0xFF0B4935), size: tight ? 31 : 40),
              ),
              SizedBox(width: tight ? 12 : 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                if (showBrandName) Text(displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: gold, fontSize: tight ? 15 : 20, fontWeight: FontWeight.w900)),
                if (showBrandName) SizedBox(height: 4),
                Text(english ? item.english : item.hindi, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: tight ? 12 : 15,
                    fontWeight: FontWeight.w800, height: 1.2)),
              ])),
              const SizedBox(width: 54),
            ]),
          ),
        ]),
      ),
    );
  }
}
