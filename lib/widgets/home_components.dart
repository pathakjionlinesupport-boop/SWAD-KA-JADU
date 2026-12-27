import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'brand_identity.dart';

class HomeHeader extends StatelessWidget {
  HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final compact = MediaQuery.sizeOf(context).width < 360;
    final logoSize = compact ? 54.0 : 62.0;
    return Container(
      padding: EdgeInsets.fromLTRB(compact ? 14 : 18, compact ? 16 : 19, 12, compact ? 16 : 19),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.forest, AppTheme.emerald, AppTheme.forest],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppTheme.gold.withOpacity(0.65), width: 1),
        boxShadow: [
          BoxShadow(color: AppTheme.forest.withOpacity(0.22), blurRadius: 20, offset: Offset(0, 8)),
        ],
      ),
      child: Stack(children: [
        Positioned(right: -8, top: -22, child: Icon(Icons.restaurant_rounded, size: compact ? 96 : 112, color: Colors.white.withOpacity(0.055))),
        Positioned(right: 42, bottom: -25, child: Icon(Icons.spa_rounded, size: compact ? 66 : 78, color: AppTheme.gold.withOpacity(0.08))),
        Row(children: [
          Container(
            height: logoSize, width: logoSize,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.white, AppTheme.gold]),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.7), width: 1.2),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.16), blurRadius: 12, offset: Offset(0, 5))],
            ),
            child: BrandEmblem(size: logoSize - 7),
          ),
          SizedBox(width: compact ? 9 : 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            BrandWordmark(compact: true),
            SizedBox(height: 4),
            Text(hi ? 'हरिद्वार की पावन नगरी से' : 'A sacred welcome from Haridwar',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppTheme.gold, fontSize: compact ? 11 : 12, fontWeight: FontWeight.w700)),
            SizedBox(height: 7),
            Container(
              constraints: BoxConstraints(maxWidth: 220),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.13), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withOpacity(0.16))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: 11),
                SizedBox(width: 4),
                Flexible(child: Text(hi ? 'केवल शुद्ध शाकाहारी भोजन' : 'PURE VEGETARIAN FOOD', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.35))),
              ]),
            ),
          ])),
          SizedBox(width: 3),
          Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: compact ? 20 : 23),
        ]),
      ]),
    );
  }
}

class FeaturedFoodCard extends StatelessWidget {
  FeaturedFoodCard({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final compact = width < 360;
        final cardHeight = compact ? 190.0 : 210.0;
        final artworkSize = width * (compact ? .36 : .38);
        return Container(
          width: double.infinity,
          height: cardHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.forest, AppTheme.emerald, AppTheme.forest],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.gold.withOpacity(.72), width: 1),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(.20), blurRadius: 18, offset: Offset(0, 8)),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -width * .16,
                top: -cardHeight * .30,
                child: Container(
                  width: artworkSize * 1.55,
                  height: artworkSize * 1.55,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(.09), width: 18),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                bottom: -artworkSize * .18,
                child: Container(
                  width: artworkSize,
                  height: artworkSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.gold.withOpacity(.10),
                    border: Border.all(color: AppTheme.gold.withOpacity(.28), width: 1.5),
                  ),
                  child: Center(
                    child: Container(
                      width: artworkSize * .70,
                      height: artworkSize * .70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Colors.white, AppTheme.gold.withOpacity(.88)],
                        ),
                        border: Border.all(color: Colors.white.withOpacity(.85), width: 4),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 14, offset: Offset(0, 6))],
                      ),
                      child: Icon(Icons.ramen_dining_rounded, color: AppTheme.forest, size: artworkSize * .39),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(compact ? 14 : 18, 15, 12, 14),
                child: SizedBox(
                  width: width * .55,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.gold,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          hi ? '✦  स्वाद का खास अनुभव' : '✦  THE SIGNATURE TASTE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .25),
                        ),
                      ),
                      Spacer(),
                      Text(
                        hi ? 'हर निवाले में\nकुछ खास!' : 'A little magic\nin every bite.',
                        style: TextStyle(color: Colors.white, fontSize: compact ? 23 : 25, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: -.4),
                      ),
                      SizedBox(height: 6),
                      Text(
                        hi ? 'प्यार से बना स्वाद, जो याद रह जाए।' : 'Made with love. Remembered forever.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withOpacity(.84), fontSize: compact ? 10 : 11, height: 1.3, fontWeight: FontWeight.w500),
                      ),
                      SizedBox(height: 9),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: 14),
                          SizedBox(width: 4),
                          Flexible(child: Text(hi ? 'शुद्ध शाकाहारी' : 'PURE VEGETARIAN', maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppTheme.gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .5))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
