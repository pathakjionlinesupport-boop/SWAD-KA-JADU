import '../widgets/offer_price.dart';
import '../widgets/product_image.dart';
import 'customer_booking_status_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/device_location_service.dart';
import 'map_location_picker_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/gemini_api_service.dart';
import '../services/menu_item_store.dart';
import '../services/catalogue_defaults.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import 'customer_flow.dart';
import 'customer_dish_detail_screen.dart';
import '../widgets/customer_bottom_navigation.dart';
import '../widgets/customer_profile_avatar.dart';
import 'catering_services_screen.dart';

class CustomerMenuScreen extends StatefulWidget {
  CustomerMenuScreen({super.key, this.initialCategory});
  final String? initialCategory;

  @override
  State<CustomerMenuScreen> createState() => _CustomerMenuScreenState();
}

class _CustomerMenuScreenState extends State<CustomerMenuScreen> {
  String _query = '';
  bool _postersPrecached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_postersPrecached) return;
    _postersPrecached = true;
    const posterAssets = [
      'assets/images/01_drinks_chai_pani_thanda.jpg',
      'assets/images/11_chinese_food.jpg',
      'assets/images/12_fast_food.jpg',
      'assets/images/03_south_indian_food.jpg',
      'assets/images/04_indian_khana.jpg',
      'assets/images/05_indian_nashta.jpg',
      'assets/images/06_snacks.jpg',
      'assets/images/07_chaat.jpg',
      'assets/images/08_mithai.jpg',
      'assets/images/14_rice_biryani.jpg',
      'assets/images/15_thali_meals.jpg',
      'assets/images/13_paratha_kulcha.jpg',
    ];
    for (final asset in posterAssets) {
      precacheImage(AssetImage(asset), context).catchError((_) {});
    }
  }

  String _categoryTitle(String id, {bool english = false}) {
    const titles = <String, List<String>>{
      'breakfast': ['इंडियन नाश्ता', 'Breakfast'],
      'indian': ['इंडियन फूड', 'Indian Food'],
      'fast_food': ['फास्ट फूड', 'Fast Food'],
      'chinese': ['चाइनीज', 'Chinese'],
      'south_indian': ['साउथ इंडियन', 'South Indian'],
      'snacks': ['स्नैक्स', 'Snacks'],
      'chaat_street_food': ['चाट एवं स्ट्रीट फूड', 'Chaat & Street Food'],
      'paratha_kulcha': ['पराठा एवं कुलचा', 'Paratha & Kulcha'],
      'tea': ['चाय पानी ठंडा', 'Tea & Drinks'],
      'sweets': ['मिठाई', 'Sweets'],
      'rice': ['चावल एवं बिरयानी', 'Rice & Biryani'],
      'beverages': ['पेय पदार्थ', 'Beverages'],
      'thali': ['थाली एवं संपूर्ण भोजन', 'Thali & Meals'],
    };
    return titles[id]?[english ? 1 : 0] ?? id.replaceAll('_', ' ');
  }

  IconData _categoryIcon(String categoryId) {
    switch (categoryId) {
      case 'breakfast': return Icons.free_breakfast_rounded;
      case 'indian': return Icons.dinner_dining_rounded;
      case 'fast_food': return Icons.fastfood_rounded;
      case 'chinese': return Icons.ramen_dining_rounded;
      case 'south_indian': return Icons.breakfast_dining_rounded;
      case 'snacks': return Icons.tapas_rounded;
      case 'chaat_street_food': return Icons.ramen_dining_rounded;
      case 'paratha_kulcha': return Icons.bakery_dining_rounded;
      case 'tea': return Icons.emoji_food_beverage_rounded;
      case 'sweets': return Icons.cake_rounded;
      case 'rice': return Icons.rice_bowl_rounded;
      case 'beverages': return Icons.local_drink_rounded;
      case 'thali': return Icons.restaurant_menu_rounded;
      default: return Icons.restaurant_rounded;
    }
  }

  @override
  void initState() {
    super.initState();
    MenuItemStore.instance.load();
  }

  Widget _dishRow(BuildContext context, MenuItem item, bool hi) {
    final asset = catalogueDishAsset(item.name);
    return InkWell(
      onTap: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => CustomerDishDetailScreen(item: item))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 76, height: 76, color: Colors.white,
              child: item.imageUrl.trim().isNotEmpty
                ? productImage(item.imageUrl,
                    fallback: Icon(_categoryIcon(item.categoryId), color: AppTheme.emerald, size: 30))
                : asset != null
                  ? Image.asset(asset, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(_categoryIcon(item.categoryId), color: AppTheme.emerald, size: 30))
                  : Icon(_categoryIcon(item.categoryId), color: AppTheme.emerald, size: 30),
            ),
          ),
          SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, softWrap: true,
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 14, fontWeight: FontWeight.w900)),
            if (item.description.trim().isNotEmpty) ...[
              SizedBox(height: 4),
              Text(item.description, softWrap: true,
                style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11, height: 1.35)),
            ],
            SizedBox(height: 5),
            Row(children: [
              Expanded(child: OfferPrice(item: item, priceColor: AppTheme.adaptiveTextColor(AppTheme.emerald))),
              TextButton.icon(
                onPressed: () {
                  PreviewCart.instance.add(item);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${item.name} ${hi ? 'कार्ट में जोड़ा गया' : 'added to cart'}')));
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

  String _categoryCaption(String id, bool hi) {
    const lines = <String, List<String>>{
      'breakfast': ['सुबह की शुरुआत, स्वाद और मुस्कान के साथ।', 'Start your morning with flavour and a smile.'],
      'indian': ['देसी स्वाद की खुशबू, हर निवाले में अपनापन।', 'A taste of home in every bite.'],
      'fast_food': ['झटपट स्वाद, हर पल को बनाए खास।', 'Quick bites for special moments.'],
      'chinese': ['चटपटे स्वाद का अनोखा संगम।', 'A delicious meeting of bold flavours.'],
      'south_indian': ['दक्षिण के पारंपरिक स्वाद का आनंद।', 'Enjoy the flavours of South India.'],
      'snacks': ['छोटी भूख के लिए बड़े स्वाद का मज़ा।', 'Big flavour for little cravings.'],
      'chaat_street_food': ['चटपटी चाट, हर निवाले में मस्ती।', 'Tangy street-food joy in every bite.'],
      'paratha_kulcha': ['गरमागरम पराठे और कुलचे, स्वाद का पूरा आनंद।', 'Enjoy the warmth of parathas and kulchas.'],
      'tea': ['चाय की चुस्की से ठंडे पेय तक, ताज़गी हर घूंट में।', 'From tea to cool drinks, refresh every sip.'],
      'sweets': ['मीठे स्वाद से हर खुशी हो और भी मीठी।', 'Make every happy moment sweeter.'],
      'rice': ['खुशबूदार चावल, हर दाने में स्वाद।', 'Fragrant rice with flavour in every grain.'],
      'thali': ['एक थाली में स्वाद का पूरा संसार।', 'A whole world of flavour on one plate.'],
    };
    return lines[id]?[hi ? 0 : 1] ?? (hi ? 'हर पसंद के लिए स्वाद का आनंद।' : 'Enjoy flavour for every taste.');
  }

  Widget _categoryBanners() {
    const categories = <String, String>{
      'breakfast': 'इंडियन नाश्ता',
      'indian': 'इंडियन फूड',
      'fast_food': 'फास्ट फूड',
      'chinese': 'चाइनीज',
      'south_indian': 'साउथ इंडियन',
      'snacks': 'स्नैक्स',
      'chaat_street_food': 'चाट एवं स्ट्रीट फूड',
      'paratha_kulcha': 'पराठा एवं कुलचा',
      'tea': 'चाय पानी ठंडा',
      'sweets': 'मिठाई',
      'rice': 'चावल एवं बिरयानी',
      'thali': 'थाली एवं संपूर्ण भोजन',
    };
    return ValueListenableBuilder<List<MenuItem>>(
      valueListenable: MenuItemStore.instance.items,
      builder: (context, items, _) {
        final labels = Map<String, String>.of(categories);
        for (final item in items) {
          if (item.categoryId.trim().isNotEmpty && item.categoryId != 'beverages') {
            labels.putIfAbsent(item.categoryId, () => item.categoryId);
          }
        }
        final entries = labels.entries.toList();
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10,
            childAspectRatio: 0.73,
          ),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final entry = entries[i];
            const posterAssets = <String, String>{
              'tea': 'assets/images/01_drinks_chai_pani_thanda.jpg',
              'chinese': 'assets/images/11_chinese_food.jpg',
              'fast_food': 'assets/images/12_fast_food.jpg',
              'south_indian': 'assets/images/03_south_indian_food.jpg',
              'indian': 'assets/images/04_indian_khana.jpg',
              'breakfast': 'assets/images/05_indian_nashta.jpg',
              'snacks': 'assets/images/06_snacks.jpg',
              'chaat_street_food': 'assets/images/07_chaat.jpg',
              'sweets': 'assets/images/08_mithai.jpg',
              'rice': 'assets/images/14_rice_biryani.jpg',
              'thali': 'assets/images/15_thali_meals.jpg',
              'paratha_kulcha': 'assets/images/13_paratha_kulcha.jpg',
            };
            final asset = posterAssets[entry.key];
            return Material(
              color: AppTheme.forest,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => CustomerMenuScreen(initialCategory: entry.key),
                )),
                child: Column(children: [
                  Expanded(child: Center(
                    child: asset == null
                      ? Icon(entry.key == 'tea' ? Icons.emoji_food_beverage_rounded : _categoryIcon(entry.key),
                          color: AppTheme.gold, size: 44)
                      : Image.asset(asset, fit: BoxFit.contain, gaplessPlayback: true,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, __, ___) => Icon(_categoryIcon(entry.key), color: AppTheme.gold, size: 44)),
                  )),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 3),
                    child: Text(entry.value, textAlign: TextAlign.center, maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                  ),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 70,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.initialCategory == null
                ? (hi ? 'कैटेगरी एवं सेवाएँ' : 'Categories & Services')
                : (hi ? _categoryTitle(widget.initialCategory!) : _categoryTitle(widget.initialCategory!, english: true)),
            maxLines: 1,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
          ),
        ),
      ),
      body: ValueListenableBuilder<List<MenuItem>>(
        valueListenable: MenuItemStore.instance.items,
        builder: (context, all, _) {
          final available = all.where((item) => item.available &&
            (widget.initialCategory == null || item.categoryId == widget.initialCategory ||
              (widget.initialCategory == 'tea' &&
                (item.categoryId == 'beverages' || item.name.contains('चाय') || RegExp(r'\btea\b', caseSensitive: false).hasMatch(item.name))))).toList();
          final query = _query.trim().toLowerCase();
          final items = available.where((item) {
            return query.isEmpty ||
              '${item.name} ${item.description} ${item.categoryId}'.toLowerCase().contains(query);
          }).toList()
            ..sort((a, b) {
              final ai = catalogueDefaults.indexWhere((dish) => dish.name == a.name);
              final bi = catalogueDefaults.indexWhere((dish) => dish.name == b.name);
              if (ai < 0 && bi < 0) return a.name.compareTo(b.name);
              if (ai < 0) return 1;
              if (bi < 0) return -1;
              return ai.compareTo(bi);
            });

          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                sliver: SliverToBoxAdapter(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Row(children: [
                        Icon(Icons.restaurant_menu_rounded, color: AppTheme.gold, size: 29),
                        SizedBox(width: 9),
                        Expanded(child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(hi ? 'हर पसंद का शुद्ध स्वाद' : 'A flavour for every mood',
                            maxLines: 1,
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: .15)),
                        )),
                        SizedBox(width: 8),
                        Text('${available.length} डिश', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900, fontSize: 11)),
                      ]),
                    ),
                    if (widget.initialCategory == null && _query.trim().isEmpty) ...[
                      SizedBox(height: 12),
                      _categoryBanners(),
                      SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppTheme.forest, AppTheme.emerald, AppTheme.forest],
                          ),
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(color: AppTheme.gold, width: 1.2),
                          boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.14), blurRadius: 12, offset: Offset(0, 4))],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.auto_awesome_rounded, color: AppTheme.gold, size: 27),
                            SizedBox(width: 10),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  hi ? 'सेवाएं  •  कैटरिंग सर्विसेज' : 'SERVICES  •  CATERING SERVICES',
                                  maxLines: 1,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: .3),
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Icon(Icons.restaurant_menu_rounded, color: AppTheme.gold, size: 27),
                          ],
                        ),
                      ),
                      CateringServicesScreen(embedded: true),
                    ],
                    if (widget.initialCategory != null || _query.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 12, 2, 4),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(hi ? 'श्रेणी के अनुसार व्यंजन' : 'Dishes by category',
                          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900, fontSize: 16)),
                        Text('${items.length} ${hi ? 'मिले' : 'found'}',
                          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
                      ]),
                    ),
                  ],
                )),
              ),
              if (widget.initialCategory == null && _query.trim().isEmpty)
                SliverToBoxAdapter(child: SizedBox(height: 12))
              else if (widget.initialCategory != null && items.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => Column(children: [
                        _dishRow(context, items[index], hi),
                        Divider(height: 1),
                      ]),
                      childCount: items.length,
                    ),
                  ),
                )
              else if (items.isEmpty)
                SliverFillRemaining(hasScrollBody: false, child: Center(
                  child: Text(available.isEmpty
                    ? (hi ? 'अभी कोई डिश उपलब्ध नहीं है' : 'No dishes available')
                    : (hi ? 'कोई डिश नहीं मिली' : 'No matching dishes'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w800)),
                ))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                  sliver: SliverList(delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final groups = <String, List<MenuItem>>{};
                      for (final item in items) {
                        groups.putIfAbsent(item.categoryId, () => []).add(item);
                      }
                      final entries = groups.entries.toList();
                      final entry = entries[index];
                      final names = <String, String>{
                        'breakfast': 'इंडियन नाश्ता',
                        'indian': 'इंडियन फूड',
                        'fast_food': 'फास्ट फूड',
                        'chinese': 'चाइनीज',
                        'south_indian': 'साउथ इंडियन',
                        'snacks': 'स्नैक्स',
                        'chaat_street_food': 'चाट एवं स्ट्रीट फूड',
                        'paratha_kulcha': 'पराठा एवं कुलचा',
                      };
                      return Column(children: [
                        ExpansionTile(
                          initiallyExpanded: widget.initialCategory != null,
                          tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                          leading: Icon(_categoryIcon(entry.key), color: AppTheme.emerald),
                          title: Text(names[entry.key] ?? entry.key.replaceAll('_', ' '),
                            style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900)),
                          subtitle: Text('${entry.value.length} डिश',
                            style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
                          children: entry.value.map((item) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(children: [
                              _dishRow(context, item, hi),
                              Divider(height: 1),
                            ]),
                          )).toList(),
                        ),
                        Divider(height: 1),
                      ]);
                    },
                    childCount: items.map((item) => item.categoryId).toSet().length,
                  )),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: CustomerBottomNavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (index) {
          if (index == 1) return;
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            return;
          }
          final page = index == 2 ? CustomerOrdersScreen()
            : index == 3 ? MyShopScreen() : CartScreen();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
        },
      ),
    );
  }
}

