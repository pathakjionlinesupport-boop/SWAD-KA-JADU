import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.forest, AppTheme.emerald]),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.18), blurRadius: 18, offset: const Offset(0, 7))],
      ),
      child: Row(children: [
        Container(height: 50, width: 50, decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.35))), child: const Icon(Icons.restaurant_menu_rounded, color: AppTheme.forest, size: 29)),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('SWAD KA JADU', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 1.15)),
          const SizedBox(height: 5),
          Text(hi ? 'हर जुबान पर करें काबू' : 'A taste to win every heart', style: const TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w600)),
        ])),
        Container(height: 40, width: 40, decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: 22)),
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
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.forest, Color(0xFF28694D)]),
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
