import '../widgets/product_image.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/device_location_service.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/permanent_admin_banner.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'customer_dish_detail_screen.dart';
import '../services/catalogue_defaults.dart';
import 'customer_flow.dart' show PreviewCart, CartScreen;
import 'catering_services_screen.dart';
import 'customer_extra_screens.dart';
import 'customer_settings_screen.dart';
import 'haridwar_travel_booking_screen.dart';

class HomeScreen extends StatefulWidget {
  HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
              Text(item.discountPercent > 0 ? '₹${item.salePrice.toStringAsFixed(2)}  ·  ${item.discountPercent}% छूट (₹${item.price.toStringAsFixed(2)})' : '₹${item.price.toStringAsFixed(2)}',
                style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 15, fontWeight: FontWeight.w900)),
              Spacer(),
              TextButton.icon(
                onPressed: () {
                  PreviewCart.instance.add(item);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${item.name} कार्ट में जोड़ा गया')),
                  );
                },
                icon: Icon(Icons.add_shopping_cart_rounded, size: 15),
                label: Text('जोड़ें'),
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
        SizedBox(height: 14),
        Text('सभी व्यंजन', style: TextStyle(
          color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 19, fontWeight: FontWeight.w900)),
        SizedBox(height: 3),
        Text('${dishes.length} उपलब्ध डिश • फोटो, पूरी जानकारी और कीमत',
          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
        SizedBox(height: 6),
        if (dishes.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 22),
            child: Center(child: Text('मेन्यू लोड हो रहा है…',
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('स्वाद का जादू', style: TextStyle(
              color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 20, fontWeight: FontWeight.w900)),
            Text('हर निवाले में खुशियों का स्वाद',
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
          ]),
          IconButton(
            tooltip: 'सेटिंग्स',
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white,
              foregroundColor: AppTheme.adaptiveTextColor(AppTheme.forest),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            icon: Icon(Icons.settings_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CustomerSettingsScreen())),
          ),
        ]),
        SizedBox(height: 10),
        PermanentAdminBanner(),
        SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: Icon(Icons.travel_explore_rounded, color: AppTheme.adaptiveTextColor(AppTheme.emerald), size: 30),
            title: Text('हरिद्वार यात्रा सुविधा', style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
            subtitle: Text('लोकल गाड़ी और कमरा बुकिंग अनुरोध', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted))),
            trailing: Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HaridwarTravelBookingScreen())),
          ),
        ),
        SizedBox(height: 12),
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
        final Widget page = index == 1 ? CustomerMenuScreen()
          : index == 2 ? CustomerOrdersScreen()
          : index == 3 ? CateringServicesScreen()
          : CartScreen();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
      },
    ),
  );
}