class CustomerOrdersScreen extends StatelessWidget {
  CustomerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(actions: [IconButton(tooltip: 'ऑर्डर की स्थिति', icon: const Icon(Icons.track_changes), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerBookingStatusScreen())))], title: Text(hi ? 'मेरे ऑर्डर' : 'My Orders'),
      bottom: HaridwarWelcomePoster(title: 'आपकी भोजन यात्रा का रिकॉर्ड', subtitle: 'अपने पिछले ऑर्डर यहाँ देखें।')),
      body: FutureBuilder<List<CustomerPreviewOrder>>(
        future: CustomerOrderHistoryStore.instance.load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                hi ? 'ऑर्डर रिकॉर्ड अभी नहीं खुल सके। दोबारा प्रयास करें।' : 'Order records could not be loaded. Please try again.',
                textAlign: TextAlign.center,
              ),
            ));
          }
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 94, height: 94,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withOpacity(.17),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Icon(Icons.receipt_long_rounded,
                      color: AppTheme.emerald, size: 48),
                  ),
                  SizedBox(height: 20),
                  Text(hi ? 'अभी कोई ऑर्डर रिकॉर्ड नहीं है' : 'No order records yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 21, fontWeight: FontWeight.w900)),
                  SizedBox(height: 9),
                  Text(
                    hi
                      ? 'आपके पूरे किए गए ऐप-प्रीव्यू रिकॉर्ड यहाँ दिखाई देंगे।'
                      : 'Your completed in-app preview records will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.5),
                  ),
                  SizedBox(height: 22),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => CustomerMenuScreen())),
                    icon: Icon(Icons.restaurant_menu_rounded),
                    label: Text(hi ? 'मेन्यू देखें' : 'Explore menu'),
                  ),
                ]),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.adaptiveSurfaceColor, AppTheme.gold.withOpacity(.13)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.gold.withOpacity(.38)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline_rounded, color: AppTheme.emerald),
                  SizedBox(width: 9),
                  Expanded(child: Text(
                    hi
                      ? 'ये इसी मोबाइल में सेव हुए प्रीव्यू रिकॉर्ड हैं। ये वास्तविक दुकान के ऑर्डर, भुगतान की पुष्टि या लाइव ट्रैकिंग नहीं हैं।'
                      : 'These are preview records saved on this device. They are not real store orders, verified payments, or live tracking.',
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12, height: 1.45),
                  )),
                ]),
              ),
              SizedBox(height: 12),
              ...orders.map((order) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 2,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: AppTheme.gold.withOpacity(.32)),
                ),
                child: ExpansionTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  iconColor: AppTheme.emerald,
                  collapsedIconColor: AppTheme.adaptiveTextColor(AppTheme.muted),
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.adaptiveSurfaceColor,
                    child: Icon(Icons.receipt_long_rounded, color: AppTheme.emerald),
                  ),
                  title: Text('₹${order.total.toStringAsFixed(2)}',
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900)),
                  subtitle: Text(
                    '${order.createdAt.toLocal().toString().substring(0, 16)} · ${order.items.length} ${hi ? 'प्रकार' : 'items'}',
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withOpacity(.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(hi ? 'प्रीव्यू रिकॉर्ड' : 'PREVIEW RECORD',
                            style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald), fontSize: 10, fontWeight: FontWeight.w900)),
                        ),
                        SizedBox(height: 10),
                        ...order.items.map((line) {
                          final name = line['name'] as String? ?? '';
                          final quantity = line['quantity'] as int? ?? 0;
                          final lineTotal = (line['lineTotal'] as num?)?.toDouble() ?? 0;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              Expanded(child: Text('$name × $quantity')),
                              Text('₹${lineTotal.toStringAsFixed(2)}',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            ]),
                          );
                        }),
                        Divider(height: 20),
                        Text(hi ? 'पता: ${order.address}' : 'Address: ${order.address}',
                          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.4)),
                        SizedBox(height: 6),
                        Text(hi ? 'भुगतान नोट: ${order.paymentNote}' : 'Payment note: ${order.paymentNote}',
                          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.4)),
                      ]),
                    ),
                  ],
                ),
              )),
            ],
          );
        },
      ),

    );
  }
}

