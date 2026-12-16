import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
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
  @override
  void initState() {
    super.initState();
    MenuItemStore.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName),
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
      
      bottom: const HaridwarWelcomePoster(title: 'हरिद्वार की यात्रा में स्वाद का साथ', subtitle: 'अपनी पसंद की शुद्ध शाकाहारी श्रेणी चुनें।')),
      body: ValueListenableBuilder<List<MenuItem>>(
        valueListenable: MenuItemStore.instance.items,
        builder: (context, all, _) {
          final items = all
              .where((item) =>
                  item.categoryId == widget.categoryId && item.available)
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(21),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.forest, AppTheme.emerald],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.forest.withOpacity(.16),
                      blurRadius: 18,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: AppTheme.gold,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(widget.icon,
                              color: AppTheme.forest, size: 31),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(.13),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppTheme.gold.withOpacity(.55)),
                          ),
                          child: Text(
                            '${items.length} ${hi ? 'डिश' : 'DISHES'}',
                            style: const TextStyle(
                              color: AppTheme.gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 19),
                    Text(
                      widget.categoryName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.subtitle,
                      style: TextStyle(
                        color: Colors.white.withOpacity(.82),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Icon(Icons.spa_rounded,
                            color: AppTheme.gold, size: 16),
                        const SizedBox(width: 7),
                        Text(
                          hi ? 'शुद्ध शाकाहारी स्वाद' : 'Pure vegetarian flavour',
                          style: const TextStyle(
                            color: AppTheme.gold,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      hi ? 'इस कैटेगरी का मेन्यू' : 'Explore this menu',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Text(
                    hi ? '${items.length} उपलब्ध' : '${items.length} available',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              if (items.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 30),
                  decoration: BoxDecoration(
                    color: AppTheme.ivory,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                        color: AppTheme.gold.withOpacity(.32)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppTheme.gold.withOpacity(.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.restaurant_menu_rounded,
                            color: AppTheme.emerald, size: 36),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        hi
                            ? 'अभी इस कैटेगरी में डिश उपलब्ध नहीं है'
                            : 'No dishes available in this category yet',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.forest,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        hi
                            ? 'नई डिश उपलब्ध होते ही यहाँ दिखाई देगी।'
                            : 'New dishes will appear here when they become available.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppTheme.muted, fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                )
              else
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppTheme.gold.withOpacity(.22),
                                    AppTheme.cream,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(17),
                              ),
                              child: const Icon(Icons.restaurant_rounded,
                                  color: AppTheme.emerald, size: 29),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => CustomerDishDetailScreen(item: item),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Text(
                                        item.name,
                                        style: const TextStyle(
                                          color: AppTheme.forest,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (item.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      item.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.muted,
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 7),
                                  Text(
                                    '₹${item.price.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: AppTheme.emerald,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 7),
                            IconButton.filled(
                              tooltip: hi ? 'कार्ट में जोड़ें' : 'Add to cart',
                              style: IconButton.styleFrom(
                                backgroundColor: AppTheme.forest,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                PreviewCart.instance.add(item);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${item.name} ${hi ? 'कार्ट में जोड़ा गया' : 'added to cart'}',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                hi
                    ? 'पसंद की डिश कार्ट में जोड़ें और आगे बढ़ें।'
                    : 'Add your favourite dishes to the cart when you are ready.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.muted, fontSize: 12, height: 1.4),
              ),
            ],
          );
        },
      ),
    );
  }
}
