import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_settings.dart';
import '../services/menu_item_store.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import 'customer_flow.dart';
import 'customer_dish_detail_screen.dart';
import '../widgets/customer_bottom_navigation.dart';

class CustomerMenuScreen extends StatefulWidget {
  const CustomerMenuScreen({super.key});

  @override
  State<CustomerMenuScreen> createState() => _CustomerMenuScreenState();
}

class _CustomerMenuScreenState extends State<CustomerMenuScreen> {
  String _query = '';
  String _selectedCategory = 'all';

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
        title: Text(hi ? 'पूरा मेन्यू' : 'Full Menu'),
        actions: [
          IconButton(
            tooltip: hi ? 'कार्ट खोलें' : 'Open cart',
            onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const CartScreen())),
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      
      bottom: const HaridwarWelcomePoster(title: 'हर पसंद के लिए शुद्ध स्वाद', subtitle: 'नाश्ता, भोजन और पसंदीदा शाकाहारी व्यंजन।')),
      body: ValueListenableBuilder<List<MenuItem>>(
        valueListenable: MenuItemStore.instance.items,
        builder: (context, all, _) {
          final available = all.where((item) => item.available).toList();
          final categoryIds = available.map((item) => item.categoryId).toSet().toList()..sort();
          final query = _query.trim().toLowerCase();
          final items = available.where((item) {
            final matchesQuery = query.isEmpty ||
              '${item.name} ${item.description} ${item.categoryId}'.toLowerCase().contains(query);
            final matchesCategory = _selectedCategory == 'all' ||
              item.categoryId == _selectedCategory;
            return matchesQuery && matchesCategory;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.forest, AppTheme.emerald],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hi ? 'हर पसंद का स्वाद' : 'A flavour for every mood',
                          style: const TextStyle(color: Colors.white, fontSize: 19,
                            fontWeight: FontWeight.w900)),
                        const SizedBox(height: 5),
                        Text(
                          hi ? '${available.length} डिश उपलब्ध' : '${available.length} dishes available',
                          style: TextStyle(color: Colors.white.withOpacity(.78), fontSize: 12),
                        ),
                      ],
                    )),
                    Container(
                      width: 54, height: 54,
                      decoration: BoxDecoration(
                        color: AppTheme.gold.withOpacity(.18),
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(color: AppTheme.gold.withOpacity(.5)),
                      ),
                      child: const Icon(Icons.restaurant_menu_rounded,
                        color: AppTheme.gold, size: 29),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: hi ? 'डिश या सामग्री खोजें...' : 'Search dishes or ingredients...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty ? null : IconButton(
                      onPressed: () => setState(() => _query = ''),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ),
              ),
              if (categoryIds.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      ChoiceChip(
                        label: Text(hi ? 'सभी' : 'All'),
                        selected: _selectedCategory == 'all',
                        onSelected: (_) => setState(() => _selectedCategory = 'all'),
                      ),
                      const SizedBox(width: 8),
                      ...categoryIds.map((id) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(id.replaceAll('_', ' ').toUpperCase()),
                          selected: _selectedCategory == id,
                          onSelected: (_) => setState(() => _selectedCategory = id),
                        ),
                      )),
                    ],
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(hi ? 'आपके लिए मेन्यू' : 'Our menu',
                      style: Theme.of(context).textTheme.titleLarge),
                    Text('${items.length} ${hi ? 'डिश' : 'items'}',
                      style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                  ? Center(child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.search_off_rounded, size: 54, color: AppTheme.gold),
                        const SizedBox(height: 14),
                        Text(
                          available.isEmpty
                            ? (hi ? 'अभी कोई डिश उपलब्ध नहीं है' : 'No dishes available yet')
                            : (hi ? 'कोई डिश नहीं मिली' : 'No matching dishes found'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTheme.forest, fontSize: 17,
                            fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          hi ? 'दूसरा नाम या कैटेगरी चुनकर देखें।' : 'Try another search or category.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTheme.muted),
                        ),
                      ]),
                    ))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(13),
                            child: Row(children: [
                              Container(
                                width: 62, height: 62,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [AppTheme.gold.withOpacity(.22), AppTheme.cream],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Icon(Icons.restaurant_rounded,
                                  color: AppTheme.emerald, size: 30),
                              ),
                              const SizedBox(width: 13),
                              Expanded(child: Column(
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
                                      child: Text(item.name, style: const TextStyle(
                                        color: AppTheme.forest, fontWeight: FontWeight.w800, fontSize: 15)),
                                    ),
                                  ),
                                  if (item.description.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(item.description, maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                                  ],
                                  const SizedBox(height: 7),
                                  Text('₹${item.price.toStringAsFixed(2)}',
                                    style: const TextStyle(color: AppTheme.emerald,
                                      fontWeight: FontWeight.w900, fontSize: 15)),
                                ],
                              )),
                              IconButton.filled(
                                tooltip: hi ? 'कार्ट में जोड़ें' : 'Add to cart',
                                style: IconButton.styleFrom(
                                  backgroundColor: AppTheme.forest,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
                                  PreviewCart.instance.add(item);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('${item.name} ${hi ? 'कार्ट में जोड़ा गया' : 'added to cart'}')),
                                  );
                                },
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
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
          final page = index == 2
              ? const CustomerOrdersScreen()
              : const CustomerProfileScreen();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => page),
            (route) => route.isFirst,
          );
        },
      ),
    );
  }
}