class CustomerProfileScreen extends StatelessWidget {
  CustomerProfileScreen({super.key});

  Future<Map<String, String?>> _loadCustomerProfile() async {
    const storage = FlutterSecureStorage();
    final user = FirebaseAuth.instance.currentUser;
    final values = await Future.wait<String?>([
      storage.read(key: 'swad_customer_profile_name_v1'),
      storage.read(key: 'swad_customer_profile_id_v1'),
      storage.read(key: 'swad_customer_profile_phone_v1'),
      storage.read(key: 'swad_customer_profile_dob_v1'),
      storage.read(key: 'swad_customer_profile_gender_v1'),
    ]);

    var name = values[0] ?? user?.displayName;
    var customerId = values[1];
    var phone = values[2];
    var dob = values[3];
    var gender = values[4];

    // Always request only the signed-in customer's own document. If Firestore
    // is not configured or temporarily unavailable, keep the secure local
    // profile cache so the profile screen remains usable.
    if (user != null) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('customers')
            .doc(user.uid)
            .get();
        if (snapshot.exists) {
          final data = snapshot.data() ?? <String, dynamic>{};
          final cloudName = data['name'];
          final cloudPhone = data['phone'];
          final cloudDob = data['dateOfBirth'];
          final cloudGender = data['gender'];
          final cloudNumber = data['customerNumber'];

          if (cloudName is String && cloudName.isNotEmpty) {
            name = cloudName;
            await storage.write(key: 'swad_customer_profile_name_v1', value: cloudName);
          }
          if (cloudPhone is String && cloudPhone.isNotEmpty) {
            phone = cloudPhone;
            await storage.write(key: 'swad_customer_profile_phone_v1', value: cloudPhone);
          }
          if (cloudDob is String && cloudDob.isNotEmpty) {
            dob = cloudDob;
            await storage.write(key: 'swad_customer_profile_dob_v1', value: cloudDob);
          }
          if (cloudGender is String && cloudGender.isNotEmpty) {
            gender = cloudGender;
            await storage.write(key: 'swad_customer_profile_gender_v1', value: cloudGender);
          }
          if (cloudNumber is int && cloudNumber > 0) {
            customerId = 'SKJ${cloudNumber.toString().padLeft(6, '0')}';
            await storage.write(key: 'swad_customer_profile_id_v1', value: customerId);
          }
        }
      } catch (error) {
        debugPrint('Customer profile cloud refresh unavailable: $error');
      }
    }

    return {
      'name': name,
      'id': customerId,
      'phone': phone,
      'dob': dob,
      'gender': gender,
      'email': user?.email,
    };
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'मेरा प्रोफाइल' : 'My Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.forest, AppTheme.emerald],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.gold.withOpacity(.62)),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.forest.withOpacity(.12),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(children: [
              CustomerProfileAvatar(size: 94),
              SizedBox(height: 12),
              FutureBuilder<Map<String, String?>>(
                future: _loadCustomerProfile(),
                builder: (context, snapshot) {
                  final profile = snapshot.data ?? {};
                  final name = profile['name'];
                  final customerId = profile['id'];
                  final email = profile['email'];
                  final phone = profile['phone'];
                  final dob = profile['dob'];
                  final gender = profile['gender'];
                  final isRegistered = customerId != null && customerId.isNotEmpty;
                  String displayDob = '';
                  if (dob != null && dob.isNotEmpty) {
                    final parsedDob = DateTime.tryParse(dob);
                    if (parsedDob != null) {
                      displayDob = '${parsedDob.day.toString().padLeft(2, '0')}/${parsedDob.month.toString().padLeft(2, '0')}/${parsedDob.year}';
                    }
                  }
                  return Column(children: [
                    Text(
                      name?.isNotEmpty == true
                          ? name!
                          : (hi ? 'स्वाद का जादू ग्राहक' : 'Swad Ka Jadu Customer'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                    ),
                    SizedBox(height: 5),
                    Text(
                      isRegistered
                          ? (hi ? 'पंजीकृत ग्राहक · $customerId' : 'Registered customer · $customerId')
                          : (hi ? 'पूर्वावलोकन खाता' : 'Preview account'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withOpacity(.78), fontSize: 13),
                    ),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                      ),
                    if (email?.isNotEmpty == true || phone?.isNotEmpty == true ||
                        displayDob.isNotEmpty || gender?.isNotEmpty == true) ...[
                      SizedBox(height: 8),
                      if (email?.isNotEmpty == true)
                        Text(email!, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(.82), fontSize: 12)),
                      if (phone?.isNotEmpty == true)
                        Text(phone!, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(.82), fontSize: 12)),
                      if (displayDob.isNotEmpty)
                        Text(hi ? 'जन्मतिथि: $displayDob' : 'Date of birth: $displayDob',
                          textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(.82), fontSize: 12)),
                      if (gender?.isNotEmpty == true)
                        Text(hi ? 'जेंडर: $gender' : 'Gender: $gender',
                          textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(.82), fontSize: 12)),
                    ],
                  ]);
                },
              ),
            ]),
          ),
          SizedBox(height: 18),
          Card(child: ListTile(
            leading: Icon(Icons.receipt_long_rounded, color: AppTheme.emerald),
            title: Text(hi ? 'मेरे ऑर्डर' : 'My orders'),
            subtitle: Text(hi ? 'अपने पिछले ऑर्डर और स्थिति देखें' : 'View your orders and status'),
            trailing: Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CustomerOrdersScreen())),
          )),
          Card(child: ListTile(
            leading: Icon(Icons.home_work_outlined, color: AppTheme.emerald),
            title: Text(hi ? 'प्रोफाइल का घर का स्थान' : 'Home location in profile'),
            subtitle: Text(hi ? 'वैकल्पिक — नक्शे पर चुनकर सेव करें' : 'Optional — select and save on the map'),
            trailing: Icon(Icons.map_outlined),
            onTap: () async {
              final user = FirebaseAuth.instance.currentUser;
              if (user == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('घर का स्थान सेव करने के लिए ग्राहक लॉगिन जरूरी है।')));
                return;
              }
              DeliveryLocation? initial;
              try {
                final doc = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
                final data = doc.data() ?? <String, dynamic>{};
                final lat = data['homeLatitude'];
                final lng = data['homeLongitude'];
                final address = data['homeAddress'];
                if (lat is num && lng is num) {
                  initial = DeliveryLocation(latitude: lat.toDouble(), longitude: lng.toDouble(),
                    address: address is String ? address : 'प्रोफाइल घर का स्थान');
                }
              } catch (_) {}
              if (!context.mounted) return;
              final selected = await Navigator.push<DeliveryLocation>(context,
                MaterialPageRoute(builder: (_) => MapLocationPickerScreen(
                  initialLocation: initial,
                  title: 'प्रोफाइल का घर का स्थान',
                )));
              if (selected == null || !context.mounted) return;
              try {
                await FirebaseFirestore.instance.collection('customers').doc(user.uid).update({
                  'homeAddress': selected.address,
                  'homeLatitude': selected.latitude,
                  'homeLongitude': selected.longitude,
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('प्रोफाइल का घर का स्थान सुरक्षित हो गया।')));
              } catch (error) {
                debugPrint('Profile home location save failed: $error');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('स्थान सेव नहीं हुआ। इंटरनेट और प्रोफाइल सेटिंग जाँचें।')));
              }
            },
          )),
          _CustomerProfilePreferences(),
          SizedBox(height: 14),
        ],
      ),
    );
  }
}

