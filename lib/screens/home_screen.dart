import 'package:flutter/material.dart';
import '../services/category_visibility_store.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/permanent_admin_banner.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'category_screen.dart';
import 'customer_flow.dart';
import 'catering_booking_screen.dart';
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
    {'id': 'chaat_street_food', 'title': 'चाट एवं स्ट्रीट फूड', 'subtitle': 'चटपटा स्ट्रीट स्वाद', 'icon': Icons.ramen_dining_rounded},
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
  }) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color.withOpacity(.16), color.withOpacity(.07)]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w900, fontSize: 12)),
            const SizedBox(height: 3),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.muted, fontSize: 9.5, height: 1.2)),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.emerald, size: 14),
        ]),
      ),
    ),
  );

  Widget _categoryTile(Map<String, dynamic> category) {
    final icon = category['icon'] as IconData;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryScreen(
          categoryId: category['id'] as String,
          categoryName: category['title'] as String,
          subtitle: category['subtitle'] as String,
          icon: icon,
        ))),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Colors.white, AppTheme.ivory],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.cream, borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppTheme.gold.withOpacity(.35)),
                ),
                child: Icon(icon, color: AppTheme.emerald, size: 22),
              ),
              const SizedBox(width: 9),
              Expanded(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppTheme.forest, fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(category['subtitle'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppTheme.muted, fontSize: 9.5)),
                ],
              )),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.gold, size: 20),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _brandHero(bool compact) => Container(
    height: compact ? 104 : 132,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: const LinearGradient(
        begin: Alignment.centerLeft, end: Alignment.centerRight,
        colors: [Color(0xFF8E1717), Color(0xFFD93620), Color(0xFFFF9D25)],
      ),
      boxShadow: [BoxShadow(color: Color(0xFF9A2A1D).withOpacity(.18), blurRadius: 12, offset: Offset(0, 5))],
    ),
    child: Stack(children: [
      Positioned.fill(
        child: Image.network(
          'https://images.unsplash.com/photo-1777613112957-a43891adf2fd?auto=format&fit=crop&fm=jpg&ixlib=rb-4.1.0&q=80&w=1400',
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft, end: Alignment.centerRight,
          colors: [Color(0xFF7D1010).withOpacity(.98), Color(0xFF9B1C14).withOpacity(.88), Color(0xFF9B1C14).withOpacity(.12)],
          stops: [0, .58, 1],
        ),
      ))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 245),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('स्वाद का जादू', style: TextStyle(color: Colors.white, fontSize: compact ? 22 : 27, fontWeight: FontWeight.w900, letterSpacing: .3)),
              const SizedBox(height: 3),
              Text('हर निवाले में खुशियों का स्वाद', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Color(0xFFFFE7B0), fontSize: compact ? 11 : 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Color(0xFFFFD36B), borderRadius: BorderRadius.circular(20)),
                child: Text('ताज़ा • शुद्ध शाकाहारी • स्वादिष्ट', style: TextStyle(color: Color(0xFF672014), fontSize: compact ? 9 : 10, fontWeight: FontWeight.w900)),
              ),
            ]),
          ),
        ),
      ),
    ]),
  );

  Widget _categoryPage() {
    final visible = CategoryVisibilityStore.instance.visible.value;
    final categories = _categories.where((c) => visible.contains(c['id'])).toList();
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 700 ? 3 : 2;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 650;
        final horizontal = width < 360 ? 12.0 : 16.0;
        return Padding(
          padding: EdgeInsets.fromLTRB(horizontal, compact ? 4 : 10, horizontal, compact ? 4 : 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              _brandHero(compact),
              SizedBox(height: compact ? 7 : 12),
              Text('अपना पसंदीदा स्वाद चुनें',
                style: TextStyle(color: AppTheme.forest, fontSize: compact ? 16 : 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              const Text('हर श्रेणी में आपके लिए कुछ खास है',
                style: TextStyle(color: AppTheme.muted, fontSize: 10)),
              SizedBox(height: compact ? 5 : 8),
              Expanded(
                child: GridView.count(
                  crossAxisCount: columns,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 7,
                  childAspectRatio: width >= 700 ? 2.8 : (compact ? 2.35 : 2.05),
                  children: categories.map(_categoryTile).toList(),
                ),
              ),
              SizedBox(height: compact ? 5 : 9),
              _actionCard(
                icon: Icons.volunteer_activism_rounded, title: 'कैटरिंग',
                subtitle: 'कार्यक्रम और टिफिन', color: AppTheme.crimson,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CateringBookingScreen())),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _servicesPage() => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxHeight < 650;
      final pad = compact ? 8.0 : 14.0;
      return Padding(
        padding: EdgeInsets.fromLTRB(16, pad, 16, pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('आपकी सुविधा के लिए', textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.forest, fontSize: compact ? 17 : 20, fontWeight: FontWeight.w900)),
            SizedBox(height: compact ? 6 : 10),
            _actionCard(
              icon: Icons.volunteer_activism_rounded, title: 'भंडारा, लंगर एवं कैटरिंग',
              subtitle: 'शादी, पार्टी, प्रसाद और बड़े आयोजनों की भोजन व्यवस्था',
              color: AppTheme.crimson,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CateringBookingScreen())),
            ),
            SizedBox(height: compact ? 5 : 8),
            _actionCard(
              icon: Icons.location_on_rounded, title: 'पता और भुगतान प्रक्रिया',
              subtitle: 'डिलीवरी पता, UPI QR, UTR और रसीद की जाँच',
              color: AppTheme.gold,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
            ),
            SizedBox(height: compact ? 5 : 8),
            _actionCard(
              icon: Icons.support_agent_rounded, title: 'ग्राहक सहायता',
              subtitle: 'सवालों के जवाब और संपर्क सहायता',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomerSupportScreen())),
            ),
            const Spacer(),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(compact ? 9 : 13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.temple_hindu_rounded, color: AppTheme.gold, size: compact ? 23 : 27),
                const SizedBox(height: 4),
                Text('स्वाद का जादू', style: TextStyle(color: Colors.white, fontSize: compact ? 16 : 19, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                const Text('हरिद्वार की पावन नगरी में स्वाद और अपनापन।',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 10)),
              ]),
            ),
          ],
        ),
      );
    },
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
