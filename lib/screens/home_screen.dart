import 'package:flutter/material.dart';
import '../services/category_visibility_store.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/permanent_admin_banner.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'category_screen.dart';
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
  late final PageController _pages;
  int _page = 0;

  final List<Map<String, dynamic>> _categories = [
    {'id': 'breakfast', 'title': 'इंडियन नाश्ता', 'subtitle': 'सुबह का स्वाद', 'icon': Icons.free_breakfast_rounded},
    {'id': 'indian', 'title': 'इंडियन फूड', 'subtitle': 'देसी जायका', 'icon': Icons.restaurant_rounded},
    {'id': 'fast_food', 'title': 'फास्ट फूड', 'subtitle': 'झटपट स्वाद', 'icon': Icons.fastfood_rounded},
    {'id': 'chinese', 'title': 'चाइनीज', 'subtitle': 'मसालेदार मजा', 'icon': Icons.ramen_dining_rounded},
    {'id': 'south_indian', 'title': 'साउथ इंडियन', 'subtitle': 'दक्षिण भारतीय स्वाद', 'icon': Icons.dinner_dining_rounded},
    {'id': 'snacks', 'title': 'स्नैक्स', 'subtitle': 'हल्की भूख का साथी', 'icon': Icons.tapas_rounded},
    {'id': 'chaat_street_food', 'title': 'चाट एवं स्ट्रीट फूड', 'subtitle': 'चटपटा स्ट्रीट स्वाद', 'icon': Icons.lunch_dining_rounded},
    {'id': 'paratha_kulcha', 'title': 'पराठा एवं कुलचा', 'subtitle': 'पंजाबी स्वाद', 'icon': Icons.breakfast_dining_rounded}, 
  ];

  @override
  void initState() {
    super.initState();
    _pages = PageController();
    CategoryVisibilityStore.instance.visible.addListener(_categorySettingsChanged);
    CategoryVisibilityStore.instance.load();
    MenuItemStore.instance.load();
  }

  void _categorySettingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CategoryVisibilityStore.instance.visible.removeListener(_categorySettingsChanged);
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int next) {
    setState(() => _page = next.clamp(0, 1));
    _pages.animateToPage(_page, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color color = AppTheme.emerald,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
      child: Row(children: [
        Icon(icon, color: color, size: 25),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w900, fontSize: 14)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: AppTheme.gold, size: 23),
      ]),
    ),
  );

  Widget _categoryTile(Map<String, dynamic> category) {
    final icon = category['icon'] as IconData;
    return Column(children: [
      InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryScreen(
          categoryId: category['id'] as String,
          categoryName: category['title'] as String,
          subtitle: category['subtitle'] as String,
          icon: icon,
        ))),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
          child: Row(children: [
            Icon(icon, color: AppTheme.emerald, size: 25),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(category['title'] as String, style: const TextStyle(color: AppTheme.forest, fontSize: 14, fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(category['subtitle'] as String, style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
            ])),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.gold, size: 22),
          ]),
        ),
      ),
      const Divider(height: 1),
    ]);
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

  Widget _categoryPage() {
    final visible = CategoryVisibilityStore.instance.visible.value;
    final categories = _categories.where((c) => visible.contains(c['id'])).toList();
    final width = MediaQuery.sizeOf(context).width;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 650;
        final horizontal = width < 360 ? 12.0 : 16.0;
        return Padding(
          padding: EdgeInsets.fromLTRB(horizontal, compact ? 4 : 10, horizontal, compact ? 4 : 10),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('कस्टमर पैनल', style: TextStyle(color: AppTheme.forest, fontSize: compact ? 15 : 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  const Text('स्वाद, सेवा और अपनापन', style: TextStyle(color: AppTheme.muted, fontSize: 10)),
                ]),
                IconButton(
                  tooltip: 'सेटिंग्स',
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppTheme.forest),
                  icon: const Icon(Icons.settings_rounded),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerSettingsScreen())),
                ),
              ]),
              SizedBox(height: compact ? 4 : 8),
              const PermanentAdminBanner(),
              SizedBox(height: compact ? 6 : 9),
              SizedBox(height: compact ? 7 : 12),
              Text('अपना पसंदीदा स्वाद चुनें',
                style: TextStyle(color: AppTheme.forest, fontSize: compact ? 16 : 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              const Text('हर श्रेणी में आपके लिए कुछ खास है',
                style: TextStyle(color: AppTheme.muted, fontSize: 10)),
              SizedBox(height: compact ? 5 : 8),
              Column(children: categories.map(_categoryTile).toList()),
              _allDishesSection(),
              SizedBox(height: compact ? 5 : 9),
              _actionCard(
                icon: Icons.volunteer_activism_rounded, title: 'कैटरिंग',
                subtitle: 'कार्यक्रम और टिफिन', color: AppTheme.crimson,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CateringServicesScreen())),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _servicesPage() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
    children: [
      Text('आपकी सुविधा के लिए', textAlign: TextAlign.center,
        style: const TextStyle(color: AppTheme.forest, fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const Text('हर सेवा का अपना अलग उद्देश्य और अलग अनुरोध फॉर्म है।',
        textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
      const SizedBox(height: 14),
      _actionCard(
        icon: Icons.restaurant_rounded, title: 'कैटरिंग और टिफिन सेवाएँ',
        subtitle: 'टिफिन, बल्क ऑर्डर, कस्टम थाली और नाश्ता',
        color: AppTheme.crimson,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CateringServicesScreen())),
      ),
      const Divider(height: 1),
      _actionCard(
        icon: Icons.location_on_rounded, title: 'पता और भुगतान प्रक्रिया',
        subtitle: 'डिलीवरी पता, UPI QR, UTR और रसीद की जाँच',
        color: AppTheme.gold,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
      ),
      const Divider(height: 1),
      _actionCard(
        icon: Icons.support_agent_rounded, title: 'ग्राहक सहायता',
        subtitle: 'सवालों के जवाब और संपर्क सहायता',
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerSupportScreen())),
      ),
      const SizedBox(height: 24),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        child: const Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.restaurant_menu_rounded, color: AppTheme.gold, size: 27),
          SizedBox(height: 7),
          Text('स्वाद का जादू', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
          SizedBox(height: 3),
          Text('हरिद्वार की पावन नगरी में स्वाद और अपनापन।',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 10)),
        ]),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Expanded(child: PageView(
            controller: _pages,
            physics: const NeverScrollableScrollPhysics(),
            children: [_categoryPage(), _servicesPage()],
          )),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: _page == 0 ? null : () => _goTo(_page - 1),
                icon: const Icon(Icons.arrow_back_rounded), label: const Text('पिछला'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              )),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('${_page + 1} / 2',
                  style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w800)),
              ),
              Expanded(child: ElevatedButton.icon(
                onPressed: _page == 1 ? null : () => _goTo(_page + 1),
                icon: const Icon(Icons.arrow_forward_rounded), label: const Text('अगला'),
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              )),
            ]),
          ),
        ],
      ),
    ),
    bottomNavigationBar: CustomerBottomNavigationBar(
      selectedIndex: 0,
      onDestinationSelected: (index) {
        if (index == 0) return;
        final pages = <Widget>[
          const SizedBox.shrink(),
          const CustomerMenuScreen(),
          const CustomerOrdersScreen(),
          const CustomerProfileScreen(),
          const CartScreen(),
        ];
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => pages[index]),
          (route) => route.isFirst,
        );
      },
    ),
  );
}
