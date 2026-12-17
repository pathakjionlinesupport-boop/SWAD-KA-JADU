import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 25, 18, 25),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF064525), AppTheme.forest, Color(0xFF168447)],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppTheme.gold.withOpacity(0.65), width: 1),
        boxShadow: [
          BoxShadow(color: AppTheme.forest.withOpacity(0.22), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Stack(children: [
        Positioned(right: -8, top: -22, child: Icon(Icons.restaurant_rounded, size: 132, color: Colors.white.withOpacity(0.055))),
        Positioned(right: 42, bottom: -25, child: Icon(Icons.spa_rounded, size: 88, color: AppTheme.gold.withOpacity(0.08))),
        Row(children: [
          Container(
            height: 68, width: 68,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFFE6A8), AppTheme.gold]),
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: Colors.white.withOpacity(0.7), width: 1.2),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.16), blurRadius: 12, offset: const Offset(0, 5))],
            ),
            child: const Icon(Icons.temple_hindu_rounded, color: AppTheme.forest, size: 40),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SWAD KA JADU', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: 1.15)),
            const SizedBox(height: 5),
            Text(hi ? 'हरिद्वार की पावन नगरी से' : 'A sacred welcome from Haridwar', style: const TextStyle(color: AppTheme.gold, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.13), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withOpacity(0.16))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: 12),
                const SizedBox(width: 5),
                Text(hi ? 'केवल शुद्ध शाकाहारी भोजन' : 'PURE VEGETARIAN FOOD', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.45)),
              ]),
            ),
          ])),
          const SizedBox(width: 4),
          const Icon(Icons.eco_rounded, color: AppTheme.gold, size: 25),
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
      width: double.infinity,
      height: 224,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF064525), Color(0xFF08743B), Color(0xFF168447)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.gold.withOpacity(.72), width: 1),
        boxShadow: [
          BoxShadow(color: const Color(0xFF07552E).withOpacity(.20), blurRadius: 22, offset: const Offset(0, 10)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -54,
            top: -66,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(.09), width: 22),
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: -26,
            child: Container(
              width: 168,
              height: 168,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.gold.withOpacity(.10),
                border: Border.all(color: AppTheme.gold.withOpacity(.28), width: 1.5),
              ),
              child: Center(
                child: Container(
                  width: 116,
                  height: 116,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [const Color(0xFFFFF5E7), AppTheme.gold.withOpacity(.88)],
                    ),
                    border: Border.all(color: Colors.white.withOpacity(.85), width: 5),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 18, offset: const Offset(0, 8))],
                  ),
                  child: const Icon(Icons.ramen_dining_rounded, color: Color(0xFF704039), size: 66),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 19, 18, 18),
            child: SizedBox(
              width: MediaQuery.of(context).size.width * .57,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.gold,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      hi ? '✦  स्वाद का खास अनुभव' : '✦  THE SIGNATURE TASTE',
                      style: const TextStyle(color: Color(0xFF07552E), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .35),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    hi ? 'हर निवाले में\nकुछ खास!' : 'A little magic\nin every bite.',
                    style: const TextStyle(color: Colors.white, fontSize: 27, height: 1.12, fontWeight: FontWeight.w900, letterSpacing: -.4),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hi ? 'प्यार से बना स्वाद, जो याद रह जाए।' : 'Made with love. Remembered forever.',
                    maxLines: 2,
                    style: TextStyle(color: Colors.white.withOpacity(.84), fontSize: 11, height: 1.35, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 13),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: 15),
                      const SizedBox(width: 5),
                      Text(hi ? 'शुद्ध शाकाहारी' : 'PURE VEGETARIAN', style: const TextStyle(color: AppTheme.gold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .7)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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


/// A reusable Haridwar welcome poster for customer-facing screens.
class HaridwarWelcomePoster extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;

  const HaridwarWelcomePoster({
    super.key,
    this.title = 'हरिद्वार की पावन नगरी में आपका स्वागत है',
    this.subtitle = 'गंगा नगरी की यात्रा के साथ, शुद्ध शाकाहारी स्वाद का भरोसा।',
  });

  @override
  Size get preferredSize => const Size.fromHeight(118);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    child: Container(
      height: 106,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF064525), Color(0xFF07552E), Color(0xFF168447)],
        ),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppTheme.gold.withOpacity(.78), width: 1),
        boxShadow: [
          BoxShadow(color: const Color(0xFF302431).withOpacity(.2), blurRadius: 12, offset: const Offset(0, 5)),
        ],
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: HaridwarGhatPainter()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 13, 9),
            child: Row(
              children: [
                Container(
                  width: 53, height: 53,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [Color(0xFFFFE9B8), AppTheme.gold]),
                    border: Border.all(color: Colors.white.withOpacity(.8), width: 1.5),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 9, offset: const Offset(0, 3))],
                  ),
                  child: const Icon(Icons.temple_hindu_rounded, color: Color(0xFF302431), size: 31),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.waves_rounded, color: Color(0xFF9AD9E5), size: 12),
                        SizedBox(width: 4),
                        Text('हरिद्वार  •  गंगा नगरी',
                          style: TextStyle(color: AppTheme.gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .65)),
                      ]),
                      const SizedBox(height: 4),
                      Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.13, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withOpacity(.82), fontSize: 9, height: 1.2, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 5),
                      const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.eco_rounded, color: Color(0xFFB9E4A5), size: 12),
                        SizedBox(width: 4),
                        Text('केवल शुद्ध शाकाहारी भोजन',
                          style: TextStyle(color: Color(0xFFD8F2C8), fontSize: 9, fontWeight: FontWeight.w900)),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}