class CustomerOrdersScreen extends StatelessWidget {
  const CustomerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'मेरे ऑर्डर' : 'My Orders'),
      bottom: const HaridwarWelcomePoster(title: 'आपकी भोजन यात्रा का रिकॉर्ड', subtitle: 'अपने पिछले ऑर्डर यहाँ देखें।')),
      body: FutureBuilder<List<CustomerPreviewOrder>>(
        future: CustomerOrderHistoryStore.instance.load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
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
          final orders = snapshot.data ?? const <CustomerPreviewOrder>[];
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
                    child: const Icon(Icons.receipt_long_rounded,
                      color: AppTheme.emerald, size: 48),
                  ),
                  const SizedBox(height: 20),
                  Text(hi ? 'अभी कोई ऑर्डर रिकॉर्ड नहीं है' : 'No order records yet',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.forest, fontSize: 21, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 9),
                  Text(
                    hi
                      ? 'आपके पूरे किए गए ऐप-प्रीव्यू रिकॉर्ड यहाँ दिखाई देंगे।'
                      : 'Your completed in-app preview records will appear here.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.muted, height: 1.5),
                  ),
                  const SizedBox(height: 22),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const CustomerMenuScreen())),
                    icon: const Icon(Icons.restaurant_menu_rounded),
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
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withOpacity(.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.info_outline_rounded, color: AppTheme.emerald),
                  const SizedBox(width: 9),
                  Expanded(child: Text(
                    hi
                      ? 'ये इसी मोबाइल में सेव हुए प्रीव्यू रिकॉर्ड हैं। ये वास्तविक दुकान के ऑर्डर, भुगतान की पुष्टि या लाइव ट्रैकिंग नहीं हैं।'
                      : 'These are preview records saved on this device. They are not real store orders, verified payments, or live tracking.',
                    style: const TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.45),
                  )),
                ]),
              ),
              const SizedBox(height: 12),
              ...orders.map((order) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.cream,
                    child: Icon(Icons.receipt_long_rounded, color: AppTheme.emerald),
                  ),
                  title: Text('₹${order.total.toStringAsFixed(2)}',
                    style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w900)),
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
                            style: const TextStyle(color: AppTheme.emerald, fontSize: 10, fontWeight: FontWeight.w900)),
                        ),
                        const SizedBox(height: 10),
                        ...order.items.map((line) {
                          final name = line['name'] as String? ?? '';
                          final quantity = line['quantity'] as int? ?? 0;
                          final lineTotal = (line['lineTotal'] as num?)?.toDouble() ?? 0;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              Expanded(child: Text('$name × $quantity')),
                              Text('₹${lineTotal.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            ]),
                          );
                        }),
                        const Divider(height: 20),
                        Text(hi ? 'पता: ${order.address}' : 'Address: ${order.address}',
                          style: const TextStyle(color: AppTheme.muted, height: 1.4)),
                        const SizedBox(height: 6),
                        Text(hi ? 'भुगतान नोट: ${order.paymentNote}' : 'Payment note: ${order.paymentNote}',
                          style: const TextStyle(color: AppTheme.muted, height: 1.4)),
                      ]),
                    ),
                  ],
                ),
              )),
            ],
          );
        },
      ),
      bottomNavigationBar: CustomerBottomNavigationBar(
        selectedIndex: 2,
        onDestinationSelected: (index) {
          if (index == 2) return;
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            return;
          }
          final page = index == 1
              ? const CustomerMenuScreen()
              : const CustomerProfileScreen();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => page),
            (route) => route.isFirst,
          );
        },
      ),
    );
  }
}

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'मेरा प्रोफाइल' : 'My Profile'),
      bottom: const HaridwarWelcomePoster(title: 'आपकी पसंद, आपका अपना खाता', subtitle: 'अपनी जानकारी और पसंद सँभालें।')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [AppTheme.forest, AppTheme.emerald],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(children: [
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                  color: AppTheme.gold.withOpacity(.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.gold.withOpacity(.7)),
                ),
                child: const Icon(Icons.person_rounded, color: AppTheme.gold, size: 38),
              ),
              const SizedBox(height: 12),
              Text(hi ? 'स्वाद का जादू ग्राहक' : 'Swad Ka Jadu Customer',
                style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text(hi ? 'अतिथि प्रोफाइल' : 'Guest profile',
                style: TextStyle(color: Colors.white.withOpacity(.78), fontSize: 13)),
            ]),
          ),
          const SizedBox(height: 18),
          Card(child: Column(children: [
            ListTile(
              leading: const Icon(Icons.language_rounded, color: AppTheme.emerald),
              title: Text(hi ? 'ऐप की भाषा' : 'App language'),
              subtitle: Text(hi ? 'हिन्दी' : 'English'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final selected = await showModalBottomSheet<String>(
                  context: context,
                  builder: (sheetContext) => SafeArea(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(title: Text(hi ? 'हिन्दी' : 'Hindi'),
                        onTap: () => Navigator.pop(sheetContext, 'hi')),
                      ListTile(title: const Text('English'),
                        onTap: () => Navigator.pop(sheetContext, 'en')),
                    ],
                  )),
                );
                if (selected != null) await AppSettings.instance.changeLanguage(selected);
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.support_agent_rounded, color: AppTheme.emerald),
              title: Text(hi ? 'ग्राहक सहायता' : 'Customer support'),
              subtitle: const Text('WhatsApp · 9877839519'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CustomerSupportScreen()),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: AppTheme.emerald),
              title: Text(hi ? 'ऐप के बारे में' : 'About the app'),
              subtitle: Text(hi ? 'स्वाद का जादू · शाकाहारी स्वाद' : 'Swad Ka Jadu · Vegetarian flavours'),
            ),
          ])),
          const SizedBox(height: 14),
          Text(
            hi
              ? 'नोट: वास्तविक OTP अकाउंट, सेव की गई प्रोफाइल और ऑर्डर डेटा अभी जुड़े नहीं हैं।'
              : 'Note: Real OTP accounts, saved profiles and order data are not connected yet.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.45),
          ),
        ],
      ),
      bottomNavigationBar: CustomerBottomNavigationBar(
        selectedIndex: 3,
        onDestinationSelected: (index) {
          if (index == 3) return;
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            return;
          }
          final page = index == 1
              ? const CustomerMenuScreen()
              : const CustomerOrdersScreen();
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => page),
            (route) => route.isFirst,
          );
        },
      ),
    );
  }
}


