import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import '../services/catalogue_defaults.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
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
  static const int _itemsPerPage = 2;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    MenuItemStore.instance.load();
  }

  Widget _dishCard(BuildContext context, MenuItem item, bool hi) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerDishDetailScreen(item: item))),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                height: 94,
                color: AppTheme.cream,
                child: catalogueDishAsset(item.name) != null
                    ? Image.asset(
                        catalogueDishAsset(item.name)!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.restaurant_rounded, color: AppTheme.forest, size: 34),
                      )
                    : item.imageUrl.trim().isNotEmpty
                        ? Image.network(
                            item.imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.restaurant_rounded, color: AppTheme.forest, size: 34),
                          )
                        : const Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34),
              ),
            ),
            const SizedBox(height: 7),
            Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.forest, fontSize: 13, fontWeight: FontWeight.w900)),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
            ],
            const Spacer(),
            Text('₹${item.price.toStringAsFixed(2)}', style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w900, fontSize: 15)),
            const SizedBox(height: 3),
            SizedBox(
              width: double.infinity,
              height: 34,
              child: ElevatedButton.icon(
                onPressed: () {
                  PreviewCart.instance.add(item);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.name} ${hi ? 'कार्ट में जोड़ा गया' : 'added to cart'}')));
                },
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 15),
                label: Text(hi ? 'कार्ट में जोड़ें' : 'Add', style: const TextStyle(fontSize: 10)),
              ),
            ),
          ],
        ),
      ),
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
        bottom: const HaridwarWelcomePoster(
          title: 'हरिद्वार की यात्रा में स्वाद का साथ',
          subtitle: 'अपनी पसंद की शुद्ध शाकाहारी डिश चुनें।',
        ),
      ),
      body: ValueListenableBuilder<List<MenuItem>>(
        valueListenable: MenuItemStore.instance.items,
        builder: (context, all, _) {
          final items = all.where((item) => item.categoryId == widget.categoryId && item.available).toList();
          final pageCount = (items.length / _itemsPerPage).ceil().clamp(1, 999).toInt();
          if (_page >= pageCount) _page = pageCount - 1;
          final start = _page * _itemsPerPage;
          final pageItems = items.skip(start).take(_itemsPerPage).toList();
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: AppTheme.gold.withOpacity(.55)),
                    boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.10), blurRadius: 12, offset: const Offset(0, 5))],
                  ),
                  child: Row(children: [
                    Icon(widget.icon, color: AppTheme.gold, size: 28),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(widget.categoryName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                      Text(widget.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 10)),
                    ])),
                    Text('${items.length} डिश', style: const TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w800)),
                  ]),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: items.isEmpty
                    ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.restaurant_menu_rounded, color: AppTheme.gold, size: 48),
                        const SizedBox(height: 10),
                        Text(hi ? 'अभी इस श्रेणी में डिश उपलब्ध नहीं है' : 'No dishes available yet',
                          textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800)),
                      ]))
                    : GridView.count(
                        crossAxisCount: 2,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: .92,
                        children: pageItems.map((item) => _dishCard(context, item, hi)).toList(),
                      ),
                ),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(
                    onPressed: _page == 0 ? null : () => setState(() => _page--),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('पिछला'),
                  )),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('${_page + 1} / $pageCount', style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w800)),
                  ),
                  Expanded(child: ElevatedButton.icon(
                    onPressed: _page + 1 >= pageCount ? null : () => setState(() => _page++),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('अगला'),
                  )),
                ]),
              ],
            ),
          );
        },
      ),
    );
  }
}
