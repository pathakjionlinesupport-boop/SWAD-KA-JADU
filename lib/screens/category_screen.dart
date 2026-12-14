import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'customer_flow.dart';

class CategoryScreen extends StatelessWidget {
  final String categoryName;
  final String subtitle;
  final IconData icon;

  const CategoryScreen({super.key, required this.categoryName, required this.subtitle, required this.icon});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(title: Text(categoryName), backgroundColor: AppTheme.forest, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: double.infinity, padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.forest, AppTheme.emerald]), borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(height: 58, width: 58, decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(18)), child: Icon(icon, color: AppTheme.forest, size: 31)),
              const SizedBox(height: 18),
              Text(categoryName, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.82), fontSize: 14)),
            ]),
          ),
          const SizedBox(height: 28),
          Text(hi ? 'इस कैटेगरी का मेन्यू' : 'Category Menu', style: const TextStyle(color: AppTheme.forest, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Center(child: Container(
            width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppTheme.gold.withOpacity(0.30))),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.restaurant_menu_rounded, color: AppTheme.gold, size: 48),
              const SizedBox(height: 14),
              Text(hi ? 'मेन्यू जल्द जोड़ा जाएगा' : 'Menu coming soon', textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.forest, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 7),
              Text(hi ? 'खाने के नाम और सही कीमतें मिलने के बाद यहाँ पूरी सूची दिखाई जाएगी।' : 'The full list will appear here once actual food names and prices are provided.', textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, fontSize: 13, height: 1.5)),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () {
                  PreviewCart.instance.add();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('डेमो आइटम कार्ट में जोड़ा गया।')));
                },
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('कार्ट स्क्रीन जाँचने के लिए डेमो आइटम जोड़ें'),
              ),
            ]),
          )),
        ]),
        ),
      ),
    );
  }
}