class CustomerSupportScreen extends StatefulWidget {
  CustomerSupportScreen({super.key});

  @override
  State<CustomerSupportScreen> createState() => _CustomerSupportScreenState();
}

class _CustomerSupportScreenState extends State<CustomerSupportScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _complaintController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _sending = false;
  bool _deletionInterviewActive = false;
  bool _deletionInterviewComplete = false;
  int _deletionQuestionIndex = 0;
  final List<String> _deletionAnswers = [];

  static const List<String> _deletionQuestionsHi = [
    '1/10. आप अपना खाता हटवाना क्यों चाहते हैं? कृपया मुख्य कारण बताइए।',
    '2/10. ऐप में किस समस्या या अनुभव के कारण आप यह निर्णय ले रहे हैं?',
    '3/10. क्या आपने इस समस्या के समाधान के लिए पहले ग्राहक सहायता से बात की है?',
    '4/10. यदि हमारी सहायता टीम आपकी समस्या हल कर दे, तो क्या आप खाता जारी रखना चाहेंगे?',
    '5/10. क्या आपके किसी ऑर्डर, बुकिंग या भुगतान से जुड़ा मामला अभी लंबित है? कृपया निजी/भुगतान विवरण यहाँ न लिखें।',
    '6/10. क्या आप समझते हैं कि यह केवल हटाने का अनुरोध होगा और मालिक की जाँच के बाद ही निर्णय होगा?',
    '7/10. क्या आप समझते हैं कि खाता हटने पर इस खाते से जुड़ी प्रोफाइल और सेव की गई जानकारी तक पहुँच प्रभावित हो सकती है?',
    '8/10. क्या आपके पास इस खाते के पंजीकृत Gmail तक पहुँच अभी भी है?',
    '9/10. क्या आपने अपनी जरूरत की कोई जानकारी सुरक्षित कर ली है, जिसे बाद में चाहिए हो सकती है?',
    '10/10. क्या आप स्वयं अपने खाते को हटाने का अनुरोध जमा करना चाहते हैं? कृपया केवल हाँ या नहीं लिखें।',
  ];
  static const List<String> _deletionQuestionsEn = [
    '1/10. Why would you like to request account deletion? Please share the main reason.',
    '2/10. Which app issue or experience led to this decision?',
    '3/10. Have you already contacted customer support to resolve this issue?',
    '4/10. If our support team resolves the issue, would you prefer to keep your account?',
    '5/10. Is any order, booking, or payment matter still pending? Do not share private or payment details here.',
    '6/10. Do you understand this is only a request and the owner will review it before any decision?',
    '7/10. Do you understand that deleting an account may affect access to its profile and saved information?',
    '8/10. Do you still have access to the Gmail address registered to this account?',
    '9/10. Have you saved any information you may need later?',
    '10/10. Do you personally want to submit an account deletion request? Please answer only Yes or No.',
  ];

  bool _isDeletionIntent(String value) => RegExp(r'(खाता|अकाउंट|account).*(हट|डिलीट|delete|बंद)|(हट|डिलीट|delete).*(खाता|अकाउंट|account)', caseSensitive: false).hasMatch(value);

  void _startDeletionInterview() {
    setState(() {
      _deletionInterviewActive = true;
      _deletionInterviewComplete = false;
      _deletionQuestionIndex = 0;
      _deletionAnswers.clear();
      _messages.add({'role': 'model', 'text': 'मैं आपकी बात समझ रहा हूँ। अनुरोध फॉर्म खोलने से पहले 10 सवाल एक-एक करके पूछे जाएँगे। पासवर्ड, OTP या भुगतान विवरण कभी न लिखें।'});
      _messages.add({'role': 'model', 'text': _deletionQuestionsHi[0]});
    });
    _scrollToBottom();
  }

  Future<void> _send() async {
    final prompt = _input.text.trim();
    if (prompt.isEmpty || _sending) return;
    _input.clear();
    if (!_deletionInterviewActive && _isDeletionIntent(prompt)) {
      setState(() => _messages.add({'role': 'user', 'text': prompt}));
      _startDeletionInterview();
      return;
    }
    final history = List<Map<String, String>>.from(_messages);
    final wasInInterview = _deletionInterviewActive;
    setState(() {
      _messages.add({'role': 'user', 'text': prompt});
      if (wasInInterview) _deletionAnswers.add(prompt);
      _sending = true;
    });
    _scrollToBottom();
    try {
      final geminiPrompt = wasInInterview
          ? 'ग्राहक ने खाता हटाने की पूर्व-जाँच के सवाल ${_deletionAnswers.length}/10 का उत्तर दिया है। उत्तर को संक्षेप में स्वीकार करें। कोई पासवर्ड, OTP, भुगतान या अतिरिक्त निजी जानकारी न माँगें। अगला सवाल ऐप स्वयं पूछेगा। उत्तर: $prompt'
          : prompt;
      final answer = await GeminiApiService.instance.sendCustomerMessage(geminiPrompt, history: history);
      if (mounted) setState(() => _messages.add({'role': 'model', 'text': answer}));
    } catch (e) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': e.toString().replaceFirst('Exception: ', '')}));
    } finally {
      if (mounted) {
        if (wasInInterview && _deletionInterviewActive) {
          if (_deletionAnswers.length == 10) {
            final finalAnswer = prompt.trim().toLowerCase();
            final confirmed = finalAnswer == 'हाँ' || finalAnswer == 'हां' || finalAnswer == 'जी हाँ' || finalAnswer == 'yes' || finalAnswer == 'y' || finalAnswer == 'confirm' || finalAnswer.startsWith('हाँ ') || finalAnswer.startsWith('हां ') || finalAnswer.startsWith('yes ');
            _deletionInterviewActive = false;
            if (confirmed) {
              _deletionInterviewComplete = true;
              _messages.add({'role': 'model', 'text': 'आपके 10 जवाब पूरे हो गए हैं। अब नीचे अनुरोध फॉर्म खोल सकते हैं। इससे खाता अपने-आप डिलीट नहीं होगा।'});
            } else {
              _deletionInterviewComplete = false;
              _deletionAnswers.clear();
              _messages.add({'role': 'model', 'text': 'अंतिम जवाब में स्पष्ट “हाँ” नहीं मिला, इसलिए अनुरोध फॉर्म नहीं खोला गया। आप चाहें तो बाद में फिर सहायता से बात कर सकते हैं।'});
            }
          } else {
            _deletionQuestionIndex = _deletionAnswers.length;
            final questions = Localizations.localeOf(context).languageCode == 'en' ? _deletionQuestionsEn : _deletionQuestionsHi;
            _messages.add({'role': 'model', 'text': questions[_deletionQuestionIndex]});
          }
        }
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _openDeletionRequest() {
    if (!_deletionInterviewComplete || _deletionAnswers.length != 10) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerAccountDeletionRequestScreen(interviewAnswers: List<String>.from(_deletionAnswers))));
  }

  Future<void> _createComplaint() async {
    final description = _complaintController.text.trim();
    if (description.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('कृपया शिकायत थोड़ी विस्तार से लिखें।')),
      );
      return;
    }
    final id = 'SKJ-${DateTime.now().millisecondsSinceEpoch}';
    final body = 'शिकायत आईडी: $id\n\nशिकायत का विवरण:\n$description\n\nकृपया इस शिकायत की जाँच करें।';
    final uri = Uri(
      scheme: 'mailto',
      path: 'swadkajaaduindia@gmail.com',
      query: Uri(queryParameters: {'subject': 'ग्राहक शिकायत $id', 'body': body}).query,
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (opened) {
      _complaintController.clear();
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('शिकायत ईमेल तैयार है'),
          content: Text('आपकी शिकायत आईडी $id है। ईमेल ऐप में भेजें दबाने के बाद ही शिकायत हमें प्राप्त होगी।'),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('ठीक है'))],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('शिकायत आईडी $id बनी है, लेकिन ईमेल ऐप नहीं खुला। कृपया swadkajaaduindia@gmail.com पर ईमेल करें।')),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _messageBubble(Map<String, String> message) {
    final role = message['role'];
    final isUser = role == 'user';
    final isError = role == 'error';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: 330),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.forest : (isError ? (AppTheme.isDarkMode ? Colors.black : Colors.red.shade50) : AppTheme.adaptiveSurfaceColor),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: isError ? Colors.red.shade200 : AppTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            isUser ? 'आप' : (isError ? 'सहायता संदेश' : 'स्वाद का जादू सहायता'),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: isUser ? Colors.white : (isError ? Colors.red.shade700 : AppTheme.adaptiveTextColor(AppTheme.emerald)),
              fontSize: 12,
            ),
          ),
          SizedBox(height: 6),
          SelectableText(
            message['text'] ?? '',
            style: TextStyle(color: isUser ? Colors.white : AppTheme.adaptiveTextColor(AppTheme.ink), height: 1.5),
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _complaintController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'ग्राहक सहायता' : 'Customer Support'),
        actions: [
          IconButton(
            tooltip: hi ? 'शिकायत दर्ज करें' : 'Submit complaint',
            icon: Icon(Icons.report_problem_outlined),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (sheetContext) => Padding(
                padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 20),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(hi ? 'अपनी शिकायत लिखें' : 'Write your complaint',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
                  SizedBox(height: 12),
                  TextField(
                    controller: _complaintController,
                    minLines: 3,
                    maxLines: 6,
                    decoration: InputDecoration(
                      hintText: hi ? 'समस्या का पूरा विवरण लिखें…' : 'Describe the issue…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _createComplaint();
                    },
                    icon: Icon(Icons.send_rounded),
                    label: Text(hi ? 'शिकायत ईमेल तैयार करें' : 'Prepare complaint email'),
                  ),
                  SizedBox(height: 6),
                  Text(
                    hi ? 'ईमेल भेजने के बाद ही शिकायत हमें प्राप्त होगी।' : 'We receive the complaint only after you send the email.',
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11),
                  ),
                ]),
              ),
            ),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.chat_bubble_rounded, color: AppTheme.emerald, size: 48),
                      SizedBox(height: 16),
                      Text(
                        hi ? 'नमस्ते! ऐप में मौजूद चीजों के बारे में पूछें।' : 'Ask about features available in the app.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      SizedBox(height: 8),
                      Text(
                        hi ? 'मेन्यू, उपलब्ध व्यंजन, कार्ट, पता, भुगतान और कैटरिंग की जानकारी यहाँ मिलेगी। शिकायत दर्ज करने के लिए ऊपर शिकायत बटन दबाएँ।'
                            : 'Ask about menu items, cart, address, payment and catering. Use the complaint button above to report an issue.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.5),
                      ),
                    ]),
                  ),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) => _messageBubble(_messages[index]),
                ),
        ),
        if (_deletionInterviewComplete)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: _openDeletionRequest,
              icon: Icon(Icons.assignment_outlined),
              label: Text(hi ? '10 सवाल पूरे · अनुरोध फॉर्म खोलें' : '10 answers complete · Open request form'),
            )),
          ),
        if (_sending)
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 9),
              Text('जवाब तैयार हो रहा है…', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
            ]),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: hi ? 'ऐप के बारे में सवाल लिखें…' : 'Ask about the app…',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: AppTheme.adaptiveSurfaceColor,
                  ),
                ),
              ),
              SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: Icon(Icons.send_rounded),
                style: IconButton.styleFrom(backgroundColor: AppTheme.forest, foregroundColor: Colors.white),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}


