import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// The single visual emblem used throughout Seva Sangam.
class BrandEmblem extends StatelessWidget {
  final double size;
  BrandEmblem({super.key, this.size = 54});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFDF8), AppTheme.gold, Color(0xFF9D743C)],
      ),
      border: Border.all(color: Colors.white.withOpacity(.86), width: 1.5),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 12, offset: Offset(0, 4))],
    ),
    padding: EdgeInsets.all(size * .105),
    child: Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.forest.withOpacity(.75), width: 1.15),
      ),
      child: Stack(alignment: Alignment.center, children: [
        Text('S', style: TextStyle(
          color: AppTheme.adaptiveTextColor(AppTheme.forest),
          fontFamily: 'serif',
          fontSize: size * .59,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          height: 1,
        )),
        Positioned(right: size * .10, top: size * .09,
          child: Icon(Icons.auto_awesome_rounded, color: AppTheme.forest, size: size * .19)),
      ]),
    ),
  );
}

class BrandWordmark extends StatelessWidget {
  final bool compact;
  final bool light;
  BrandWordmark({super.key, this.compact = false, this.light = true});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('SWAD KA JADU', maxLines: 1, overflow: TextOverflow.ellipsis,
        style: TextStyle(color: light ? Colors.white : AppTheme.adaptiveTextColor(AppTheme.forest),
          fontSize: compact ? 16 : 19, fontWeight: FontWeight.w900,
          letterSpacing: compact ? .7 : 1.15)),
      const SizedBox(height: 3),
      Text(Localizations.localeOf(context).languageCode == 'en' ? 'Taste • Trust • Every Service' : 'स्वाद • भरोसा • हर सेवा', maxLines: 1, overflow: TextOverflow.ellipsis,
        style: TextStyle(color: light ? Colors.white70 : AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: compact ? 9 : 11, fontWeight: FontWeight.w600)),
    ],
  );
}
