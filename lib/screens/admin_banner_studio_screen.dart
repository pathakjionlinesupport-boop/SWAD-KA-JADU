import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../services/catalogue_defaults.dart';
import '../services/dish_banner_service.dart';
import '../theme/app_theme.dart';

class AdminBannerStudioScreen extends StatefulWidget {
  const AdminBannerStudioScreen({super.key});

  @override
  State<AdminBannerStudioScreen> createState() => _AdminBannerStudioScreenState();
}

class _AdminBannerStudioScreenState extends State<AdminBannerStudioScreen> {
  late CatalogueDefault _dish;
  late final TextEditingController _headline;
  late final TextEditingController _tagline;
  String? _savedPath;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _dish = catalogueDefaults.first;
    _headline = TextEditingController(text: 'हर निवाले में स्वाद का जादू');
    _tagline = TextEditingController(text: 'ताज़ा स्वाद • शुद्ध शाकाहारी • यादगार अनुभव');
  }

  @override
  void dispose() {
    _headline.dispose();
    _tagline.dispose();
    super.dispose();
  }

  Future<void> _createBanner() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      final path = await DishBannerService.create(
        dishAsset: catalogueDishAsset(_dish.name)!,
        dishName: _dish.name,
        headline: _headline.text.trim().isEmpty ? 'स्वाद का जादू' : _headline.text.trim(),
        tagline: _tagline.text.trim(),
      );
      if (!mounted) return;
      setState(() => _savedPath = path);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ब्रांड बैनर PNG तैयार होकर फोन में सेव हो गया।')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('बैनर तैयार नहीं हुआ: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SWAD KA JADU · बैनर स्टूडियो')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.forest, AppTheme.emerald],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.gold),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('प्रीमियम ब्रांड बैनर बनाएँ',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
              SizedBox(height: 6),
              Text('मौजूदा डिश फोटो से 1080 × 1350 PNG बैनर तैयार करें। यह ऑफलाइन डिजाइन टूल है, AI फोटो जनरेटर नहीं।',
                style: TextStyle(color: Colors.white70, height: 1.45)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<CatalogueDefault>(
          value: _dish,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'डिश चुनें'),
          items: catalogueDefaults.map((dish) => DropdownMenuItem(
            value: dish,
            child: Text(dish.name, overflow: TextOverflow.ellipsis),
          )).toList(),
          onChanged: _creating ? null : (value) {
            if (value != null) setState(() { _dish = value; _savedPath = null; });
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _headline,
          maxLength: 55,
          decoration: const InputDecoration(labelText: 'मुख्य हेडलाइन'),
          onChanged: (_) => setState(() => _savedPath = null),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tagline,
          maxLength: 90,
          decoration: const InputDecoration(labelText: 'छोटी टैगलाइन'),
          onChanged: (_) => setState(() => _savedPath = null),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 4 / 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(catalogueDishAsset(_dish.name)!, fit: BoxFit.cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppTheme.forest.withOpacity(.94), Colors.transparent, AppTheme.forest.withOpacity(.96)],
                      stops: const [0, .42, 1],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      const Text('SWAD KA JADU',
                        style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, letterSpacing: 2)),
                      const SizedBox(height: 12),
                      Text(_headline.text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                      const Spacer(),
                      Text(_dish.name,
                        style: const TextStyle(color: AppTheme.gold, fontSize: 25, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text(_tagline.text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      const Text('PURE VEGETARIAN  •  MADE WITH LOVE',
                        style: TextStyle(color: AppTheme.gold, fontSize: 9, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _creating ? null : _createBanner,
          icon: _creating
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.image_rounded),
          label: Text(_creating ? 'बैनर तैयार हो रहा है…' : 'हाई-रेज़ोल्यूशन PNG बनाएँ'),
        ),
        if (_savedPath != null) ...[
          const SizedBox(height: 14),
          const Text('तैयार PNG का प्रीव्यू', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.forest)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(File(_savedPath!), fit: BoxFit.contain),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => OpenFilex.open(_savedPath!),
            icon: const Icon(Icons.open_in_new),
            label: const Text('फोन में PNG खोलें'),
          ),
          SelectableText('सेव स्थान: $_savedPath', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
        ],
        const SizedBox(height: 12),
        const Text('नोट: यह स्टूडियो मौजूदा डिश फोटो से ब्रांड बैनर बनाता है। नई AI-जनरेटेड डिश फोटो की सुविधा अभी इसमें शामिल नहीं है।',
          style: TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.4)),
      ],
    ),
  );
}
