import 'package:flutter/material.dart';

void main() {
  runApp(const SwadKaJaduUiApp());
}

enum AppUiScreen {
  splashWelcome,
  home,
  categories,
  menu,
  searchFilter,
  foodDetails,
  cart,
  quantityControls,
  orderSummary,
  profile,
  orderHistory,
  support,
}

class FoodCategory {
  final String id;
  final String hi;
  final String en;
  final IconData icon;
  final Color tint;

  const FoodCategory({
    required this.id,
    required this.hi,
    required this.en,
    required this.icon,
    required this.tint,
  });
}

class FoodItem {
  final String id;
  final String nameHi;
  final String nameEn;
  final String categoryId;
  final int priceInr;
  final String prepTime;
  final String servesText;
  final String descHi;
  final String descEn;
  final IconData visualIcon;
  final Color bannerColor;

  const FoodItem({
    required this.id,
    required this.nameHi,
    required this.nameEn,
    required this.categoryId,
    required this.priceInr,
    required this.prepTime,
    required this.servesText,
    required this.descHi,
    required this.descEn,
    required this.visualIcon,
    required this.bannerColor,
  });

  String title(bool isHindi) => isHindi ? nameHi : nameEn;
  String description(bool isHindi) => isHindi ? descHi : descEn;
}

class SampleOrderPreview {
  final String refCode;
  final String dateLabel;
  final String itemsSummaryHi;
  final String itemsSummaryEn;
  final int totalInr;
  final String uiStateLabelHi;
  final String uiStateLabelEn;

  const SampleOrderPreview({
    required this.refCode,
    required this.dateLabel,
    required this.itemsSummaryHi,
    required this.itemsSummaryEn,
    required this.totalInr,
    required this.uiStateLabelHi,
    required this.uiStateLabelEn,
  });
}

/// Future extension hook for upcoming Owner/Admin architecture.
/// No admin button or admin label is exposed in the customer interface.
class FutureOwnerModuleAnchor {
  final bool readyForExtension;
  const FutureOwnerModuleAnchor({this.readyForExtension = true});
}

class SwadKaJaduUiApp extends StatefulWidget {
  const SwadKaJaduUiApp({super.key});

  @override
  State<SwadKaJaduUiApp> createState() => _SwadKaJaduUiAppState();
}

class _SwadKaJaduUiAppState extends State<SwadKaJaduUiApp> {
  static const Color _primarySaffron = Color(0xFFC84B11);
  static const Color _surfaceIvory = Color(0xFFFFFBF5);
  static const Color _vegGreen = Color(0xFF2E7D32);

  final FutureOwnerModuleAnchor _ownerModuleAnchor =
      const FutureOwnerModuleAnchor();

  bool _isHindi = true;
  AppUiScreen _currentScreen = AppUiScreen.splashWelcome;
  String _selectedCategoryId = 'all';
  String _selectedFoodId = 'f1';
  String _searchQuery = '';
  final Map<String, int> _cartQty = <String, int>{
    'f1': 1,
    'f5': 1,
  };

  final TextEditingController _searchController = TextEditingController();

  static const List<FoodCategory> _categories = <FoodCategory>[
    FoodCategory(
      id: 'all',
      hi: 'सभी शाकाहारी',
      en: 'All Veg',
      icon: Icons.eco,
      tint: Color(0xFFE8F5E9),
    ),
    FoodCategory(
      id: 'breakfast',
      hi: 'भारतीय नाश्ता',
      en: 'Indian Breakfast',
      icon: Icons.wb_sunny_outlined,
      tint: Color(0xFFFFF3E0),
    ),
    FoodCategory(
      id: 'meals',
      hi: 'भारतीय भोजन',
      en: 'Indian Meals',
      icon: Icons.rice_bowl,
      tint: Color(0xFFFBE9E7),
    ),
    FoodCategory(
      id: 'fast_food',
      hi: 'फास्ट फूड',
      en: 'Fast Food',
      icon: Icons.lunch_dining,
      tint: Color(0xFFFFF8E1),
    ),
    FoodCategory(
      id: 'snacks',
      hi: 'स्नैक्स',
      en: 'Snacks',
      icon: Icons.bakery_dining,
      tint: Color(0xFFEFEBE9),
    ),
    FoodCategory(
      id: 'chinese',
      hi: 'चाइनीज',
      en: 'Chinese',
      icon: Icons.ramen_dining,
      tint: Color(0xFFE8EAF6),
    ),
    FoodCategory(
      id: 'south_indian',
      hi: 'साउथ इंडियन',
      en: 'South Indian',
      icon: Icons.set_meal,
      tint: Color(0xFFE0F2F1),
    ),
  ];