/// Soft, decorative illustration of Haridwar's riverfront ghats.
class HaridwarGhatPainter extends CustomPainter {
  const HaridwarGhatPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final gold = Paint()..color = const Color(0xFFFFD98A).withOpacity(.22);
    final river = Paint()..color = const Color(0xFF8ED8E8).withOpacity(.22);
    final riverLine = Paint()
      ..color = const Color(0xFFB8EAF0).withOpacity(.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final silhouette = Paint()..color = const Color(0xFF062D1A).withOpacity(.30);

    canvas.drawCircle(Offset(w * .84, h * .27), h * .19, gold);

    // Distant Himalayan foothills.
    final hills = Path()
      ..moveTo(w * .48, h * .55)
      ..lineTo(w * .61, h * .31)
      ..lineTo(w * .70, h * .49)
      ..lineTo(w * .79, h * .35)
      ..lineTo(w, h * .54)
      ..lineTo(w, h * .76)
      ..lineTo(w * .48, h * .76)
      ..close();
    canvas.drawPath(hills, silhouette);

    // A small temple shikhara on the riverfront.
    final temple = Path()
      ..moveTo(w * .70, h * .62)
      ..lineTo(w * .73, h * .43)
      ..lineTo(w * .76, h * .62)
      ..lineTo(w * .80, h * .62)
      ..lineTo(w * .80, h * .78)
      ..lineTo(w * .68, h * .78)
      ..lineTo(w * .68, h * .62)
      ..close();
    canvas.drawPath(temple, gold);
    canvas.drawRect(Rect.fromLTWH(w * .70, h * .61, w * .08, h * .17), silhouette);
    canvas.drawRect(Rect.fromLTWH(w * .735, h * .67, w * .018, h * .11), gold);

    // Ghat steps meeting the Ganga.
    final steps = Path()
      ..moveTo(w * .79, h * .62)
      ..lineTo(w, h * .52)
      ..lineTo(w, h * .82)
      ..lineTo(w * .78, h * .82)
      ..close();
    canvas.drawPath(steps, silhouette);
    for (var i = 0; i < 4; i++) {
      final y = h * (.66 + i * .045);
      canvas.drawLine(Offset(w * (.82 - i * .025), y), Offset(w, y - h * .07), riverLine);
    }

    // Gentle Ganga ripples.
    for (var i = 0; i < 3; i++) {
      final y = h * (.83 + i * .055);
      final wave = Path()
        ..moveTo(w * .48, y)
        ..quadraticBezierTo(w * .62, y - h * .035, w * .76, y)
        ..quadraticBezierTo(w * .88, y + h * .025, w, y - h * .005);
      canvas.drawPath(wave, riverLine);
    }
    canvas.drawRect(Rect.fromLTWH(w * .45, h * .82, w * .55, h * .18), river);
  }

  @override
  bool shouldRepaint(covariant HaridwarGhatPainter oldDelegate) => false;
}
