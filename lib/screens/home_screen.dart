import 'package:flutter/material.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/permanent_admin_banner.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'customer_dish_detail_screen.dart';
import '../services/catalogue_defaults.dart';
import 'customer_flow.dart';
import 'catering_services_screen.dart';
import 'customer_extra_screens.dart';
import 'customer_settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    MenuItemStore.instance.load();
  }

  Widget _homeDishRow(MenuItem item) {
    final asset = catalogueDishAsset(item.name);
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => CustomerDishDetailScreen(item: item),
      )),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 92, height: 92, color: Colors.white,
              child: asset != null
                  ? Image.asset(asset, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34))
                  : item.imageUrl.trim().isNotEmpty
                      ? Image.network(item.imageUrl, fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34))
                      : const Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, style: const TextStyle(
              color: AppTheme.forest, fontSize: 15, fontWeight: FontWeight.w900)),
            if (item.description.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(item.description, softWrap: true,
                style: const TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.35)),
            ],
            const SizedBox(height: 7),
            Row(children: [
              Text('₹${item.price.toStringAsFixed(2)}',
                style: const TextStyle(color: AppTheme.forest, fontSize: 15, fontWeight: FontWeight.w900)),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  PreviewCart.instance.add(item);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${item.name} कार्ट में जोड़ा गया')),
                  );
                },
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 15),
                label: const Text('जोड़ें'),
              ),
            ]),
          ])),
        ]),
      ),
    );
  }

  Widget _allDishesSection() => ValueListenableBuilder<List<MenuItem>>(
    valueListenable: MenuItemStore.instance.items,
    builder: (context, allItems, _) {
      final dishes = allItems.where((item) => item.available).toList()
        ..sort((a, b) {
          final ai = catalogueDefaults.indexWhere((dish) => dish.name == a.name);
          final bi = catalogueDefaults.indexWhere((dish) => dish.name == b.name);
          if (ai < 0 && bi < 0) return a.name.compareTo(b.name);
          if (ai < 0) return 1;
          if (bi < 0) return -1;
          return ai.compareTo(bi);
        });
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 14),
        Text('सभी व्यंजन', style: const TextStyle(
          color: AppTheme.forest, fontSize: 19, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text('${dishes.length} उपलब्ध डिश • फोटो, पूरी जानकारी और कीमत',
          style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
        const SizedBox(height: 6),
        if (dishes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 22),
            child: Center(child: Text('मेन्यू लोड हो रहा है…',
              style: TextStyle(color: AppTheme.muted))),
          )
        else
          ...dishes.map((item) => Column(children: [
            _homeDishRow(item),
            const Divider(height: 1),
          ])),
      ]);
    },
  );

  Widget _breakfastBanner() => Semantics(
    button: true,
    label: 'शुद्ध शाकाहारी नाश्ता मेन्यू खोलें',
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const CustomerMenuScreen(initialCategory: 'breakfast'),
        )),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFF4D6), Color(0xFFF4D59A)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.gold, width: 1.5),
          ),
          child: Row(children: [
            Container(
              width: 58, height: 58,
              decoration: const BoxDecoration(color: AppTheme.forest, shape: BoxShape.circle),
              child: const Icon(Icons.free_breakfast_rounded, color: Colors.white, size: 32),
            ),
            const SizedBox(width: 12),
            const Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('नाश्ता श्रेणी', style: TextStyle(color: AppTheme.forest, fontSize: 22, fontWeight: FontWeight.w900)),
                SizedBox(height: 3),
                Text('100% शुद्ध शाकाहारी • मेन्यू देखें', style: TextStyle(color: AppTheme.forest, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            )),
            const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.forest, size: 18),
          ]),
        ),
      ),
    ),
  );

  Widget _categoryPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('स्वाद का जादू', style: TextStyle(
              color: AppTheme.forest, fontSize: 20, fontWeight: FontWeight.w900)),
            Text('हर निवाले में खुशियों का स्वाद',
              style: TextStyle(color: AppTheme.muted, fontSize: 11)),
          ]),
          IconButton(
            tooltip: 'सेटिंग्स',
            style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppTheme.forest),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CustomerSettingsScreen())),
          ),
        ]),
        const SizedBox(height: 10),
        const PermanentAdminBanner(),
        const SizedBox(height: 12),
        _breakfastBanner(),
        _allDishesSection(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: _categoryPage()),
    bottomNavigationBar: CustomerBottomNavigationBar(
      selectedIndex: 0,
      onDestinationSelected: (index) {
        if (index == 0) return;
        final Widget page = index == 1 ? const CustomerMenuScreen()
          : index == 2 ? const CustomerOrdersScreen()
          : index == 3 ? const CateringServicesScreen()
          : const CartScreen();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
      },
    ),
  );
}
