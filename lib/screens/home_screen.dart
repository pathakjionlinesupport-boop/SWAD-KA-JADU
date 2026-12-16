import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../services/category_visibility_store.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import '../widgets/permanent_admin_banner.dart';
import '../widgets/customer_bottom_navigation.dart';
import 'category_screen.dart';
import 'customer_dish_detail_screen.dart';
import 'customer_flow.dart';
import 'catering_booking_screen.dart';
import 'customer_extra_screens.dart';

class _HaridwarPromiseChip extends StatelessWidget {
  final String label;
  const _HaridwarPromiseChip({required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppTheme.gold.withOpacity(.35)),
    ),
    child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    CategoryVisibilityStore.instance.visible.addListener(_categorySettingsChanged);
    CategoryVisibilityStore.instance.load();
    MenuItemStore.instance.load();
  }

  void _categorySettingsChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    CategoryVisibilityStore.instance.visible.removeListener(_categorySettingsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final categories = [
      {'id': 'breakfast', 'title': hi ? 'इंडियन नाश्ता' : 'Indian Breakfast', 'subtitle': hi ? 'सुबह का स्वाद' : 'Morning favourites', 'icon': Icons.free_breakfast_rounded},
      {'id': 'indian', 'title': hi ? 'इंडियन फूड' : 'Indian Food', 'subtitle': hi ? 'देसी जायका' : 'Authentic Indian taste', 'icon': Icons.restaurant_rounded},
      {'id': 'fast_food', 'title': hi ? 'फास्ट फूड' : 'Fast Food', 'subtitle': hi ? 'झटपट स्वाद' : 'Quick bites', 'icon': Icons.fastfood_rounded},
      {'id': 'chinese', 'title': hi ? 'चाइनीज' : 'Chinese', 'subtitle': hi ? 'मसालेदार मजा' : 'Chinese favourites', 'icon': Icons.ramen_dining_rounded},
      {'id': 'south_indian', 'title': hi ? 'साउथ इंडियन' : 'South Indian', 'subtitle': hi ? 'दक्षिण भारतीय स्वाद' : 'South Indian flavours', 'icon': Icons.dinner_dining_rounded},
      {'id': 'snacks', 'title': hi ? 'स्नैक्स' : 'Snacks', 'subtitle': hi ? 'हल्की भूख का साथी' : 'Perfect little bites', 'icon': Icons.tapas_rounded},
    ];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.forest,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
        icon: const Icon(Icons.shopping_cart_outlined),
        label: ValueListenableBuilder<int>(valueListenable: PreviewCart.instance.count, builder: (_, count, __) => Text(hi ? 'कार्ट ($count)' : 'Cart ($count)')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: PermanentAdminBanner(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HaridwarWelcomePoster(title: 'गंगा नगरी में आपका हार्दिक स्वागत है', subtitle: 'हरिद्वार की यात्रा के साथ, घर जैसा शुद्ध शाकाहारी स्वाद।'),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFF8E9), Color(0xFFF3E5C8)],
                        ),
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(color: AppTheme.gold.withOpacity(.48)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 39,
                            height: 39,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2D665D).withOpacity(.10),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(Icons.temple_hindu_rounded, color: AppTheme.forest, size: 23),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hi ? 'हरिद्वार की रौनक' : 'THE SPIRIT OF HARIDWAR',
                                  style: const TextStyle(color: AppTheme.forest, fontSize: 12, fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  hi ? 'हर की पौड़ी • गंगा आरती • मंदिरों की घंटियाँ' : 'Har Ki Pauri • Ganga Aarti • Temple bells',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppTheme.muted, fontSize: 10, height: 1.3, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.waves_rounded, color: Color(0xFF4A9BA7), size: 25),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF2B202D), Color(0xFF654039)],
                        ),
                        borderRadius: BorderRadius.circular(21),
                        border: Border.all(color: AppTheme.gold.withOpacity(.72)),
                        boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.12), blurRadius: 14, offset: const Offset(0, 6))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.waving_hand_rounded, color: AppTheme.gold, size: 20),
                            const SizedBox(width: 7),
                            Text(hi ? 'यात्री देवो भवः' : 'A WARM HARIDWAR WELCOME',
                              style: const TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .7)),
                          ]),
                          const SizedBox(height: 9),
                          Text(
                            hi ? 'हरिद्वार आएँ, तो स्वाद का जादू वाले पंडित जी से मिलकर ज़रूर जाएँ।' : 'When in Haridwar, do meet Pandit Ji at Swad Ka Jadu.',
                            style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.3, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            hi ? 'हमारा विश्वास है कि अच्छा भोजन केवल पेट नहीं भरता, अपनापन भी देता है। आपकी यात्रा में हम आपका स्वागत दिल से करना चाहते हैं।' : 'We believe good food does more than fill the stomach — it makes you feel at home. We would love to welcome you.',
                            style: TextStyle(color: Colors.white.withOpacity(.86), fontSize: 12, height: 1.45),
                          ),
                          const SizedBox(height: 12),
                          Wrap(spacing: 7, runSpacing: 7, children: [
                            _HaridwarPromiseChip(label: hi ? 'शुद्ध शाकाहारी भोजन' : 'Pure vegetarian'),
                            _HaridwarPromiseChip(label: hi ? 'आत्मीय स्वागत' : 'Warm hospitality'),
                            _HaridwarPromiseChip(label: hi ? 'यात्रियों का सम्मान' : 'Respect for travellers'),
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const HaridwarTravelGuideScreen(),
                        )),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF164E50), Color(0xFF28766D)],
                            ),
                            border: Border.all(color: AppTheme.gold.withOpacity(.65)),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppTheme.gold.withOpacity(.18),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: const Icon(Icons.temple_hindu_rounded,
                                color: AppTheme.gold, size: 27),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(hi ? 'हरिद्वार यात्रा साथी' : 'Haridwar Travel Companion',
                                  style: const TextStyle(color: Colors.white,
                                    fontSize: 16, fontWeight: FontWeight.w900)),
                                const SizedBox(height: 4),
                                Text(
                                  hi ? 'घाट, आरती, मंदिर, घूमने की जगहें और यात्रा सुझाव' :
                                    'Ghats, aarti, temples, places to explore and travel tips',
                                  style: TextStyle(color: Colors.white.withOpacity(.84),
                                    fontSize: 11, height: 1.4)),
                              ],
                            )),
                            const Icon(Icons.arrow_forward_ios_rounded,
                              color: AppTheme.gold, size: 17),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: PopupMenuButton<String>(
                        tooltip: hi ? 'भाषा बदलें' : 'Change language',
                        onSelected: (value) async {
                          await AppSettings.instance.changeLanguage(value);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'hi', child: Text('हिन्दी')),
                          PopupMenuItem(value: 'en', child: Text('English')),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.gold.withOpacity(0.5))),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.language, size: 17, color: AppTheme.emerald),
                            const SizedBox(width: 6),
                            Text(hi ? 'हिन्दी' : 'English', style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.forest)),
                            const Icon(Icons.keyboard_arrow_down, color: AppTheme.emerald),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.17), borderRadius: BorderRadius.circular(30)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.spa_rounded, size: 15, color: AppTheme.emerald),
                        const SizedBox(width: 6),
                        Text(hi ? 'शाकाहारी स्वाद की खास दुनिया' : 'A special world of vegetarian flavours', style: const TextStyle(color: AppTheme.emerald, fontSize: 11, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                    const SizedBox(height: 13),
                    Text(hi ? 'नमस्ते! आपका स्वागत है' : 'Hello! Welcome', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 25, height: 1.25)),
                    const SizedBox(height: 6),
                    Text(hi ? 'आज क्या स्वादिष्ट खाना पसंद करेंगे?' : 'What delicious food are you craving today?', style: const TextStyle(color: AppTheme.muted, fontSize: 14, height: 1.4)),
                    const SizedBox(height: 19),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.gold.withOpacity(0.38)), boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.045), blurRadius: 12, offset: const Offset(0, 4))]),
                      child: TextField(
                        textInputAction: TextInputAction.search,
                        onChanged: (value) => setState(() => _searchQuery = value),
                        decoration: InputDecoration(
                          icon: const Icon(Icons.search_rounded, color: AppTheme.emerald, size: 23),
                          hintText: hi ? 'अपना पसंदीदा खाना खोजें...' : 'Search your favourite food...',
                          hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: hi ? 'खोज साफ करें' : 'Clear search',
                                  onPressed: () => setState(() => _searchQuery = ''),
                                  icon: const Icon(Icons.close_rounded, color: AppTheme.muted),
                                ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 23),
                    const FeaturedFoodCard(),
                    const SizedBox(height: 18),
                    if (_searchQuery.trim().isNotEmpty)
                      ValueListenableBuilder<List<MenuItem>>(
                        valueListenable: MenuItemStore.instance.items,
                        builder: (context, menuItems, _) {
                          final query = _searchQuery.trim().toLowerCase();
                          final matches = menuItems.where((item) =>
                            item.available &&
                            '${item.name} ${item.description}'.toLowerCase().contains(query)
                          ).toList();
                          if (matches.isEmpty) {
                            return Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppTheme.gold.withOpacity(0.3)),
                              ),
                              child: Column(children: [
                                const Icon(Icons.search_off_rounded, color: AppTheme.gold, size: 30),
                                const SizedBox(height: 7),
                                Text(
                                  hi ? 'कोई डिश नहीं मिली' : 'No dishes found',
                                  style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  hi ? 'दूसरा नाम लिखकर खोजें।' : 'Try searching with another name.',
                                  style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                                ),
                              ]),
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(hi ? 'खाने के परिणाम' : 'Food results', style: Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 10),
                              ...matches.map((item) => Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: const CircleAvatar(backgroundColor: AppTheme.cream, child: Icon(Icons.restaurant, color: AppTheme.emerald)),
                                  title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => CustomerDishDetailScreen(item: item),
                                  )),
                                  subtitle: Text(item.description.isEmpty ? '₹${item.price.toStringAsFixed(2)}' : '${item.description} · ₹${item.price.toStringAsFixed(2)}'),
                                  trailing: IconButton(
                                    tooltip: hi ? 'कार्ट में जोड़ें' : 'Add to cart',
                                    onPressed: () {
                                      PreviewCart.instance.add(item);
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.name} कार्ट में जोड़ा गया।')));
                                    },
                                    icon: const Icon(Icons.add_shopping_cart, color: AppTheme.emerald),
                                  ),
                                ),
                              )),
                              const SizedBox(height: 12),
                            ],
                          );
                        },
                      ),
                    const SizedBox(height: 11),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(hi ? 'हमारी खास कैटेगरी' : 'Explore Categories', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(hi ? 'अपने मनपसंद स्वाद को चुनें' : 'Choose the taste you love', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                      ])),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          hi
                              ? '${categories.where((c) => CategoryVisibilityStore.instance.visible.value.contains(c['id'])).length.toString().padLeft(2, '0')} विकल्प'
                              : '${categories.where((c) => CategoryVisibilityStore.instance.visible.value.contains(c['id'])).length.toString().padLeft(2, '0')} OPTIONS',
                          style: const TextStyle(color: AppTheme.forest, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 15),
                    Builder(builder: (context) {
                      final query = _searchQuery.trim().toLowerCase();
                      final visible = CategoryVisibilityStore.instance.visible.value;
                      final filtered = categories.where((c) => visible.contains(c['id']) && '${c['title']} ${c['subtitle']}'.toLowerCase().contains(query)).toList();
                      if (filtered.isEmpty) {
                        return Container(width: double.infinity, padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.gold.withOpacity(0.28))), child: Text(hi ? 'इस नाम से कोई कैटेगरी नहीं मिली।' : 'No matching category found.', textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted, fontSize: 13)));
                      }
                      return GridView.count(
                        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisSpacing: 13, mainAxisSpacing: 13, childAspectRatio: 1.12,
                        children: filtered.map((category) => CategoryCard(
                          title: category['title'] as String,
                          subtitle: category['subtitle'] as String,
                          icon: category['icon'] as IconData,
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryScreen(categoryId: category['id'] as String, categoryName: category['title'] as String, subtitle: category['subtitle'] as String, icon: category['icon'] as IconData))),
                        )).toList(),
                      );
                    }),
                    const SizedBox(height: 20),
                    Card(child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const CateringBookingScreen())),
                      child: Padding(padding: const EdgeInsets.all(18),
                        child: Row(children: [
                          Container(width: 54, height: 54,
                            decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.18), borderRadius: BorderRadius.circular(16)),
                            child: const Icon(Icons.celebration_rounded, color: AppTheme.forest, size: 29)),
                          const SizedBox(width: 14),
                          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('कैटरिंग एवं हलवाई बुकिंग',
                              style: TextStyle(color: AppTheme.forest, fontSize: 16, fontWeight: FontWeight.w900)),
                            SizedBox(height: 4),
                            Text('शादी, भंडारा, पार्टी और बड़े ऑर्डर के लिए कस्टम मेन्यू',
                              style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.35)),
                          ])),
                          const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.emerald, size: 17),
                        ])),
                    )),
                    const SizedBox(height: 25),
                    Container(
                      width: double.infinity, padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.14), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.gold.withOpacity(0.30))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('स्वाद का जादू', style: TextStyle(color: AppTheme.forest, fontSize: 20, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(hi ? 'हर जुबान पर करें काबू' : 'A taste to win every heart', style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    Center(child: Text(hi ? 'प्यार से बना स्वाद, हर बार खास' : 'Made with love, special every time', style: const TextStyle(color: AppTheme.muted, fontSize: 11, fontWeight: FontWeight.w500))),
                  ],
                ),
              ),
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
}
