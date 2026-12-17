import 'package:flutter/material.dart';
import '../services/category_visibility_store.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import '../widgets/permanent_admin_banner.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'category_screen.dart';
import 'customer_flow.dart';
import 'catering_booking_screen.dart';
import 'customer_extra_screens.dart';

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
    setState(() => _page = next.clamp(0, 2));
    _pages.animateToPage(_page, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color color = AppTheme.emerald,
  }) => Card(
    margin: EdgeInsets.zero,
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 25),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w900, fontSize: 14)),
            const SizedBox(height: 3),
            Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.3)),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.emerald, size: 15),
        ]),
      ),
    ),
  );

  Widget _welcomePage() => LayoutBuilder(
    builder: (context, constraints) => Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: constraints.maxWidth,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HaridwarWelcomePoster(
                  title: 'गंगा नगरी में आपका हार्दिक स्वागत है',
                  subtitle: 'हरिद्वार की यात्रा के साथ, घर जैसा शुद्ध शाकाहारी स्वाद।',
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF164E50), Color(0xFF28766D)]),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.gold.withOpacity(.65)),
                  ),
                  child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(Icons.waves_rounded, color: AppTheme.gold, size: 18),
                      SizedBox(width: 7),
                      Text('हरिद्वार की रौनक', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                    ]),
                    SizedBox(height: 5),
                    Text('हर की पौड़ी • गंगा आरती • मंदिरों की घंटियाँ', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    SizedBox(height: 7),
                    Text('हरिद्वार आएँ, तो स्वाद का जादू वाले पंडित जी से मिलकर ज़रूर जाएँ।', style: TextStyle(color: Colors.white, fontSize: 13, height: 1.25, fontWeight: FontWeight.w900)),
                    SizedBox(height: 4),
                    Text('अच्छा भोजन केवल पेट नहीं भरता, अपनापन भी देता है।', style: TextStyle(color: Colors.white70, fontSize: 10)),
                    SizedBox(height: 4),
                    Text('हर जुबान पर करें काबू', style: TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w900)),
                  ]),
                ),
                const SizedBox(height: 8),
                _actionCard(
                  icon: Icons.temple_hindu_rounded,
                  title: 'हरिद्वार यात्रा साथी',
                  subtitle: 'घाट, आरती, मंदिर, घूमने की जगहें और यात्रा सुझाव',
                  color: AppTheme.gold,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HaridwarTravelGuideScreen())),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _categoryPage() {
    final visible = CategoryVisibilityStore.instance.visible.value;
    final categories = _categories.where((c) => visible.contains(c['id'])).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Column(
        children: [
          const Text('अपना पसंदीदा स्वाद चुनें', style: TextStyle(color: AppTheme.forest, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          const Text('हर श्रेणी अलग स्क्रीन पर खुलेगी', style: TextStyle(color: AppTheme.muted, fontSize: 11)),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width >= 600 ? 3 : 2,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: MediaQuery.of(context).size.width >= 600 ? 2.7 : 1.35,
              children: categories.map((category) => Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryScreen(
                    categoryId: category['id'] as String,
                    categoryName: category['title'] as String,
                    subtitle: category['subtitle'] as String,
                    icon: category['icon'] as IconData,
                  ))),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    child: Row(children: [
                      Container(
                        width: 34, height: 34,
                        decoration: BoxDecoration(color: AppTheme.gold.withOpacity(.18), borderRadius: BorderRadius.circular(10)),
                        child: Icon(category['icon'] as IconData, color: AppTheme.emerald, size: 20),
                      ),
                      const SizedBox(width: 7),
                      Expanded(child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(category['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppTheme.forest, fontSize: 12, fontWeight: FontWeight.w900)),
                          Text(category['subtitle'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppTheme.muted, fontSize: 9)),
                        ],
                      )),
                      const Icon(Icons.chevron_right_rounded, color: AppTheme.emerald, size: 16),
                    ]),
                  ),
                ),
              )).toList(),
            ),
          ),
          const SizedBox(height: 6),
          _actionCard(
            icon: Icons.restaurant_menu_rounded,
            title: 'पूरा मेन्यू देखें',
            subtitle: 'सभी उपलब्ध व्यंजन और उनकी जानकारी',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerMenuScreen())),
          ),
        ],
      ),
    );
  }

  Widget _servicesPage() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        const Text('आपकी सुविधा के लिए', style: TextStyle(color: AppTheme.forest, fontSize: 20, fontWeight: FontWeight.w900)),
        _actionCard(
          icon: Icons.volunteer_activism_rounded,
          title: 'भंडारा, लंगर एवं कैटरिंग',
          subtitle: 'शादी, पार्टी, प्रसाद और बड़े आयोजनों की भोजन व्यवस्था',
          color: AppTheme.gold,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CateringBookingScreen())),
        ),
        _actionCard(
          icon: Icons.shopping_bag_rounded,
          title: 'मेरा कार्ट',
          subtitle: 'चुने गए व्यंजन और ऑर्डर का पूर्वावलोकन',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
        ),
        _actionCard(
          icon: Icons.location_on_rounded,
          title: 'पता और भुगतान प्रक्रिया',
          subtitle: 'कार्ट से डिलीवरी पता, UPI QR, UTR और रसीद की जाँच तक जाएँ',
          color: AppTheme.gold,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
        ),
        _actionCard(
          icon: Icons.support_agent_rounded,
          title: 'ग्राहक सहायता',
          subtitle: 'सवालों के जवाब और संपर्क सहायता',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerSupportScreen())),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppTheme.gold.withOpacity(.14), borderRadius: BorderRadius.circular(18)),
          child: const Column(children: [
            Text('स्वाद का जादू', style: TextStyle(color: AppTheme.forest, fontSize: 19, fontWeight: FontWeight.w900)),
            SizedBox(height: 4),
            Text('हरिद्वार की पावन नगरी में स्वाद और अपनापन।', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 11)),
          ]),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 8, 18, 0),
            child: PermanentAdminBanner(),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              physics: const NeverScrollableScrollPhysics(),
              children: [_welcomePage(), _categoryPage(), _servicesPage()],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _page == 0 ? null : () => _goTo(_page - 1),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('पिछला'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                ),
              ),
              const SizedBox(width: 10),
              Text('${_page + 1} / 3', style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w800)),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _page == 2 ? null : () => _goTo(_page + 1),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('अगला'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                ),
              ),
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
        ];
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => pages[index]),
          (route) => route.isFirst,
        );
      },
    ),
  );
}
