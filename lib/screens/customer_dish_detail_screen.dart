import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import 'customer_flow.dart';

class CustomerDishDetailScreen extends StatelessWidget {
  final MenuItem item;

  const CustomerDishDetailScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'डिश की जानकारी' : 'Dish Details'),
        actions: [
          IconButton(
            tooltip: hi ? 'कार्ट खोलें' : 'Open cart',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      
      bottom: const HaridwarWelcomePoster(title: 'हर व्यंजन में सादगी और स्वाद', subtitle: 'साफ-सुथरा, शुद्ध शाकाहारी भोजन चुनें।')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 560;
          return ListView(
        padding: EdgeInsets.fromLTRB(18, compact ? 10 : 18, 18, 18),
        children: [
          Container(
            height: compact ? 132 : 176,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.forest, AppTheme.emerald],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppTheme.gold.withOpacity(.55)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  right: 14,
                  top: 8,
                  child: Icon(Icons.restaurant_rounded,
                    size: compact ? 112 : 140, color: Colors.white.withOpacity(.08)),
                ),
                Container(
                  height: compact ? 76 : 88,
                  width: compact ? 76 : 88,
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withOpacity(.18),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppTheme.gold.withOpacity(.65)),
                  ),
                  child: const Icon(Icons.restaurant_menu_rounded,
                    color: AppTheme.gold, size: compact ? 42 : 48),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 12 : 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: AppTheme.emerald.withOpacity(.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.emerald.withOpacity(.2)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.spa_rounded, color: AppTheme.emerald, size: 14),
                  const SizedBox(width: 5),
                  Text(hi ? 'शाकाहारी' : 'Vegetarian',
                    style: const TextStyle(color: AppTheme.emerald,
                      fontSize: 11, fontWeight: FontWeight.w800)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text('₹${item.price.toStringAsFixed(2)}',
            style: const TextStyle(color: AppTheme.emerald,
              fontSize: 23, fontWeight: FontWeight.w900)),
          SizedBox(height: compact ? 12 : 18),
          Text(hi ? 'डिश के बारे में' : 'About this dish',
            style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppTheme.ivory,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: AppTheme.border),
            ),
            child: Text(
              item.description.isNotEmpty
                ? item.description
                : (hi ? 'इस डिश का विवरण अभी उपलब्ध नहीं है।' : 'No description is available for this dish yet.'),
              style: const TextStyle(color: AppTheme.ink, height: 1.55),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.category_outlined, color: AppTheme.emerald),
              title: Text(hi ? 'कैटेगरी' : 'Category'),
              subtitle: Text(item.categoryId.replaceAll('_', ' ')),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.gold.withOpacity(.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded, color: AppTheme.forest),
              const SizedBox(width: 10),
              Expanded(child: Text(
                hi
                  ? 'डिश की जानकारी और कीमत मेन्यू में उपलब्ध विवरण पर आधारित है।'
                  : 'Dish information and price are based on the menu details currently available.',
                style: const TextStyle(color: AppTheme.forest, fontSize: 12, height: 1.4),
              )),
            ]),
          ),
        ],
      );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: item.available ? () {
                PreviewCart.instance.add(item);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(hi ? 'कार्ट में जोड़ दिया गया' : 'Added to cart')),
                );
              } : null,
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: Text(hi ? 'कार्ट में जोड़ें' : 'Add to cart'),
            ),
          ),
        ),
      ),
    );
  }
}