class CustomerSupportScreen extends StatelessWidget {
  const CustomerSupportScreen({super.key});

  Future<void> _openWhatsApp() async {
    final uri = Uri.parse('https://wa.me/919877839519');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final questions = hi
        ? <(String, String)>[
            ('मैं मेन्यू और कीमतें कहाँ देख सकता हूँ?', 'होम स्क्रीन से कैटेगरी चुनें या पूरा मेन्यू खोलें। दिखाई गई कीमतें ऐप में उपलब्ध मेन्यू के अनुसार हैं।'),
            ('क्या ऐप से ऑर्डर सीधे दुकान तक पहुँचता है?', 'अभी ऑर्डर, भुगतान और लाइव ट्रैकिंग की ऑनलाइन सुविधा सक्रिय नहीं है। कार्ट और चेकआउट फिलहाल प्रीव्यू हैं।'),
            ('कैटरिंग या बड़े ऑर्डर के लिए कैसे संपर्क करें?', 'होम स्क्रीन पर कैटरिंग एवं हलवाई बुकिंग खोलें। अतिरिक्त सहायता के लिए WhatsApp पर संपर्क करें।'),
            ('ऐप की भाषा कैसे बदलें?', 'प्रोफाइल स्क्रीन में ऐप की भाषा चुनें। हिन्दी और English उपलब्ध हैं।'),
          ]
        : <(String, String)>[
            ('Where can I see the menu and prices?', 'Choose a category on Home or open the full menu. Displayed prices follow the menu available in the app.'),
            ('Does an order go directly to the shop?', 'Online ordering, payment and live tracking are not active yet. Cart and checkout are previews only.'),
            ('How can I ask about catering or bulk orders?', 'Open Catering & Halwai Booking from Home. You can also contact support on WhatsApp.'),
            ('How do I change the app language?', 'Open App Language in your Profile. Hindi and English are available.'),
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(hi ? 'ग्राहक सहायता' : 'Customer Support'),
      
      bottom: const HaridwarWelcomePoster(title: 'सेवा और सहायता में हम साथ हैं', subtitle: 'आपकी सुविधा और संतुष्टि हमारी प्राथमिकता।')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.forest, AppTheme.emerald],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.support_agent_rounded,
                    color: AppTheme.gold, size: 38),
                const SizedBox(height: 12),
                Text(
                  hi ? 'हम आपकी मदद के लिए हैं' : 'We are here to help',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  hi
                      ? 'सामान्य सवालों के जवाब नीचे देखें या WhatsApp पर संदेश भेजें।'
                      : 'Find answers to common questions below or send us a message on WhatsApp.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(.82),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            hi ? 'अक्सर पूछे जाने वाले सवाल' : 'Frequently asked questions',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < questions.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ExpansionTile(
                    leading: const Icon(Icons.help_outline_rounded,
                        color: AppTheme.emerald),
                    title: Text(
                      questions[i].$1,
                      style: const TextStyle(
                        color: AppTheme.forest,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            questions[i].$2,
                            style: const TextStyle(
                              color: AppTheme.muted,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openWhatsApp,
              icon: const Icon(Icons.chat_rounded),
              label: Text(
                hi ? 'WhatsApp पर संपर्क करें · 9877839519' : 'Contact on WhatsApp · 9877839519',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hi
                ? 'नोट: WhatsApp संदेश आपके फोन के WhatsApp ऐप में खुलेगा।'
                : 'Note: The WhatsApp message will open in the WhatsApp app on your phone.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