class HaridwarTravelGuideScreen extends StatelessWidget {
  HaridwarTravelGuideScreen({super.key});

  Future<void> _openMapSearch(String query) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _tripPlanStep({
    required IconData icon,
    required String title,
    required String detail,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.gold.withOpacity(.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.emerald, size: 20),
          ),
          SizedBox(width: 11),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(
                color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 13,
                fontWeight: FontWeight.w800)),
              SizedBox(height: 3),
              Text(detail, style: TextStyle(
                color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11, height: 1.45)),
            ],
          )),
        ],
      ),
    );
  }

  Widget _guideCard({
    required BuildContext context,
    required bool hi,
    required IconData icon,
    required String title,
    required String subtitle,
    required String detail,
    required String mapQuery,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.gold.withOpacity(.18),
          child: Icon(icon, color: AppTheme.emerald),
        ),
        title: Text(title, style: TextStyle(
          color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w800, fontSize: 14)),
        subtitle: Text(subtitle, style: TextStyle(
          color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(detail, style: TextStyle(
                  color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.5, fontSize: 12)),
                SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => _openMapSearch(mapQuery),
                    icon: Icon(Icons.map_outlined, size: 17),
                    label: Text(hi ? 'नक्शे पर देखें' : 'Explore on map'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'हरिद्वार यात्रा साथी' : 'Haridwar Travel Companion'),
        bottom: HaridwarWelcomePoster(
          title: 'हरिद्वार की पावन नगरी में आपका स्वागत है',
          subtitle: 'आपकी यात्रा मंगलमय हो — यात्री देवो भवः।',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.forest, AppTheme.emerald],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.gold.withOpacity(.7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.waves_rounded, color: AppTheme.gold, size: 34),
                SizedBox(height: 10),
                Text(
                  hi ? 'गंगा नगरी में आपका हार्दिक स्वागत है' :
                    'A heartfelt welcome to the city of the Ganga',
                  style: TextStyle(color: Colors.white,
                    fontSize: 19, fontWeight: FontWeight.w900, height: 1.3),
                ),
                SizedBox(height: 7),
                Text(
                  hi ? 'हरिद्वार के दर्शन, परंपराओं और स्थानीय अनुभवों को सम्मान और सावधानी के साथ जानें।' :
                    'Explore Haridwar’s sacred places, traditions and local experiences with respect and care.',
                  style: TextStyle(color: Colors.white.withOpacity(.84),
                    fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
          SizedBox(height: 18),
          Text(hi ? 'अपनी यात्रा की जानकारी पाएँ' : 'Explore your visit',
            style: Theme.of(context).textTheme.titleLarge),
          SizedBox(height: 10),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.waves_rounded,
            title: hi ? 'गंगा घाट और आरती' : 'Ganga ghats and aarti',
            subtitle: hi ? 'घाटों पर दर्शन और आरती की जानकारी' : 'Visit the riverfront and learn about aarti',
            detail: hi
              ? 'हर की पौड़ी सहित गंगा तट के घाटों पर जाते समय स्थानीय संकेतों और सुरक्षा निर्देशों का पालन करें। आरती का समय मौसम, पर्व और प्रशासनिक व्यवस्था के अनुसार बदल सकता है; जाने से पहले उसी दिन स्थानीय स्तर पर पुष्टि करें।'
              : 'Follow local signs and safety instructions at riverfront ghats, including Har Ki Pauri. Aarti timings may vary by season, festivals and local arrangements; confirm the schedule locally on the day of your visit.',
            mapQuery: 'Ganga ghats Haridwar',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.temple_hindu_rounded,
            title: hi ? 'मंदिर और दर्शन' : 'Temples and darshan',
            subtitle: hi ? 'मंदिरों की यात्रा की तैयारी' : 'Plan visits to local temples',
            detail: hi
              ? 'मंदिर में प्रवेश से पहले दर्शन का समय, प्रवेश नियम और विशेष पर्व की व्यवस्था जाँच लें। स्वच्छता बनाए रखें और पूजा-स्थल की स्थानीय परंपराओं का सम्मान करें।'
              : 'Check darshan hours, entry rules and festival arrangements before visiting. Keep the premises clean and respect local customs at each place of worship.',
            mapQuery: 'Temples in Haridwar',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.photo_camera_back_rounded,
            title: hi ? 'घूमने और देखने की जगहें' : 'Places to explore',
            subtitle: hi ? 'हरिद्वार के दर्शनीय स्थान खोजें' : 'Discover places around Haridwar',
            detail: hi
              ? 'अपनी रुचि और उपलब्ध समय के अनुसार स्थान चुनें। दूरी, खुलने का समय, प्रवेश शुल्क और पहुँचने का रास्ता निकलने से पहले नक्शे या संबंधित स्थान से जाँचें।'
              : 'Choose places based on your interests and available time. Verify distance, opening hours, entry fees and route on a map or with the venue before setting out.',
            mapQuery: 'Places to visit in Haridwar',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.train_rounded,
            title: hi ? 'रेलवे स्टेशन से रास्ता' : 'From the railway station',
            subtitle: hi ? 'स्टेशन से अपने गंतव्य तक पहुँचें' : 'Find a route from the station',
            detail: hi
              ? 'स्टेशन से होटल, घाट या मंदिर जाने से पहले नक्शे पर अपना सही गंतव्य चुनें। पैदल, ऑटो या अन्य उपलब्ध साधन का रास्ता और ताज़ा यातायात स्थिति स्वयं जाँचें।'
              : 'Before travelling from the station to your hotel, a ghat or a temple, select your exact destination on the map. Check walking, auto or other available routes and current traffic yourself.',
            mapQuery: 'Haridwar railway station',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.directions_bus_rounded,
            title: hi ? 'बस अड्डे से रास्ता' : 'From the bus stand',
            subtitle: hi ? 'बस से उतरने के बाद आगे की यात्रा' : 'Plan the next leg after your bus',
            detail: hi
              ? 'बस से उतरने के बाद अपने ठहरने के स्थान या दर्शनीय स्थल का नाम नक्शे में डालें। वाहन की उपलब्धता, किराया और प्रस्थान स्थान चालक या अधिकृत सेवा से पहले पूछ लें।'
              : 'After getting off the bus, enter your stay or attraction in the map. Confirm vehicle availability, fare and pickup point with the driver or an authorized service before travelling.',
            mapQuery: 'Haridwar bus stand',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.local_parking_rounded,
            title: hi ? 'पार्किंग और स्थानीय आवागमन' : 'Parking and local transport',
            subtitle: hi ? 'वाहन खड़ा करने और आगे जाने की जानकारी' : 'Look up parking and onward travel',
            detail: hi
              ? 'भीड़ या पर्व के दिनों में पार्किंग और यातायात व्यवस्था बदल सकती है। वाहन केवल निर्धारित पार्किंग में खड़ा करें और आगे पैदल या स्थानीय साधन से जाने के निर्देश मौके पर जाँचें।'
              : 'Parking and traffic arrangements can change on busy days and festivals. Use designated parking areas and check on-site instructions for walking or local transport.',
            mapQuery: 'Parking areas and local transport Haridwar',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.restaurant_rounded,
            title: hi ? 'शुद्ध शाकाहारी भोजन' : 'Pure vegetarian food',
            subtitle: hi ? 'यात्रा के बीच भोजन की योजना बनाएँ' : 'Plan meals during your visit',
            detail: hi
              ? 'भोजन चुनते समय सामग्री, उपलब्धता, कीमत और भोजन की तैयारी के बारे में सीधे भोजनालय से पुष्टि करें। ऐप में दिखाई गई जानकारी को अंतिम उपलब्धता की गारंटी न मानें।'
              : 'Confirm ingredients, availability, prices and preparation directly with the food provider. Information shown in an app should not be treated as a guarantee of current availability.',
            mapQuery: 'Pure vegetarian restaurants Haridwar',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.local_hospital_rounded,
            title: hi ? 'अस्पताल और स्वास्थ्य सहायता' : 'Hospitals and health support',
            subtitle: hi ? 'ज़रूरत पड़ने पर नज़दीकी चिकित्सा सहायता खोजें' : 'Find nearby medical assistance',
            detail: hi
              ? 'तबीयत खराब होने या चोट लगने पर नक्शे में नज़दीकी अस्पताल खोजें। जाने से पहले अस्पताल से उसकी उपलब्धता और सेवा की पुष्टि करें। गंभीर आपात स्थिति में स्थानीय आपातकालीन सेवा से तुरंत संपर्क करें।'
              : 'If you feel unwell or are injured, use the map to find a nearby hospital. Confirm availability and services with the hospital before travelling. In a serious emergency, contact local emergency services immediately.',
            mapQuery: 'Hospitals in Haridwar',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.medication_rounded,
            title: hi ? 'दवा की दुकानें' : 'Pharmacies',
            subtitle: hi ? 'नज़दीकी दवा की दुकान खोजें' : 'Find a nearby pharmacy',
            detail: hi
              ? 'दवा लेने से पहले दुकान खुली होने और आवश्यक दवा उपलब्ध होने की पुष्टि फोन पर कर लें। डॉक्टर की सलाह वाली दवा बिना चिकित्सकीय सलाह के न बदलें।'
              : 'Before visiting, call to confirm that the pharmacy is open and has the medicine you need. Do not change prescribed medicines without medical advice.',
            mapQuery: 'Pharmacies in Haridwar',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.volunteer_activism_rounded,
            title: hi ? 'भंडारा और लंगर सेवा' : 'Bhandara and langar service',
            subtitle: hi ? 'समूह भोजन और सेवा आयोजन की जानकारी' : 'Information for group meals and seva',
            detail: hi
              ? 'धार्मिक आयोजन, भंडारा, लंगर या समूह भोजन की योजना हो तो स्थान, तिथि, लोगों की संख्या और सेवा की जरूरतें पहले तय करें। आयोजन स्थल और स्थानीय अनुमति की पुष्टि स्वयं करें।'
              : 'For a religious gathering, bhandara, langar or group meal, plan the venue, date, guest count and service needs in advance. Confirm venue arrangements and any local permissions yourself.',
            mapQuery: 'Community halls and dharamshalas Haridwar',
          ),
          _guideCard(
            context: context,
            hi: hi,
            icon: Icons.health_and_safety_rounded,
            title: hi ? 'यात्रा में सुरक्षा और सावधानी' : 'Travel safety',
            subtitle: hi ? 'अपनी और परिवार की सुरक्षा का ध्यान रखें' : 'Keep yourself and your family safe',
            detail: hi
              ? 'नदी में केवल सुरक्षित और अनुमत स्थानों पर ही जाएँ; तेज बहाव या गहरे पानी में न उतरें। बच्चों को पास रखें, कीमती सामान सँभालें और प्रशासन/पुलिस के निर्देशों का पालन करें। आपात स्थिति में स्थानीय आपातकालीन सेवाओं से संपर्क करें।'
              : 'Enter the river only at designated safe areas; avoid strong currents and deep water. Keep children close, secure valuables and follow instructions from local authorities and police. Contact local emergency services if needed.',
            mapQuery: 'Police stations Haridwar',
          ),
          SizedBox(height: 18),
          Text(
            hi ? 'पहली बार हरिद्वार आए हैं? यात्रा ऐसे सँवारें' :
              'First time in Haridwar? Plan your day',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  _tripPlanStep(
                    icon: Icons.wb_sunny_rounded,
                    title: hi ? 'यात्रा की शुरुआत' : 'Begin your visit',
                    detail: hi
                      ? 'अपने ठहरने के स्थान से घाट तक का रास्ता और स्थानीय भीड़ की स्थिति देखकर निकलें।'
                      : 'Check the route from your stay to the riverfront and local crowd conditions before leaving.',
                  ),
                  _tripPlanStep(
                    icon: Icons.temple_hindu_rounded,
                    title: hi ? 'दर्शन और भ्रमण' : 'Darshan and sightseeing',
                    detail: hi
                      ? 'अपनी पसंद के मंदिर और दर्शनीय स्थल चुनें। दर्शन के समय और प्रवेश नियम पहले जाँचें।'
                      : 'Choose temples and attractions that suit your interests. Verify darshan hours and entry rules first.',
                  ),
                  _tripPlanStep(
                    icon: Icons.restaurant_rounded,
                    title: hi ? 'भोजन और विश्राम' : 'Food and rest',
                    detail: hi
                      ? 'भोजन, पानी और आराम के लिए पर्याप्त समय रखें। भोजनालय की उपलब्धता और कीमत की पुष्टि करें।'
                      : 'Allow enough time for meals, water and rest. Confirm food availability and prices.',
                  ),
                  _tripPlanStep(
                    icon: Icons.waves_rounded,
                    title: hi ? 'शाम की गंगा आरती' : 'Evening Ganga aarti',
                    detail: hi
                      ? 'आरती में शामिल होने से पहले उसी दिन का समय, घाट की स्थिति और प्रशासन के निर्देश पता करें।'
                      : 'Before attending aarti, check the day’s schedule, ghat conditions and local authority guidance.',
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.adaptiveSurfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.gold.withOpacity(.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.checklist_rounded, color: AppTheme.emerald),
                  SizedBox(width: 8),
                  Expanded(child: Text(
                    hi ? 'निकलने से पहले यह ज़रूर जाँचें' : 'Before you head out',
                    style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest),
                      fontWeight: FontWeight.w900, fontSize: 14),
                  )),
                ]),
                SizedBox(height: 8),
                ...[
                  hi ? 'मोबाइल और ज़रूरी संपर्क नंबर साथ रखें।' : 'Keep your phone and important contacts handy.',
                  hi ? 'आरामदायक जूते और मौसम के अनुसार कपड़े पहनें।' : 'Wear comfortable footwear and weather-appropriate clothes.',
                  hi ? 'बच्चों और बुज़ुर्गों के लिए विश्राम का समय रखें।' : 'Plan breaks for children and older family members.',
                  hi ? 'नदी और भीड़-भाड़ वाले स्थानों पर सुरक्षा निर्देश मानें।' : 'Follow safety instructions near the river and in crowded areas.',
                  hi ? 'वापसी का रास्ता और वाहन की व्यवस्था पहले देख लें।' : 'Check your return route and transport arrangements in advance.',
                ].map((item) => Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_outline_rounded,
                        color: AppTheme.emerald, size: 17),
                      SizedBox(width: 8),
                      Expanded(child: Text(item, style: TextStyle(
                        color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12, height: 1.4))),
                    ],
                  ),
                )),
              ],
            ),
          ),
          SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.gold.withOpacity(.14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.gold.withOpacity(.35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: AppTheme.emerald),
                SizedBox(width: 9),
                Expanded(child: Text(
                  hi
                    ? 'महत्वपूर्ण: यह सामान्य यात्रा मार्गदर्शिका है। आरती के समय, मंदिर खुलने के घंटे, रास्ते, शुल्क और स्थानीय सुविधाएँ बदल सकती हैं। निकलने से पहले ताज़ा जानकारी की पुष्टि अवश्य करें।'
                    : 'Important: This is a general travel guide. Aarti schedules, temple hours, routes, fees and local facilities can change. Always verify current details before travelling.',
                  style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted),
                    fontSize: 11, height: 1.5),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class CustomerAccountDeletionRequestScreen extends StatefulWidget {
  CustomerAccountDeletionRequestScreen({super.key, this.interviewAnswers = const []});
  final List<String> interviewAnswers;

  @override
  State<CustomerAccountDeletionRequestScreen> createState() => _CustomerAccountDeletionRequestScreenState();
}

class _CustomerAccountDeletionRequestScreenState extends State<CustomerAccountDeletionRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _customerId = TextEditingController();
  final _reason = TextEditingController();
  bool _openingEmail = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _customerId.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _prepareRequest() async {
    if (!_formKey.currentState!.validate() || _openingEmail) return;
    setState(() => _openingEmail = true);
    final requestId = 'SKJ-DEL-${DateTime.now().millisecondsSinceEpoch}';
    final body = [
      'खाता हटाने का अनुरोध',
      'अनुरोध आईडी: $requestId',
      'ग्राहक का नाम: ${_name.text.trim()}',
      'पंजीकृत मोबाइल: ${_phone.text.trim()}',
      'ईमेल: ${_email.text.trim()}',
      'ग्राहक आईडी (यदि उपलब्ध): ${_customerId.text.trim().isEmpty ? 'नहीं दी गई' : _customerId.text.trim()}',
      'खाता हटाने का कारण:',
      _reason.text.trim(),
      '',
      'सहायता बॉक्स के 10 पूर्व-जाँच जवाब:',
      ...widget.interviewAnswers.asMap().entries.map((entry) => '${entry.key + 1}. ${entry.value}'),
      '',
      'कृपया पहचान और अनुरोध की जाँच करके आवश्यक निर्णय लें। यह ईमेल केवल अनुरोध है; इससे खाता अपने-आप नहीं हटेगा।',
    ].join('\n');
    final uri = Uri(
      scheme: 'mailto',
      path: 'swadkajaaduindia@gmail.com',
      query: Uri(queryParameters: {
        'subject': 'खाता हटाने का अनुरोध $requestId',
        'body': body,
      }).query,
    );
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (opened) {
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('ईमेल तैयार है'),
            content: Text('ईमेल ऐप में भेजें दबाने के बाद ही अनुरोध हमें मिलेगा। खाता इस फॉर्म से नहीं हटेगा; जाँच और निर्णय मालिक द्वारा अलग से किया जाएगा।'),
            actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text('ठीक है'))],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ईमेल ऐप नहीं खुला। कृपया swadkajaaduindia@gmail.com पर अनुरोध भेजें।')),
        );
      }
    } finally {
      if (mounted) setState(() => _openingEmail = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('खाता हटाने का अनुरोध')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            HaridwarWelcomePoster(
              title: 'आपकी जानकारी सुरक्षित रहे',
              subtitle: 'खाता हटाने के अनुरोध की जाँच मालिक द्वारा की जाएगी।',
            ),
            SizedBox(height: 14),
            Text(
              'कृपया सभी जरूरी जानकारी और खाता हटाने का कारण भरें। यह अनुरोध है, तत्काल खाता हटाने की सुविधा नहीं।',
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.5),
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: 'पूरा नाम'),
              validator: (value) => value == null || value.trim().length < 2 ? 'अपना पूरा नाम भरें।' : null,
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: InputDecoration(labelText: 'पंजीकृत मोबाइल नंबर', prefixText: '+91  ', counterText: ''),
              validator: (value) => value == null || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(value.trim()) ? 'सही 10 अंकों का मोबाइल नंबर भरें।' : null,
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: 'संपर्क ईमेल'),
              validator: (value) => value == null || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim()) ? 'सही ईमेल पता भरें।' : null,
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _customerId,
              decoration: InputDecoration(labelText: 'ग्राहक आईडी (यदि मिली हो)'),
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _reason,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(labelText: 'खाता हटाने का कारण', hintText: 'कृपया कारण विस्तार से लिखें।'),
              validator: (value) => value == null || value.trim().length < 10 ? 'कम-से-कम 10 अक्षरों में कारण लिखें।' : null,
            ),
            SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _openingEmail ? null : _prepareRequest,
              icon: _openingEmail ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.email_outlined),
              label: Text('अनुरोध ईमेल तैयार करें'),
            ),
            SizedBox(height: 10),
            Text(
              'ध्यान दें: ईमेल ऐप में स्वयं भेजना जरूरी है। इस अनुरोध से खाता अपने-आप नहीं मिटेगा। अभी ऐप में वास्तविक पंजीकृत खाते और स्थायी ग्राहक आईडी की व्यवस्था सक्रिय नहीं है।',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerProfilePreferences extends StatefulWidget {
  @override
  State<_CustomerProfilePreferences> createState() => _CustomerProfilePreferencesState();
}

class _CustomerProfilePreferencesState extends State<_CustomerProfilePreferences> {
  String? gender;
  String mobile = '';
  String upi = '';
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
      final data = doc.data() ?? <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        gender = data['gender'] is String ? data['gender'] as String : null;
        mobile = data['alternateMobile'] is String ? data['alternateMobile'] as String : '';
        upi = data['rewardUpiId'] is String ? data['rewardUpiId'] as String : '';
        loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => loaded = false);
    }
  }

  Future<void> _edit(String field, bool hi) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final controller = TextEditingController(text: field == 'alternateMobile' ? mobile : upi);
    String? selected = gender;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text(field == 'gender' ? (hi ? 'जेंडर' : 'Gender') : field == 'alternateMobile' ? (hi ? 'वैकल्पिक मोबाइल' : 'Alternate mobile') : (hi ? 'लाभ के लिए UPI ID' : 'UPI ID for rewards')),
        content: field == 'gender'
          ? Column(mainAxisSize: MainAxisSize.min, children: [
              for (final option in ['महिला', 'पुरुष', 'ट्रांसजेंडर'])
                RadioListTile<String>(title: Text(hi ? option : (option == 'महिला' ? 'Female' : option == 'पुरुष' ? 'Male' : 'Transgender')), value: option, groupValue: selected, onChanged: (v) => setDialogState(() => selected = v)),
            ])
          : TextField(controller: controller, keyboardType: field == 'alternateMobile' ? TextInputType.phone : TextInputType.emailAddress,
              decoration: InputDecoration(hintText: field == 'alternateMobile' ? (hi ? 'वैकल्पिक मोबाइल नंबर' : 'Optional mobile number') : 'name@bank')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(hi ? 'रद्द' : 'Cancel')),
          TextButton(onPressed: () {
            final value = field == 'gender' ? selected ?? '' : controller.text.trim();
            if (field == 'alternateMobile' && value.isNotEmpty && !RegExp(r'^\+?[0-9]{10,15}$').hasMatch(value)) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hi ? 'सही मोबाइल नंबर लिखें' : 'Enter a valid mobile number')));
              return;
            }
            if (field == 'rewardUpiId' && value.isNotEmpty && !RegExp(r'^[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+$').hasMatch(value)) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hi ? 'सही UPI ID लिखें' : 'Enter a valid UPI ID')));
              return;
            }
            Navigator.pop(dialogContext, value);
          }, child: Text(hi ? 'सेव करें' : 'Save')),
        ],
      )),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    try {
      await FirebaseFirestore.instance.collection('customers').doc(user.uid).update({field: result});
      if (!mounted) return;
      setState(() {
        if (field == 'gender') gender = result;
        if (field == 'alternateMobile') mobile = result;
        if (field == 'rewardUpiId') upi = result;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hi ? 'जानकारी सेव हो गई' : 'Saved')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hi ? 'सेव नहीं हुआ, फिर कोशिश करें' : 'Could not save; please try again')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Column(children: [
      Card(child: ListTile(leading: Icon(Icons.person_outline), title: Text(hi ? 'जेंडर' : 'Gender'), subtitle: Text(gender?.isNotEmpty == true ? gender! : (hi ? 'वैकल्पिक' : 'Optional')), onTap: () => _edit('gender', hi))),
      Card(child: ListTile(leading: Icon(Icons.phone_outlined), title: Text(hi ? 'वैकल्पिक मोबाइल नंबर' : 'Alternate mobile number'), subtitle: Text(mobile.isEmpty ? (hi ? 'वैकल्पिक' : 'Optional') : mobile), onTap: () => _edit('alternateMobile', hi))),
      Card(child: ListTile(leading: Icon(Icons.account_balance_wallet_outlined), title: Text(hi ? 'लाभ के लिए UPI ID' : 'UPI ID for rewards'), subtitle: Text(upi.isEmpty ? (hi ? 'वैकल्पिक' : 'Optional') : upi), onTap: () => _edit('rewardUpiId', hi))),
      if (!loaded) TextButton(onPressed: _load, child: Text(hi ? 'प्रोफाइल जानकारी फिर लोड करें' : 'Reload profile information')),
    ]);
  }
}