class CategoryCard extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;

  CategoryCard({super.key, required this.title, required this.subtitle, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.adaptiveSurfaceColor,
    borderRadius: BorderRadius.circular(21),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(21),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppTheme.isDarkMode ? [Colors.black, Colors.black] : [AppTheme.ivory, AppTheme.cream],
          ),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: AppTheme.gold.withOpacity(0.32)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.forest.withOpacity(0.07),
              blurRadius: 15,
              offset: Offset(0, 6),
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
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppTheme.forest, AppTheme.emerald],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.forest.withOpacity(0.16),
                        blurRadius: 9,
                        offset: Offset(0, 4),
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
            SizedBox(height: 13),
            Text(
              title ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppTheme.adaptiveTextColor(AppTheme.forest),
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 4),
            Text(
              subtitle ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppTheme.adaptiveTextColor(AppTheme.muted),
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
  final String? title;
  final String? subtitle;

  HaridwarWelcomePoster({
    super.key,
    this.title,
    this.subtitle,
  });

  @override
  Size get preferredSize => const Size.fromHeight(124);

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final posterTitle = title ?? (hi ? 'हरिद्वार की पावन नगरी में आपका स्वागत है' : 'Welcome to the sacred city of Haridwar');
    final posterSubtitle = subtitle ?? (hi ? 'गंगा नगरी की यात्रा के साथ, शुद्ध शाकाहारी स्वाद का भरोसा।' : 'Discover the Ganga city and enjoy trusted pure vegetarian food.');
    return LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 360;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Container(
          height: 112,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.forest, AppTheme.emerald, AppTheme.forest],
            ),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: AppTheme.gold.withOpacity(.78), width: 1),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(.2), blurRadius: 12, offset: Offset(0, 5)),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: HaridwarGhatPainter()),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(compact ? 10 : 13, 8, 10, 8),
                child: Row(
                  children: [
                    Container(
                      width: compact ? 44 : 49,
                      height: compact ? 44 : 49,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [Colors.white, AppTheme.gold]),
                        border: Border.all(color: Colors.white.withOpacity(.8), width: 1.5),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 9, offset: Offset(0, 3))],
                      ),
                      child: BrandEmblem(size: compact ? 38 : 43),
                    ),
                    SizedBox(width: compact ? 8 : 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.waves_rounded, color: Colors.white, size: 11),
                            SizedBox(width: 4),
                            Flexible(child: Text(hi ? 'हरिद्वार  •  गंगा नगरी' : 'HARIDWAR  •  CITY OF THE GANGA', maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AppTheme.gold, fontSize: compact ? 8 : 9, fontWeight: FontWeight.w900, letterSpacing: .45))),
                          ]),
                          SizedBox(height: 3),
                          Text(posterTitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white, fontSize: compact ? 12 : 13, height: 1.12, fontWeight: FontWeight.w900)),
                          SizedBox(height: 3),
                          Text(posterSubtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withOpacity(.82), fontSize: compact ? 8 : 8.5, height: 1.15, fontWeight: FontWeight.w500)),
                          SizedBox(height: 4),
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.eco_rounded, color: Colors.white, size: 11),
                            SizedBox(width: 4),
                            Flexible(child: Text(hi ? 'केवल शुद्ध शाकाहारी भोजन' : 'PURE VEGETARIAN FOOD', maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900))),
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
    },
  );
  }
}

/// Soft, decorative illustration of Haridwar's riverfront ghats.
class HaridwarGhatPainter extends CustomPainter {
  HaridwarGhatPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final gold = Paint()..color = Colors.white.withOpacity(.22);
    final river = Paint()..color = Colors.white.withOpacity(.22);
    final riverLine = Paint()
      ..color = Colors.white.withOpacity(.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final silhouette = Paint()..color = AppTheme.forest.withOpacity(.38);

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
