import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 16, 17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF241A29), AppTheme.forest, Color(0xFF9D493D)],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppTheme.gold.withOpacity(0.65), width: 1),
        boxShadow: [
          BoxShadow(color: AppTheme.forest.withOpacity(0.22), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Stack(children: [
        Positioned(right: -8, top: -22, child: Icon(Icons.restaurant_rounded, size: 112, color: Colors.white.withOpacity(0.055))),
        Positioned(right: 42, bottom: -25, child: Icon(Icons.spa_rounded, size: 76, color: AppTheme.gold.withOpacity(0.08))),
        Row(children: [
          Container(
            height: 58, width: 58,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFFE6A8), AppTheme.gold]),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: Colors.white.withOpacity(0.7), width: 1.2),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.16), blurRadius: 12, offset: const Offset(0, 5))],
            ),
            child: const Icon(Icons.ramen_dining_rounded, color: AppTheme.forest, size: 34),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SWAD KA JADU', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
            const SizedBox(height: 5),
            Text(hi ? 'हर जुबान पर करें काबू' : 'A taste to win every heart', style: const TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.13), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withOpacity(0.16))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: 12),
                const SizedBox(width: 5),
                Text(hi ? 'स्वाद, गुणवत्ता और प्यार' : 'FLAVOUR · QUALITY · LOVE', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.45)),
              ]),
            ),
          ])),
          const SizedBox(width: 4),
          const Icon(Icons.stars_rounded, color: AppTheme.gold, size: 25),
        ]),
      ]),
    );
  }
}

class FeaturedFoodCard extends StatelessWidget {
  const FeaturedFoodCard({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.forest, Color(0xFF9D493D)]),
        borderRadius: BorderRadius.circular(25), border: Border.all(color: AppTheme.gold.withOpacity(0.45), width: 1),
        boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.18), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Stack(children: [
        Positioned(right: -12, top: 8, child: Icon(Icons.ramen_dining_rounded, size: 116, color: Colors.white.withOpacity(0.09))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(30)), child: Text(hi ? '✦  खास आपके लिए' : '✦  MADE FOR YOU', style: const TextStyle(color: AppTheme.forest, fontSize: 12, fontWeight: FontWeight.w800))),
          const SizedBox(height: 17),
          Text(hi ? 'स्वाद का नया\nअनुभव!' : 'A new taste\nexperience!', style: const TextStyle(color: Colors.white, fontSize: 27, height: 1.15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 9),
          Text(hi ? 'हर निवाले में प्यार और लाजवाब स्वाद।' : 'Love and delightful flavour in every bite.', style: TextStyle(color: Colors.white.withOpacity(0.82), fontSize: 13)),
          const SizedBox(height: 18),
          Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8), decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.16), borderRadius: BorderRadius.circular(30), border: Border.all(color: AppTheme.gold.withOpacity(0.55))), child: Text(hi ? '✦  शुद्ध शाकाहारी स्वाद' : '✦  PURE VEGETARIAN FLAVOUR', style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800, fontSize: 12))),
        ]),
      ]),
    );
  }
}

class CategoryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const CategoryCard({super.key, required this.title, required this.subtitle, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.ivory,
    borderRadius: BorderRadius.circular(21),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(21),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.ivory, AppTheme.cream],
          ),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: AppTheme.gold.withOpacity(0.32)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.forest.withOpacity(0.07),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppTheme.forest, AppTheme.emerald],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.forest.withOpacity(0.16),
                        blurRadius: 9,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: AppTheme.gold, size: 26),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppTheme.emerald.withOpacity(0.65),
                  size: 19,
                ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.forest,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
