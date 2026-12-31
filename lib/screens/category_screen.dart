import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import '../services/catalogue_defaults.dart';
import '../theme/app_theme.dart';
import 'customer_flow.dart';
import 'customer_dish_detail_screen.dart';
import '../widgets/restaurant_product_feed.dart';
import '../widgets/product_image.dart';
import '../widgets/global_money_text.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/service_brand_poster.dart';
import '../widgets/food_city_access_gate.dart';

class CategoryScreen extends StatefulWidget {
  final String categoryId;
  final String categoryName;
  final String subtitle;
  final IconData icon;

  CategoryScreen({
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
                    errorBuilder: (_, __, ___) => Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34))
                : item.imageUrl.trim().isNotEmpty
                    ? productImage(item.imageUrl, fit: BoxFit.contain,
                        fallback: Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34))
                    : Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34),
          ),
        ),
        SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 15, fontWeight: FontWeight.w900)),
          if (item.description.isNotEmpty) ...[
            SizedBox(height: 4),
            Text(item.description, maxLines: 3, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11, height: 1.3)),
          ],
          SizedBox(height: 7),
          Row(children: [
            GlobalMoneyText(amountInr: item.price,
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900, fontSize: 15)),
            Spacer(),
            FilledButton.tonalIcon(
              onPressed: FoodCityAccessGate.isOrderAllowed ? () {
                PreviewCart.instance.add(item);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.name} ${hi ? 'कार्ट में जोड़ा गया' : 'added to cart'}')));
              } : null,
              icon: Icon(Icons.add_shopping_cart_rounded, size: 15),
              label: Text(hi ? 'जोड़ें' : 'Add', style: TextStyle(fontSize: 11)),
            ),
          ]),
        ])),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName),
        actions: [
          const CustomerChatAction(),
          IconButton(
            tooltip: hi ? 'कार्ट खोलें' : 'Open cart',
            onPressed: FoodCityAccessGate.isOrderAllowed ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => CartScreen())) : null,
            icon: Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<MenuItem>>(
        valueListenable: MenuItemStore.instance.items,
        builder: (context, all, _) {
          if (!MenuItemStore.instance.isCategoryVisible(widget.categoryId)) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(hi ? 'यह श्रेणी फिलहाल उपलब्ध नहीं है।' : 'This category is currently unavailable.',
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
            ));
          }
          final items = all.where((item) => item.categoryId == widget.categoryId && item.available).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (!FoodCityAccessGate.isOrderAllowed) const FoodServiceAvailabilityNotice(),
              ServiceBrandPoster(brand: 'food', compact: true),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black : Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: isDark ? const Color(0xFF424242) : AppTheme.border),
                ),
                child: Row(children: [
                  Icon(widget.icon, color: AppTheme.gold, size: 27),
                  SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.categoryName, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 15, fontWeight: FontWeight.w900)),
                    Text(widget.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 10)),
                  ])),
                  Text(hi ? '${items.length} डिश' : '${items.length} dishes', style: TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w800)),
                ]),
              ),
              if (items.isEmpty) ...[
                SizedBox(height: 36),
                Icon(Icons.restaurant_menu_rounded, color: AppTheme.gold.withOpacity(.8), size: 48),
                SizedBox(height: 10),
                Text(hi ? 'अभी इस श्रेणी में डिश उपलब्ध नहीं है' : 'No dishes available yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w800)),
              ] else ...[
                SizedBox(height: 8),
                ...items.map((item) => Column(children: [
                  _dishRow(context, item, hi),
                  Divider(height: 1),
                ])),
              ],
              RestaurantProductFeed(categoryId: widget.categoryId),
            ],
          );
        },
      ),
    );
  }
}
