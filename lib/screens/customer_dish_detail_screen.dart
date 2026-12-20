import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import '../services/catalogue_defaults.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import 'customer_flow.dart';

class CustomerDishDetailScreen extends StatelessWidget {
  final MenuItem item;

  CustomerDishDetailScreen({super.key, required this.item});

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
              MaterialPageRoute(builder: (_) => CartScreen()),
            ),
            icon: Icon(Icons.shopping_bag_outlined),
          ),
        ],
      
      bottom: HaridwarWelcomePoster(title: 'हर व्यंजन में सादगी और स्वाद', subtitle: 'साफ-सुथरा, शुद्ध शाकाहारी भोजन चुनें।')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 560;
          return ListView(
        padding: EdgeInsets.fromLTRB(18, compact ? 10 : 18, 18, 18),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Container(
              height: compact ? 170 : 220,
              width: double.infinity,
              color: Colors.white,
              child: catalogueDishAsset(item.name) != null
                  ? Image.asset(
                      catalogueDishAsset(item.name)!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Center(
                        child: Icon(Icons.restaurant_rounded,
                            color: AppTheme.forest, size: 64)),
                    )
                  : item.imageUrl.trim().isNotEmpty
                      ? Image.network(
                          item.imageUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(Icons.restaurant_rounded,
                                color: AppTheme.forest, size: 64)),
                        )
                      : Center(child: Icon(Icons.restaurant_rounded,
                          color: AppTheme.forest, size: 64)),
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
                  Icon(Icons.spa_rounded, color: AppTheme.emerald, size: 14),
                  SizedBox(width: 5),
                  Text(hi ? 'शाकाहारी' : 'Vegetarian',
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald),
                      fontSize: 11, fontWeight: FontWeight.w800)),
                ]),
              ),
            ],
          ),
          SizedBox(height: 9),
          Text('₹${item.price.toStringAsFixed(2)}',
            style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald),
              fontSize: 23, fontWeight: FontWeight.w900)),
          SizedBox(height: compact ? 12 : 18),
          Text(hi ? 'डिश के बारे में' : 'About this dish',
            style: Theme.of(context).textTheme.titleLarge),
          SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppTheme.adaptiveSurfaceColor,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: AppTheme.border),
            ),
            child: Text(
              item.description.isNotEmpty
                ? item.description
                : (hi ? 'इस डिश का विवरण अभी उपलब्ध नहीं है।' : 'No description is available for this dish yet.'),
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.ink), height: 1.55),
            ),
          ),
          SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: Icon(Icons.category_outlined, color: AppTheme.emerald),
              title: Text(hi ? 'कैटेगरी' : 'Category'),
              subtitle: Text(item.categoryId.replaceAll('_', ' ')),
            ),
          ),
          SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.gold.withOpacity(.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              Icon(Icons.info_outline_rounded, color: AppTheme.forest),
              SizedBox(width: 10),
              Expanded(child: Text(
                hi
                  ? 'डिश की जानकारी और कीमत मेन्यू में उपलब्ध विवरण पर आधारित है।'
                  : 'Dish information and price are based on the menu details currently available.',
                style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 12, height: 1.4),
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
              icon: Icon(Icons.add_shopping_cart_rounded),
              label: Text(hi ? 'कार्ट में जोड़ें' : 'Add to cart'),
            ),
          ),
        ),
      ),
    );
  }
}
