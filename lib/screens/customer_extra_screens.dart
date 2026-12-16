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


class HaridwarTravelGuideScreen extends StatelessWidget {
  const HaridwarTravelGuideScreen({super.key});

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
          const SizedBox(width: 11),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(
                color: AppTheme.forest, fontSize: 13,
                fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(detail, style: const TextStyle(
                color: AppTheme.muted, fontSize: 11, height: 1.45)),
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
        title: Text(title, style: const TextStyle(
          color: AppTheme.forest, fontWeight: FontWeight.w800, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(
          color: AppTheme.muted, fontSize: 11)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(detail, style: const TextStyle(
                  color: AppTheme.muted, height: 1.5, fontSize: 12)),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => _openMapSearch(mapQuery),
                    icon: const Icon(Icons.map_outlined, size: 17),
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
        bottom: const HaridwarWelcomePoster(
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
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2B202D), Color(0xFF654039)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.gold.withOpacity(.7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.waves_rounded, color: AppTheme.gold, size: 34),
                const SizedBox(height: 10),
                Text(
                  hi ? 'गंगा नगरी में आपका हार्दिक स्वागत है' :
                    'A heartfelt welcome to the city of the Ganga',
                  style: const TextStyle(color: Colors.white,
                    fontSize: 19, fontWeight: FontWeight.w900, height: 1.3),
                ),
                const SizedBox(height: 7),
                Text(
                  hi ? 'हरिद्वार के दर्शन, परंपराओं और स्थानीय अनुभवों को सम्मान और सावधानी के साथ जानें।' :
                    'Explore Haridwar’s sacred places, traditions and local experiences with respect and care.',
                  style: TextStyle(color: Colors.white.withOpacity(.84),
                    fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(hi ? 'अपनी यात्रा की जानकारी पाएँ' : 'Explore your visit',
            style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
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
          const SizedBox(height: 18),
          Text(
            hi ? 'पहली बार हरिद्वार आए हैं? यात्रा ऐसे सँवारें' :
              'First time in Haridwar? Plan your day',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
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
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.gold.withOpacity(.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.checklist_rounded, color: AppTheme.emerald),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    hi ? 'निकलने से पहले यह ज़रूर जाँचें' : 'Before you head out',
                    style: const TextStyle(color: AppTheme.forest,
                      fontWeight: FontWeight.w900, fontSize: 14),
                  )),
                ]),
                const SizedBox(height: 8),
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
                      const Icon(Icons.check_circle_outline_rounded,
                        color: AppTheme.emerald, size: 17),
                      const SizedBox(width: 8),
                      Expanded(child: Text(item, style: const TextStyle(
                        color: AppTheme.muted, fontSize: 12, height: 1.4))),
                    ],
                  ),
                )),
              ],
            ),
          ),
          const SizedBox(height: 8),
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
                const Icon(Icons.info_outline_rounded, color: AppTheme.emerald),
                const SizedBox(width: 9),
                Expanded(child: Text(
                  hi
                    ? 'महत्वपूर्ण: यह सामान्य यात्रा मार्गदर्शिका है। आरती के समय, मंदिर खुलने के घंटे, रास्ते, शुल्क और स्थानीय सुविधाएँ बदल सकती हैं। निकलने से पहले ताज़ा जानकारी की पुष्टि अवश्य करें।'
                    : 'Important: This is a general travel guide. Aarti schedules, temple hours, routes, fees and local facilities can change. Always verify current details before travelling.',
                  style: const TextStyle(color: AppTheme.muted,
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
