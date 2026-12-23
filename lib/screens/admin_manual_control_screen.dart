import 'package:flutter/material.dart';
import '../services/category_visibility_store.dart';
import 'admin_screen_visibility_screen.dart';
import '../theme/app_theme.dart';
import 'admin_gemini_settings_screen.dart';
import 'gemini_action_audit_screen.dart';
import 'admin_handover_screen.dart';
import 'admin_menu_manager_screen.dart';
import 'admin_model_manager_screen.dart';
import 'admin_home_screen.dart';
import 'admin_payment_settings_screen.dart';
import 'admin_customer_directory_screen.dart';
import 'admin_banner_studio_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_restaurant_partners_screen.dart';
import 'admin_rewards_screen.dart';
import 'admin_draft_manager_screen.dart';
import 'admin_gemini_chat_screen.dart';

class AdminManualControlScreen extends StatefulWidget {
  AdminManualControlScreen({super.key});
  @override
  State<AdminManualControlScreen> createState() => _AdminManualControlScreenState();
}

class _AdminManualControlScreenState extends State<AdminManualControlScreen> {
  bool _loading = true;
  static const List<Map<String, dynamic>> _categories = [
    {'id': 'breakfast', 'title': 'इंडियन नाश्ता', 'subtitle': 'सुबह का स्वाद', 'icon': Icons.free_breakfast_rounded},
    {'id': 'indian', 'title': 'इंडियन फूड', 'subtitle': 'देसी जायका', 'icon': Icons.restaurant_rounded},
    {'id': 'fast_food', 'title': 'फास्ट फूड', 'subtitle': 'झटपट स्वाद', 'icon': Icons.fastfood_rounded},
    {'id': 'chinese', 'title': 'चाइनीज', 'subtitle': 'मसालेदार मजा', 'icon': Icons.ramen_dining_rounded},
    {'id': 'south_indian', 'title': 'साउथ इंडियन', 'subtitle': 'दक्षिण भारतीय स्वाद', 'icon': Icons.dinner_dining_rounded},
    {'id': 'snacks', 'title': 'स्नैक्स', 'subtitle': 'हल्की भूख का साथी', 'icon': Icons.tapas_rounded},
    {'id': 'chaat_street_food', 'title': 'चाट स्ट्रीट फूड', 'subtitle': 'चाट और स्ट्रीट फूड', 'icon': Icons.ramen_dining_rounded},
    {'id': 'paratha_kulcha', 'title': 'परांठा कुलचा', 'subtitle': 'परांठे और कुलचे', 'icon': Icons.bakery_dining_rounded},
  ];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    await CategoryVisibilityStore.instance.load();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggle(String id, bool enabled) async {
    final saved = await CategoryVisibilityStore.instance.setVisible(id, enabled);
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('कम-से-कम एक कैटेगरी चालू रहनी चाहिए।')));
      return;
    }
    setState(() {});
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  Widget _module(IconData icon, String title, String detail, Widget screen, {Color color = AppTheme.emerald}) =>
    Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: color.withOpacity(0.10), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
        subtitle: Text(detail),
        trailing: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppTheme.adaptiveTextColor(AppTheme.muted)),
        onTap: () => _open(screen),
      ),
    );

  @override
  Widget build(BuildContext context) {
    final store = CategoryVisibilityStore.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text('सेटिंग · मैन्युअल कंट्रोल'),
        leading: IconButton(
          tooltip: 'वापस',
          onPressed: () => Navigator.maybePop(context),
          icon: Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: _loading ? Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _module(Icons.card_membership_rounded, 'ग्राहक लाभ एवं सम्मान', 'मासिक पात्रता और ऑर्डर नियंत्रण', const AdminRewardsScreen()),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppTheme.forest, AppTheme.emerald], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.18), blurRadius: 18, offset: Offset(0, 7))],
            ),
            child: Row(children: [
              Icon(Icons.settings_rounded, color: AppTheme.gold, size: 42),
              SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('मैन्युअल कंट्रोल सेंटर', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                SizedBox(height: 5),
                Text('ऐप के उपलब्ध कंट्रोल और एडमिन टूल एक जगह।', style: TextStyle(color: Colors.white70, height: 1.35)),
              ])),
            ]),
          ),
          SizedBox(height: 22),
          Text('ग्राहक ऐप नियंत्रण', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
          SizedBox(height: 5),
          _module(Icons.visibility_rounded, 'ग्राहक स्क्रीन दिखाएँ / छिपाएँ', 'मुख्य स्क्रीन, उनसे प्रभावित स्क्रीन और सुरक्षित लॉक देखें', const AdminScreenVisibilityScreen()),
          Card(child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('होम स्क्रीन कैटेगरी', style: TextStyle(fontWeight: FontWeight.w800))),
              Text('${store.visible.value.length} / ${_categories.length} चालू', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald), fontWeight: FontWeight.w800, fontSize: 12)),
            ]),
            SizedBox(height: 6),
            Text('यहाँ से ग्राहक को दिखाई देने वाली फूड कैटेगरी चालू या बंद करें।', style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
          ]))),
          ..._categories.map((item) {
            final id = item['id'] as String;
            return Card(child: SwitchListTile(
              secondary: Icon(item['icon'] as IconData, color: AppTheme.emerald),
              title: Text(item['title'] as String, style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(item['subtitle'] as String),
              value: store.visible.value.contains(id),
              activeColor: AppTheme.emerald,
              onChanged: (value) => _toggle(id, value),
            ));
          }),
          SizedBox(height: 22),
          Text('एडमिन कंट्रोल सेंटर', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
          SizedBox(height: 8),
          Text('बिक्री और भुगतान', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
          _module(Icons.receipt_long_rounded, 'ऑर्डर और कैटरिंग नियंत्रण', 'ऑर्डर स्थिति, भुगतान सत्यापन और कैटरिंग अनुरोध', AdminOrdersScreen()),
          _module(Icons.qr_code_rounded, 'पेमेंट सेटिंग / QR कोड', 'UPI ID, QR और प्राप्तकर्ता विवरण बदलें', AdminPaymentSettingsScreen()),
          SizedBox(height: 12),
          Text('मेन्यू और ग्राहक', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
          _module(Icons.store_mall_directory_rounded, 'रेस्टोरेंट पार्टनर और प्रोडक्ट मंजूरी', 'होटल/रेस्टोरेंट पंजीकरण जाँचें और उनके प्रोडक्ट मंजूर करें', AdminRestaurantPartnersScreen()),
          _module(Icons.restaurant_menu_rounded, 'पुराना एडमिन मेन्यू रिकॉर्ड', 'पुराने रिकॉर्ड सुरक्षित रखें; यह नया पार्टनर कैटलॉग नहीं है', AdminMenuManagerScreen()),
          _module(Icons.people_alt_rounded, 'पंजीकृत ग्राहक सूची', 'ग्राहक रिकॉर्ड देखें; निजी रिकॉर्ड सुरक्षित रहें', AdminCustomerDirectoryScreen()),
          _module(Icons.photo_library_rounded, 'बैनर और ऑफर स्टूडियो', 'ग्राहक ऐप के बैनर और प्रचार सामग्री तैयार करें', AdminBannerStudioScreen()),
          SizedBox(height: 12),
          Text('AI और ड्राफ्ट प्रबंधन', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
          _module(Icons.chat_rounded, 'एडमिन AI चैट', 'सामान्य बातचीत और कमांड इनपुट', AdminGeminiChatScreen()),
          _module(Icons.drafts_rounded, 'ड्राफ्ट बॉक्स', 'AI के प्रस्ताव देखें; मंजूरी के बिना लागू नहीं होंगे', AdminDraftManagerScreen()),
          _module(Icons.key_rounded, 'Gemini API सेटिंग', 'API Key और कनेक्शन टेस्ट', AdminGeminiSettingsScreen()),
          _module(Icons.memory_rounded, 'AI मॉडल मैनेजर', 'उपलब्ध AI मॉडल सेटिंग', AdminModelManagerScreen()),
          SizedBox(height: 12),
          Text('सिस्टम और रिकॉर्ड', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
          _module(Icons.swap_horiz_rounded, 'Handover और गतिविधि', 'कार्य हस्तांतरण का स्थानीय रिकॉर्ड', AdminHandoverScreen()),
          _module(Icons.receipt_long_rounded, 'Gemini Action Log', 'AI द्वारा किए गए काम और उनके परिणाम देखें', GeminiActionAuditScreen()),
          _module(Icons.health_and_safety_rounded, 'ऐप हेल्थ', 'मॉड्यूल और कनेक्शन की स्थिति', AdminAppHealthScreen(), color: Colors.teal),
          SizedBox(height: 14),
          Card(child: Padding(padding: EdgeInsets.all(14), child: Text(
            'सुरक्षा: Gemini को सीमित स्थानीय एक्शन मिले हैं—वह मेन्यू का नाम/विवरण और कैटेगरी दृश्यता बदल सकता है तथा Draft बना सकता है। ये बदलाव केवल इसी फोन के स्थानीय डेटा पर लागू होते हैं, सभी ग्राहकों के साझा डेटा पर नहीं। वह ऐप कोड, कीमत, भुगतान, पासवर्ड या ग्राहक के निजी डेटा में बदलाव नहीं कर सकता। बड़े और संवेदनशील बदलावों के लिए मालिक की मंजूरी जरूरी है।',
            style: TextStyle(fontSize: 12, height: 1.5, color: AppTheme.adaptiveTextColor(AppTheme.muted)),
          ))),
        ],
      ),
    );
  }
}