// SWAD KA JADU My Shop: a curated discovery hub for third-party marketplaces.
// Checkout, payment and delivery remain with the selected marketplace until
// official merchant/catalogue integrations are configured.
class MyShopScreen extends StatefulWidget {
  const MyShopScreen({super.key});

  @override
  State<MyShopScreen> createState() => _MyShopScreenState();
}

class _MyShopScreenState extends State<MyShopScreen> {
  String _query = '';

  static const _categories = <({String title, String subtitle, IconData icon, String search})>[
    (title: 'किराना और राशन', subtitle: 'दैनिक जरूरतों का सामान', icon: Icons.shopping_basket_rounded, search: 'grocery daily essentials'),
    (title: 'फल और सब्जियां', subtitle: 'ताजे फल, सब्जियां और सलाद', icon: Icons.eco_rounded, search: 'fresh fruits vegetables'),
    (title: 'डेयरी और पेय', subtitle: 'दूध, डेयरी और ड्रिंक्स', icon: Icons.local_drink_rounded, search: 'dairy milk beverages'),
    (title: 'स्नैक्स और पैक्ड फूड', subtitle: 'नाश्ता और पैक्ड खाने-पीने का सामान', icon: Icons.fastfood_rounded, search: 'snacks packaged food'),
    (title: 'घर की सफाई', subtitle: 'क्लीनिंग और होम केयर', icon: Icons.cleaning_services_rounded, search: 'home cleaning household supplies'),
    (title: 'किचन और डाइनिंग', subtitle: 'किचन टूल्स और बर्तन', icon: Icons.kitchen_rounded, search: 'kitchen utensils cookware dining'),
    (title: 'मोबाइल और एक्सेसरीज़', subtitle: 'फोन, कवर और चार्जर', icon: Icons.phone_android_rounded, search: 'mobile phones accessories'),
    (title: 'इलेक्ट्रॉनिक्स', subtitle: 'गैजेट्स और इलेक्ट्रॉनिक सामान', icon: Icons.devices_other_rounded, search: 'electronics gadgets'),
    (title: 'पुरुषों के कपड़े', subtitle: 'फैशन और रोजमर्रा के कपड़े', icon: Icons.man_rounded, search: 'mens clothing fashion'),
    (title: 'महिलाओं के कपड़े', subtitle: 'एथनिक और वेस्टर्न वियर', icon: Icons.woman_rounded, search: 'womens clothing ethnic western'),
    (title: 'बच्चों के कपड़े', subtitle: 'बच्चों का फैशन', icon: Icons.child_care_rounded, search: 'kids clothing'),
    (title: 'जूते और चप्पल', subtitle: 'हर उम्र के लिए फुटवियर', icon: Icons.hiking_rounded, search: 'footwear shoes slippers'),
    (title: 'ब्यूटी और पर्सनल केयर', subtitle: 'ग्रूमिंग और रोजमर्रा की देखभाल', icon: Icons.spa_rounded, search: 'beauty personal care grooming'),
    (title: 'होम डेकोर और फर्नीचर', subtitle: 'घर सजाने का सामान', icon: Icons.weekend_rounded, search: 'home decor furniture'),
    (title: 'बुक्स और स्टेशनरी', subtitle: 'किताबें, कॉपी और ऑफिस सप्लाई', icon: Icons.menu_book_rounded, search: 'books stationery office supplies'),
    (title: 'खिलौने और गेम्स', subtitle: 'बच्चों के खिलौने और गेम', icon: Icons.toys_rounded, search: 'toys games'),
    (title: 'स्पोर्ट्स और फिटनेस', subtitle: 'खेल और फिटनेस का सामान', icon: Icons.sports_cricket_rounded, search: 'sports fitness equipment'),
    (title: 'पूजा और धार्मिक सामग्री', subtitle: 'पूजा-पाठ और त्योहारों का सामान', icon: Icons.temple_hindu_rounded, search: 'puja pooja religious items'),
  ];