  static const List<FoodItem> _foods = <FoodItem>[
    FoodItem(
      id: 'f1',
      nameHi: 'शाही पनीर व बटर नान',
      nameEn: 'Shahi Paneer & Butter Naan',
      categoryId: 'meals',
      priceInr: 240,
      prepTime: '20–25 min',
      servesText: '1–2',
      descHi: 'मखमली टमाटर-काजू ग्रेवी में पका नरम पनीर और गरम बटर नान।',
      descEn: 'Soft cottage cheese simmered in rich tomato-cashew gravy with warm butter naan.',
      visualIcon: Icons.soup_kitchen,
      bannerColor: Color(0xFFFFE0B2),
    ),
    FoodItem(
      id: 'f2',
      nameHi: 'आलू प्याज़ पराठा थाली',
      nameEn: 'Aloo Pyaz Paratha Platter',
      categoryId: 'breakfast',
      priceInr: 120,
      prepTime: '15–20 min',
      servesText: '1',
      descHi: 'तवे पर सिका मसालेदार पराठा, ताज़ा दही, अचार और मक्खन के साथ।',
      descEn: 'Griddle-roasted spiced paratha served with fresh curd, pickle, and butter.',
      visualIcon: Icons.breakfast_dining,
      bannerColor: Color(0xFFFFF3CD),
    ),
    FoodItem(
      id: 'f3',
      nameHi: 'क्रिस्पी वेज बर्गर कॉम्बो',
      nameEn: 'Crispy Veg Burger Combo',
      categoryId: 'fast_food',
      priceInr: 145,
      prepTime: '12–18 min',
      servesText: '1',
      descHi: 'करारी वेज पैटी, ताज़ा सलाद और खास सॉस के साथ संतुलित बर्गर।',
      descEn: 'Crispy vegetable patty layered with fresh greens and signature house sauce.',
      visualIcon: Icons.fastfood,
      bannerColor: Color(0xFFFFECB3),
    ),
    FoodItem(
      id: 'f4',
      nameHi: 'खस्ता समोसा व चटनी',
      nameEn: 'Crispy Samosa & Chutney',
      categoryId: 'snacks',
      priceInr: 60,
      prepTime: '10–15 min',
      servesText: '2 pcs',
      descHi: 'चटपटे आलू-मटर मसाले से भरा सुनहरा समोसा, पुदीना व इमली चटनी के साथ।',
      descEn: 'Golden pastry stuffed with spiced potato-peas, served with mint and tamarind chutney.',
      visualIcon: Icons.tapas,
      bannerColor: Color(0xFFD7CCC8),
    ),
    FoodItem(
      id: 'f5',
      nameHi: 'वेज हक्का नूडल्स',
      nameEn: 'Veg Hakka Noodles',
      categoryId: 'chinese',
      priceInr: 160,
      prepTime: '15–20 min',
      servesText: '1–2',
      descHi: 'तेज़ आँच पर टॉस किए गए नूडल्स और क्रंची शिमला मिर्च, गाजर व पत्तागोभी।',
      descEn: 'Wok-tossed noodles with crisp bell peppers, carrots, and cabbage.',
      visualIcon: Icons.ramen_dining,
      bannerColor: Color(0xFFC5CAE9),
    ),
    FoodItem(
      id: 'f6',
      nameHi: 'मसाला डोसा व सांबर',
      nameEn: 'Masala Dosa & Sambar',
      categoryId: 'south_indian',
      priceInr: 135,
      prepTime: '15–20 min',
      servesText: '1',
      descHi: 'करारा डोसा, मसालेदार आलू भरावन, गरम सांबर और नारियल चटनी के साथ।',
      descEn: 'Crisp crepe with spiced potato filling, served with hot sambar and coconut chutney.',
      visualIcon: Icons.restaurant,
      bannerColor: Color(0xFFB2DFDB),
    ),
  ];

