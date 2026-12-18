import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import '../services/catalogue_defaults.dart';
import '../theme/app_theme.dart';
import 'customer_flow.dart';
import 'customer_dish_detail_screen.dart';

class CategoryScreen extends StatefulWidget {
  final String categoryId;
  final String categoryName;
  final String subtitle;
  final IconData icon;

  const CategoryScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
    required this.subtitle,
    required this.icon,
  });

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  @override
  void initState() {
    super.initState();
    MenuItemStore.instance.load();
  }

  Widget _dishRow(BuildContext context, MenuItem item, bool hi) => InkWell(
    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerDishDetailScreen(item: item))),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 104, height: 96, color: Colors.white,
            child: catalogueDishAsset(item.name) != null
                ? Image.asset(catalogueDishAsset(item.name)!, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34))
                : item.imageUrl.trim().isNotEmpty
                    ? Image.network(item.imageUrl, fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34))
                    : const Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppTheme.forest, fontSize: 15, fontWeight: FontWeight.w900)),
          if (item.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(item.description, maxLines: 3, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.3)),
          ],
          const SizedBox(height: 7),
          Row(children: [
            Text('₹${item.price.toStringAsFixed(2)}',
              style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w900, fontSize: 15)),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: () {
                PreviewCart.instance.add(item);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.name} ${hi ? 'कार्ट में जोड़ा गया' : 'added to cart'}')));
              },
              icon: const Icon(Icons.add_shopping_cart_rounded, size: 15),
              label: Text(hi ? 'जोड़ें' : 'Add', style: const TextStyle(fontSize: 11)),
            ),
          ]),
        ])),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName),
        actions: [
          IconButton(
            tooltip: hi ? 'कार्ट खोलें' : 'Open cart',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<MenuItem>>(
        valueListenable: MenuItemStore.instance.items,
        builder: (context, all, _) {
          final items = all.where((item) => item.categoryId == widget.categoryId && item.available).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppTheme.gold.withOpacity(.55)),
                ),
                child: Row(children: [
                  Icon(widget.icon, color: AppTheme.gold, size: 27),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.categoryName, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                    Text(widget.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 10)),
                  ])),
                  Text('${items.length} डिश', style: const TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w800)),
                ]),
              ),
              if (items.isEmpty) ...[
                const SizedBox(height: 36),
                Icon(Icons.restaurant_menu_rounded, color: AppTheme.gold.withOpacity(.8), size: 48),
                const SizedBox(height: 10),
                Text(hi ? 'अभी इस श्रेणी में डिश उपलब्ध नहीं है' : 'No dishes available yet',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800)),
              ] else ...[
                const SizedBox(height: 8),
                ...items.map((item) => Column(children: [
                  _dishRow(context, item, hi),
                  const Divider(height: 1),
                ])),
              ],
            ],
          );
        },
      ),
    );
  }
}