  Future<void> _openMarketplace(String site, String search) async {
    final encoded = Uri.encodeComponent(search);
    final url = site == 'Amazon'
        ? 'https://www.amazon.in/s?k=$encoded'
        : site == 'Flipkart'
            ? 'https://www.flipkart.com/search?q=$encoded'
            : site == 'Meesho'
                ? 'https://www.meesho.com/search?q=$encoded'
                : site == 'JioMart'
                    ? 'https://www.jiomart.com/search/$encoded'
                    : 'https://www.bigbasket.com/ps/?q=$encoded';
    final uri = Uri.parse(url);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('यह शॉपिंग साइट अभी नहीं खुल सकी।')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('इंटरनेट या ब्राउज़र उपलब्ध नहीं है।')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _categories.where((item) =>
      '${item.title} ${item.subtitle} ${item.search}'.toLowerCase().contains(_query.trim().toLowerCase())).toList();
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'माय शॉप' : 'My Shop'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(17, 20, 17, 18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFF123D2B), Color(0xFF168052), Color(0xFF8B5B16)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.gold, width: 1.3),
              ),
              child: Column(children: [
                const Icon(Icons.storefront_rounded, color: Color(0xFFFFD66B), size: 42),
                const SizedBox(height: 7),
                Text(hi ? 'SWAD KA JADU • MY SHOP' : 'SWAD KA JADU • MY SHOP',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: .5)),
                const SizedBox(height: 5),
                Text(hi ? 'हर जरूरत की खरीदारी, एक ही जगह से खोजें' : 'Discover everyday shopping, all in one place',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 13),
            TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: hi ? 'सामान या कैटेगरी खोजें' : 'Search products or categories',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 13),
            Row(children: [
              const Icon(Icons.grid_view_rounded, color: AppTheme.emerald),
              const SizedBox(width: 8),
              Text(hi ? 'सभी शॉपिंग कैटेगरी' : 'All shopping categories',
                style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 17, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 9),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: 142,
              ),
              itemBuilder: (context, index) {
                final item = filtered[index];
                final grocery = index == 0 || item.search.contains('fruits') || item.search.contains('dairy') || item.search.contains('snacks') || item.search.contains('grocery');
                return Container(
                  decoration: BoxDecoration(
                    color: AppTheme.adaptiveSurfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.gold.withOpacity(.48)),
                    boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.05), blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  padding: const EdgeInsets.all(11),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppTheme.emerald.withOpacity(.10), borderRadius: BorderRadius.circular(11)),
                        child: Icon(item.icon, color: AppTheme.emerald, size: 22),
                      ),
                      const Spacer(),
                      const Icon(Icons.open_in_new_rounded, size: 15, color: AppTheme.muted),
                    ]),
                    const SizedBox(height: 7),
                    Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900, fontSize: 13)),
                    const SizedBox(height: 2),
                    Expanded(child: Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 10, height: 1.2))),
                    SizedBox(
                      width: double.infinity, height: 29,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                        onPressed: () => _openMarketplace(grocery ? 'JioMart' : 'Amazon', item.search),
                        child: Text(hi ? 'सामान देखें' : 'Shop now'),
                      ),
                    ),
                  ]),
                );
              },
            ),
            if (filtered.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('कोई कैटेगरी नहीं मिली'))),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.gold.withOpacity(.4))),
              child: Text(
                hi
                  ? 'अभी यह माय शॉप बड़े शॉपिंग प्लेटफॉर्म पर सामान खोजने की सुविधा देता है। ऑर्डर, भुगतान और डिलीवरी चुनी गई साइट के नियमों के अनुसार होंगे। आगे चलकर आधिकारिक सप्लायर और कैटलॉग जुड़ने पर खरीदारी को स्वाद का जादू के भीतर लाया जा सकेगा।'
                  : 'My Shop currently helps you discover products on major shopping platforms. Checkout, payment and delivery follow the selected platform. In-app ordering can be added after official supplier and catalogue integrations are available.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11, height: 1.4),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomerBottomNavigationBar(
        selectedIndex: 3,
        onDestinationSelected: (index) {
          if (index == 3) return;
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            return;
          }
          final page = index == 1 ? CustomerMenuScreen()
            : index == 2 ? CustomerOrdersScreen() : CartScreen();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => page), (route) => route.isFirst);
        },
      ),
    );
  }
}