  static const List<SampleOrderPreview> _sampleOrders = <SampleOrderPreview>[
    SampleOrderPreview(
      refCode: 'UI-SAMPLE-101',
      dateLabel: 'Sample Record • UI Preview',
      itemsSummaryHi: 'शाही पनीर व बटर नान × 1, वेज हक्का नूडल्स × 1',
      itemsSummaryEn: 'Shahi Paneer & Butter Naan × 1, Veg Hakka Noodles × 1',
      totalInr: 400,
      uiStateLabelHi: 'नमूना रिकॉर्ड (कोई लाइव ऑर्डर नहीं)',
      uiStateLabelEn: 'Sample UI Record (No Live Order)',
    ),
    SampleOrderPreview(
      refCode: 'UI-SAMPLE-102',
      dateLabel: 'Sample Record • UI Preview',
      itemsSummaryHi: 'मसाला डोसा व सांबर × 1, खस्ता समोसा व चटनी × 1',
      itemsSummaryEn: 'Masala Dosa & Sambar × 1, Crispy Samosa & Chutney × 1',
      totalInr: 195,
      uiStateLabelHi: 'नमूना रिकॉर्ड (कोई लाइव ऑर्डर नहीं)',
      uiStateLabelEn: 'Sample UI Record (No Live Order)',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _txt(String hi, String en) => _isHindi ? hi : en;

  FoodCategory _categoryById(String id) {
    return _categories.firstWhere(
      (c) => c.id == id,
      orElse: () => _categories.first,
    );
  }

  FoodItem _foodById(String id) {
    return _foods.firstWhere(
      (f) => f.id == id,
      orElse: () => _foods.first,
    );
  }

  int get _cartItemCount {
    int sum = 0;
    for (final qty in _cartQty.values) {
      if (qty > 0) sum += qty;
    }
    return sum;
  }

  int get _cartSubtotal {
    int sum = 0;
    _cartQty.forEach((id, qty) {
      if (qty > 0) {
        sum += _foodById(id).priceInr * qty;
      }
    });
    return sum;
  }

  void _setQty(String foodId, int newQty) {
    setState(() {
      if (newQty <= 0) {
        _cartQty.remove(foodId);
      } else {
        _cartQty[foodId] = newQty;
      }
    });
  }

  void _addOne(String foodId) {
    final current = _cartQty[foodId] ?? 0;
    _setQty(foodId, current + 1);
  }

  void _removeOne(String foodId) {
    final current = _cartQty[foodId] ?? 0;
    if (current > 0) {
      _setQty(foodId, current - 1);
    }
  }

  void _openScreen(AppUiScreen screen) {
    setState(() {
      _currentScreen = screen;
    });
  }

  void _openCategoryMenu(String categoryId) {
    setState(() {
      _selectedCategoryId = categoryId;
      _currentScreen = AppUiScreen.menu;
    });
  }

  void _openFoodDetails(String foodId) {
    setState(() {
      _selectedFoodId = foodId;
      _currentScreen = AppUiScreen.foodDetails;
    });
  }

  int _bottomNavIndex() {
    switch (_currentScreen) {
      case AppUiScreen.categories:
        return 1;
      case AppUiScreen.menu:
      case AppUiScreen.searchFilter:
      case AppUiScreen.foodDetails:
        return 2;
      case AppUiScreen.cart:
      case AppUiScreen.quantityControls:
      case AppUiScreen.orderSummary:
        return 3;
      case AppUiScreen.profile:
      case AppUiScreen.orderHistory:
      case AppUiScreen.support:
        return 4;
      case AppUiScreen.splashWelcome:
      case AppUiScreen.home:
        return 0;
    }
  }

  void _onBottomNavTap(int index) {
    if (index == 0) {
      _openScreen(AppUiScreen.home);
    } else if (index == 1) {
      _openScreen(AppUiScreen.categories);
    } else if (index == 2) {
      _openScreen(AppUiScreen.menu);
    } else if (index == 3) {
      _openScreen(AppUiScreen.cart);
    } else {
      _openScreen(AppUiScreen.profile);
    }
  }

  String _screenTitle() {
    switch (_currentScreen) {
      case AppUiScreen.splashWelcome:
        return _txt('स्वागत है', 'Welcome');
      case AppUiScreen.home:
        return _txt('स्वाद का जादू', 'SWAD KA JADU');
      case AppUiScreen.categories:
        return _txt('भोजन श्रेणियाँ', 'Food Categories');
      case AppUiScreen.menu:
        return _txt('हमारा मेन्यू', 'Our Menu');
      case AppUiScreen.searchFilter:
        return _txt('खोज व फ़िल्टर', 'Search & Filter');
      case AppUiScreen.foodDetails:
        return _txt('डिश विवरण', 'Food Details');
      case AppUiScreen.cart:
        return _txt('आपका कार्ट', 'Your Cart');
      case AppUiScreen.quantityControls:
        return _txt('मात्रा नियंत्रण', 'Quantity Controls');
      case AppUiScreen.orderSummary:
        return _txt('ऑर्डर सारांश (UI)', 'Order Summary (UI)');
      case AppUiScreen.profile:
        return _txt('ग्राहक प्रोफाइल', 'Customer Profile');
      case AppUiScreen.orderHistory:
        return _txt('ऑर्डर हिस्ट्री (UI)', 'Order History (UI)');
      case AppUiScreen.support:
        return _txt('ग्राहक सहायता', 'Customer Support');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool anchorReady = _ownerModuleAnchor.readyForExtension;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SWAD KA JADU — स्वाद का जादू',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _primarySaffron,
          surface: _surfaceIvory,
        ),
        scaffoldBackgroundColor: _surfaceIvory,
      ),
      home: Scaffold(
        appBar: AppBar(
          backgroundColor: _primarySaffron,
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _screenTitle(),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              Text(
                'SWAD KA JADU • ${_txt("स्वाद का जादू", "Pure Veg Kitchen")}',
                style: const TextStyle(fontSize: 11, color: Color(0xFFFFF3E0)),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: _txt('खोजें', 'Search'),
              icon: const Icon(Icons.search),
              onPressed: () => _openScreen(AppUiScreen.searchFilter),
            ),
            TextButton(
              onPressed: () => setState(() => _isHindi = !_isHindi),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: Text(
                _isHindi ? 'EN' : 'हिंदी',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: anchorReady ? _buildCurrentScreen() : const SizedBox.shrink(),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _bottomNavIndex(),
          onDestinationSelected: _onBottomNavTap,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: _txt('होम', 'Home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view),
              label: _txt('श्रेणियाँ', 'Categories'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.restaurant_menu_outlined),
              selectedIcon: const Icon(Icons.restaurant_menu),
              label: _txt('मेन्यू', 'Menu'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.shopping_bag_outlined),
              selectedIcon: const Icon(Icons.shopping_bag),
              label: '${_txt("कार्ट", "Cart")} ($_cartItemCount)',
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: _txt('प्रोफाइल', 'Profile'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentScreen() {
    switch (_currentScreen) {
      case AppUiScreen.splashWelcome:
        return _buildSplashWelcomeScreen();
      case AppUiScreen.home:
        return _buildHomeScreen();
      case AppUiScreen.categories:
        return _buildCategoriesScreen();
      case AppUiScreen.menu:
        return _buildMenuScreen();
      case AppUiScreen.searchFilter:
        return _buildSearchFilterScreen();
      case AppUiScreen.foodDetails:
        return _buildFoodDetailsScreen();
      case AppUiScreen.cart:
        return _buildCartScreen(quantityFocus: false);
      case AppUiScreen.quantityControls:
        return _buildCartScreen(quantityFocus: true);
      case AppUiScreen.orderSummary:
        return _buildOrderSummaryScreen();
      case AppUiScreen.profile:
        return _buildProfileScreen();
      case AppUiScreen.orderHistory:
        return _buildOrderHistoryScreen();
      case AppUiScreen.support:
        return _buildSupportScreen();
    }
  }
    Widget _buildSplashWelcomeScreen() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE0B2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _primarySaffron.withOpacity(0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: _primarySaffron,
                    child: const Icon(Icons.restaurant, color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SWAD KA JADU',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF4E1A06),
                          ),
                        ),
                        Text(
                          _txt('स्वाद का जादू', 'Swad Ka Jadu'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _primarySaffron,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _vegBadge(),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _isHindi ? 'हर जुबान पर करें काबू' : 'Har zubaan par karein kaabu',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B140A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isHindi ? 'Har zubaan par karein kaabu' : 'हर जुबान पर करें काबू',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Text(
                _txt(
                  'भारतीय नाश्ता, भारतीय भोजन, फास्ट फूड, स्नैक्स, चाइनीज और साउथ इंडियन शाकाहारी व्यंजनों का अनुभव।',
                  'Vegetarian Indian breakfast, meals, fast food, snacks, Chinese, and South Indian dishes.',
                ),
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () => _openScreen(AppUiScreen.home),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(_txt('आगे बढ़ें', 'Continue to Home')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _openScreen(AppUiScreen.menu),
                    icon: const Icon(Icons.restaurant_menu),
                    label: Text(_txt('मेन्यू देखें', 'Explore Menu')),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _isHindi = !_isHindi),
                    icon: const Icon(Icons.translate),
                    label: Text(_txt('English में देखें', 'हिंदी में देखें')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionHeading(_txt('हमारी प्रमुख श्रेणियाँ', 'Signature Categories')),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _categories
              .where((c) => c.id != 'all')
              .map(
                (cat) => ActionChip(
                  avatar: Icon(cat.icon, size: 18, color: _primarySaffron),
                  label: Text(_isHindi ? cat.hi : cat.en),
                  onPressed: () => _openCategoryMenu(cat.id),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildHomeScreen() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFECB3),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _vegBadge(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _txt('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _txt(
                  'ताज़ा शाकाहारी व्यंजन — नाश्ते से लेकर रात के भोजन तक।',
                  'Fresh vegetarian dishes — from morning breakfast to hearty meals.',
                ),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: () => _openScreen(AppUiScreen.menu),
                    child: Text(_txt('पूरा मेन्यू', 'Full Menu')),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _openScreen(AppUiScreen.searchFilter),
                    child: Text(_txt('डिश खोजें', 'Search Dishes')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionHeading(_txt('श्रेणियाँ', 'Categories')),
            TextButton(
              onPressed: () => _openScreen(AppUiScreen.categories),
              child: Text(_txt('सभी देखें', 'See All')),
            ),
          ],
        ),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length - 1,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final cat = _categories[index + 1];
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _openCategoryMenu(cat.id),
                child: Container(
                  width: 118,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cat.tint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(cat.icon, color: _primarySaffron),
                      const SizedBox(height: 6),
                      Text(
                        _isHindi ? cat.hi : cat.en,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        _sectionHeading(_txt('आज की खास डिशेज', 'Featured Veg Dishes')),
        const SizedBox(height: 8),
        ..._foods.take(4).map(_buildFoodCard),
      ],
    );
  }

  Widget _buildCategoriesScreen() {
    final visibleCats = _categories.where((c) => c.id != 'all').toList();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _sectionHeading(_txt('शाकाहारी भोजन श्रेणियाँ', 'Vegetarian Food Categories')),
        const SizedBox(height: 4),
        Text(
          _txt(
            'किसी श्रेणी पर टैप करके उस श्रेणी के व्यंजन देखें।',
            'Tap any category to filter dishes in that section.',
          ),
          style: const TextStyle(fontSize: 13, color: Colors.black54),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 520;
            final cardWidth = isWide
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: visibleCats.map((cat) {
                final count = _foods.where((f) => f.categoryId == cat.id).length;
                return SizedBox(
                  width: cardWidth,
                  child: Card(
                    color: cat.tint,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _openCategoryMenu(cat.id),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.white,
                              child: Icon(cat.icon, color: _primarySaffron),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isHindi ? cat.hi : cat.en,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$count ${_txt("आइटम उपलब्ध", "dishes")}',
                                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
    Widget _buildMenuScreen() {
    final filtered = _foods.where((f) {
      return _selectedCategoryId == 'all' || f.categoryId == _selectedCategoryId;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionHeading(_txt('मेन्यू सूची', 'Menu Catalog')),
            TextButton.icon(
              onPressed: () => _openScreen(AppUiScreen.searchFilter),
              icon: const Icon(Icons.filter_list, size: 18),
              label: Text(_txt('खोज / फ़िल्टर', 'Search / Filter')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _categories.map((cat) {
              final selected = _selectedCategoryId == cat.id;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(_isHindi ? cat.hi : cat.en),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategoryId = cat.id),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_txt('इस श्रेणी में अभी कोई आइटम नहीं है।', 'No dishes in this category.')),
            ),
          )
        else
          ...filtered.map(_buildFoodCard),
      ],
    );
  }

  Widget _buildSearchFilterScreen() {
    final q = _searchQuery.trim().toLowerCase();
    final matches = _foods.where((f) {
      final catOk = _selectedCategoryId == 'all' || f.categoryId == _selectedCategoryId;
      final nameMatch = f.nameHi.toLowerCase().contains(q) || f.nameEn.toLowerCase().contains(q);
      final descMatch = f.descHi.toLowerCase().contains(q) || f.descEn.toLowerCase().contains(q);
      return catOk && (q.isEmpty || nameMatch || descMatch);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchQuery.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  ),
            labelText: _txt('डिश का नाम खोजें', 'Search dish name'),
            hintText: _txt('जैसे: पनीर, डोसा, नूडल्स, समोसा', 'e.g. Paneer, Dosa, Noodles, Samosa'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _categories.map((cat) {
            return FilterChip(
              label: Text(_isHindi ? cat.hi : cat.en),
              selected: _selectedCategoryId == cat.id,
              onSelected: (_) => setState(() => _selectedCategoryId = cat.id),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Text(
          '${_txt("परिणाम", "Results")}: ${matches.length}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (matches.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _txt(
                  'खोज या श्रेणी से मेल खाने वाली कोई डिश नहीं मिली।',
                  'No matching dishes found for this search and filter.',
                ),
              ),
            ),
          )
        else
          ...matches.map(_buildFoodCard),
      ],
    );
  }

  Widget _buildFoodDetailsScreen() {
    final food = _foodById(_selectedFoodId);
    final cat = _categoryById(food.categoryId);
    final qty = _cartQty[food.id] ?? 0;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          height: 150,
          decoration: BoxDecoration(
            color: food.bannerColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Center(
            child: Icon(food.visualIcon, size: 68, color: _primarySaffron),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _vegBadge(),
                    const SizedBox(width: 8),
                    Chip(label: Text(_isHindi ? cat.hi : cat.en)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  food.title(_isHindi),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹${food.priceInr}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _primarySaffron,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  food.description(_isHindi),
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
                const Divider(height: 22),
                Text('${_txt("तैयारी का अनुमानित समय", "Estimated Prep")}: ${food.prepTime}'),
                Text('${_txt("सर्विंग", "Serves")}: ${food.servesText}'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      _txt('मात्रा:', 'Quantity:'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 12),
                    _quantityStepper(food.id, qty),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        if (qty == 0) _addOne(food.id);
                        _openScreen(AppUiScreen.cart);
                      },
                      icon: const Icon(Icons.shopping_bag),
                      label: Text(_txt('कार्ट में जोड़ें व देखें', 'Add & View Cart')),
                    ),
                    OutlinedButton(
                      onPressed: () => _openScreen(AppUiScreen.menu),
                      child: Text(_txt('मेन्यू पर वापस', 'Back to Menu')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCartScreen({required bool quantityFocus}) {
    final entries = _cartQty.entries.where((e) => e.value > 0).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _sectionHeading(
          quantityFocus
              ? _txt('मात्रा नियंत्रण (Quantity Controls)', 'Quantity Controls')
              : _txt('कार्ट आइटम्स', 'Cart Items'),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(_txt('कार्ट सूची', 'Cart List')),
              selected: !quantityFocus,
              onSelected: (_) => _openScreen(AppUiScreen.cart),
            ),
            ChoiceChip(
              label: Text(_txt('मात्रा नियंत्रण', 'Quantity Controls')),
              selected: quantityFocus,
              onSelected: (_) => _openScreen(AppUiScreen.quantityControls),
            ),
            ActionChip(
              label: Text(_txt('ऑर्डर सारांश (UI)', 'Order Summary (UI)')),
              onPressed: () => _openScreen(AppUiScreen.orderSummary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _txt('आपका कार्ट अभी खाली है।', 'Your cart is currently empty.'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () => _openScreen(AppUiScreen.menu),
                    child: Text(_txt('मेन्यू से डिश चुनें', 'Browse Menu')),
                  ),
                ],
              ),
            ),
          )
        else ...[
          ...entries.map((entry) {
            final food = _foodById(entry.key);
            final lineTotal = food.priceInr * entry.value;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            food.title(_isHindi),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          '₹$lineTotal',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${food.priceInr} × ${entry.value}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _quantityStepper(food.id, entry.value),
                        TextButton(
                          onPressed: () => _setQty(food.id, 0),
                          child: Text(_txt('हटाएँ', 'Remove')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          Card(
            color: const Color(0xFFFFF3E0),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _txt('उप-योग (Subtotal)', 'Subtotal'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '₹$_cartSubtotal',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _primarySaffron,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => _openScreen(AppUiScreen.orderSummary),
                    child: Text(_txt('ऑर्डर सारांश देखें (UI)', 'View Order Summary (UI)')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
    Widget _buildOrderSummaryScreen() {
    final entries = _cartQty.entries.where((e) => e.value > 0).toList();
    final subtotal = _cartSubtotal;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _sectionHeading(_txt('ऑर्डर सारांश (केवल UI पूर्वावलोकन)', 'Order Summary (UI Preview)')),
        const SizedBox(height: 6),
        Card(
          color: const Color(0xFFFFF8E1),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              _txt(
                'यह केवल इंटरफेस सारांश है। इस चरण में कोई वास्तविक ऑर्डर या भुगतान प्रोसेस नहीं होता।',
                'This is an interface summary only. No live order or payment is processed in this stage.',
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: entries.isEmpty
                ? Text(_txt('सारांश के लिए कार्ट में कोई आइटम नहीं है।', 'No items in cart for summary.'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ...entries.map((e) {
                        final item = _foodById(e.key);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text('${item.title(_isHindi)} × ${e.value}'),
                              ),
                              Text('₹${item.priceInr * e.value}'),
                            ],
                          ),
                        );
                      }),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _txt('कुल आइटम राशि', 'Items Total'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '₹$subtotal',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _primarySaffron,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton(
              onPressed: () => _openScreen(AppUiScreen.cart),
              child: Text(_txt('कार्ट बदलें', 'Edit Cart')),
            ),
            FilledButton.tonal(
              onPressed: () => _openScreen(AppUiScreen.orderHistory),
              child: Text(_txt('नमूना ऑर्डर हिस्ट्री', 'Sample Order History')),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProfileScreen() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Color(0xFFFFE0B2),
                  child: Icon(Icons.person, size: 32, color: _primarySaffron),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _txt('शाकाहारी अतिथि (UI डेमो)', 'Vegetarian Guest (UI Demo)'),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SWAD KA JADU • ${_txt("स्वाद का जादू", "Swad Ka Jadu")}',
                        style: const TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(_txt('भाषा / Language', 'Language / भाषा')),
                subtitle: Text(_isHindi ? 'हिंदी (Hindi)' : 'English'),
                trailing: Switch(
                  value: _isHindi,
                  onChanged: (v) => setState(() => _isHindi = v),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.history),
                title: Text(_txt('ऑर्डर हिस्ट्री (UI)', 'Order History (UI)')),
                subtitle: Text(_txt('नमूना रिकॉर्ड देखें', 'View sample UI records')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openScreen(AppUiScreen.orderHistory),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.support_agent),
                title: Text(_txt('ग्राहक सहायता (UI)', 'Customer Support (UI)')),
                subtitle: Text(_txt('सहायता जानकारी देखें', 'View support UI section')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openScreen(AppUiScreen.support),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrderHistoryScreen() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _sectionHeading(_txt('ऑर्डर हिस्ट्री (नमूना UI)', 'Order History (Sample UI)')),
        const SizedBox(height: 6),
        Text(
          _txt(
            'यह केवल नमूना UI सूची है; वास्तविक ग्राहक ऑर्डर इतिहास बाद में जोड़ा जाएगा।',
            'Sample UI list only; live customer order history will be connected later.',
          ),
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: 10),
        ..._sampleOrders.map(
          (o) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(o.refCode, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('₹${o.totalInr}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(o.dateLabel, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 6),
                  Text(_isHindi ? o.itemsSummaryHi : o.itemsSummaryEn),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(
                      _isHindi ? o.uiStateLabelHi : o.uiStateLabelEn,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSupportScreen() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _sectionHeading(_txt('ग्राहक सहायता (UI)', 'Customer Support (UI)')),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SWAD KA JADU • ${_txt("स्वाद का जादू", "Swad Ka Jadu")}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  _isHindi ? 'हर जुबान पर करें काबू' : 'Har zubaan par karein kaabu',
                  style: const TextStyle(color: _primarySaffron, fontWeight: FontWeight.w600),
                ),
                const Divider(height: 20),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.chat_bubble_outline, color: _primarySaffron),
                  title: Text(_txt('सहायता डेस्क (UI)', 'Support Desk (UI)')),
                  subtitle: Text(
                    _txt(
                      'लाइव चैट या कॉल एक्शन इस UI चरण में सक्रिय नहीं हैं।',
                      'Live chat or call actions are not active in this UI stage.',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.tonal(
                      onPressed: () => _openScreen(AppUiScreen.home),
                      child: Text(_txt('होम पर जाएँ', 'Go to Home')),
                    ),
                    OutlinedButton(
                      onPressed: () => _openScreen(AppUiScreen.menu),
                      child: Text(_txt('मेन्यू देखें', 'View Menu')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFoodCard(FoodItem food) {
    final cat = _categoryById(food.categoryId);
    final qty = _cartQty[food.id] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openFoodDetails(food.id),
              child: Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  color: food.bannerColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(food.visualIcon, size: 36, color: _primarySaffron),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _vegBadge(),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _isHindi ? cat.hi : cat.en,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: () => _openFoodDetails(food.id),
                    child: Text(
                      food.title(_isHindi),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    food.description(_isHindi),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₹${food.priceInr}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _primarySaffron,
                        ),
                      ),
                      qty == 0
                          ? FilledButton.tonal(
                              onPressed: () => _addOne(food.id),
                              child: Text(_txt('जोड़ें', 'Add')),
                            )
                          : _quantityStepper(food.id, qty),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quantityStepper(String foodId, int qty) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          onPressed: () => _removeOne(foodId),
          icon: const Icon(Icons.remove, size: 18),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            '$qty',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          onPressed: () => _addOne(foodId),
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }

  Widget _vegBadge() {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _vegGreen, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Icon(Icons.circle, size: 9, color: _vegGreen),
    );
  }

  Widget _sectionHeading(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }
}

