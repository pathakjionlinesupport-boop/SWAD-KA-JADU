import '../widgets/offer_price.dart';
import '../widgets/product_image.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/device_location_service.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'customer_dish_detail_screen.dart';
import '../services/catalogue_defaults.dart';
import 'customer_flow.dart' show PreviewCart, CartScreen;
import 'customer_extra_screens.dart';
import 'customer_services_screen.dart';

class HomeScreen extends StatefulWidget {
  HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    MenuItemStore.instance.load();
    WidgetsBinding.instance.addPostFrameCallback((_) => _saveOpeningLocation());
  }

  Future<void> _saveOpeningLocation() async {
    try {
      final location = await DeviceLocationService.current();
      const storage = FlutterSecureStorage();
      await storage.write(key: 'swad_last_gps_address_v1', value: location.address);
      await storage.write(key: 'swad_last_gps_latitude_v1', value: location.latitude.toString());
      await storage.write(key: 'swad_last_gps_longitude_v1', value: location.longitude.toString());
    } catch (error) {
      // The app remains usable if permission is declined or GPS is unavailable.
      debugPrint('Opening GPS capture unavailable: $error');
    }
  }

  Widget _homeDishRow(MenuItem item) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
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
              child: item.imageUrl.trim().isNotEmpty
                  ? productImage(item.imageUrl, fallback: Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34))
                  : asset != null
                      ? Image.asset(asset, fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34))
                      : Icon(Icons.restaurant_rounded, color: AppTheme.forest, size: 34),
            ),
          ),
          SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, style: TextStyle(
              color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 15, fontWeight: FontWeight.w900)),
            if (item.description.trim().isNotEmpty) ...[
              SizedBox(height: 4),
              Text(item.description, softWrap: true,
                style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11, height: 1.35)),
            ],
            SizedBox(height: 7),
            Row(children: [
              Expanded(child: OfferPrice(item: item, priceColor: AppTheme.adaptiveTextColor(AppTheme.forest))),
              TextButton.icon(
                onPressed: () {
                  PreviewCart.instance.add(item);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(hi ? '${item.name} कार्ट में जोड़ा गया' : '${item.name} added to cart')),
                  );
                },
                icon: Icon(Icons.add_shopping_cart_rounded, size: 15),
                label: Text(hi ? 'जोड़ें' : 'Add'),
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
      final hi = Localizations.localeOf(context).languageCode != 'en';
      final query = _searchQuery.trim().toLowerCase();
      final dishes = allItems.where((item) => item.available &&
        (query.isEmpty || '${item.name} ${item.description} ${item.categoryId}'.toLowerCase().contains(query))).toList()
        ..sort((a, b) {
          final ai = catalogueDefaults.indexWhere((dish) => dish.name == a.name);
          final bi = catalogueDefaults.indexWhere((dish) => dish.name == b.name);
          if (ai < 0 && bi < 0) return a.name.compareTo(b.name);
          if (ai < 0) return 1;
          if (bi < 0) return -1;
          return ai.compareTo(bi);
        });
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: 14),
        Text(hi ? 'सभी व्यंजन' : 'All Dishes', style: TextStyle(
          color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 19, fontWeight: FontWeight.w900)),
        SizedBox(height: 3),
        Text(hi ? '${dishes.length} उपलब्ध डिश • फोटो, पूरी जानकारी और कीमत' : '${dishes.length} dishes available • photos, details and prices',
          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
        SizedBox(height: 6),
        if (dishes.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 22),
            child: Center(child: Text(hi ? 'मेन्यू लोड हो रहा है…' : 'Loading menu…',
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted)))),
          )
        else
          ...dishes.map((item) => Column(children: [
            _homeDishRow(item),
            Divider(height: 1),
          ])),
      ]);
    },
  );

  Widget _categoryPage() {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF8F241D), Color(0xFFB9472D), Color(0xFF5B1D22)]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.gold, width: 1.2),
            boxShadow: [BoxShadow(color: Color(0xFF8F241D).withOpacity(.16), blurRadius: 16, offset: Offset(0, 6))],
          ),
          child: Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: AppTheme.gold.withOpacity(.18), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.restaurant_menu_rounded, color: Color(0xFFFFD978), size: 27)),
            const SizedBox(width: 13),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Swad Ka Jadu', style: TextStyle(color: Color(0xFFFFD978), fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: .3)),
              SizedBox(height: 4),
              Text(hi ? 'स्वाद जो दिल को छू जाए' : 'Taste That Touches The Heart', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
            ])),
          ]),
        ),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            hintText: hi ? 'डिश या सामग्री खोजें...' : 'Search dishes or ingredients...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchQuery.isEmpty ? null : IconButton(
              tooltip: hi ? 'खोज साफ करें' : 'Clear search',
              onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); },
              icon: const Icon(Icons.close_rounded),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: AppTheme.gold)),
          ),
        ),
        if (_searchQuery.trim().isNotEmpty) _allDishesSection(),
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
        final Widget page = index == 1 ? CustomerMenuScreen()
          : index == 2 ? CustomerOrdersScreen()
          : index == 3 ? MyShopScreen()
          : index == 4 ? const CustomerServicesScreen()
          : CartScreen();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
      },
    ),
  );
}
