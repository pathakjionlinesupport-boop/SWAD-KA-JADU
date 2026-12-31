import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'admin_owner_manual_screen.dart';
import 'admin_intelligent_diary_screen.dart';
import 'admin_government_schemes_screen.dart';
import 'admin_gemini_settings_screen.dart';
import 'admin_local_security_screen.dart';
import 'admin_customer_directory_screen.dart';
import 'admin_membership_cards_screen.dart';
import 'admin_payment_settings_screen.dart';
import 'admin_work_registry_screen.dart';
import 'admin_platform_settings_screen.dart';
import 'admin_food_city_controls_screen.dart';
import 'admin_provider_approval_screen.dart';
import 'admin_service_matching_screen.dart';
import 'admin_gemini_matching_screen.dart';
import 'admin_service_controls_screen.dart';
import '../services/app_update_service.dart';

class AdminManualSettingsScreen extends StatelessWidget {
  const AdminManualSettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Widget _item(BuildContext context, IconData icon, String title, String detail, Widget screen) =>
      Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(icon),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(detail),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _open(context, screen),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [
      BrandEmblem(size: 30), const SizedBox(width: 9),
      const Expanded(child: Text('MANUAL SETTING', maxLines: 1, overflow: TextOverflow.ellipsis)),
    ])),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: Text('पुराने सभी मैन्युअल नियंत्रण यहीं सुरक्षित हैं। किसी सुविधा को हटाया नहीं गया है।',
          style: TextStyle(fontSize: 13)),
      ),
      _item(context, Icons.tune_rounded, 'केंद्रीय ऐप और संपर्क सेटिंग', 'ग्राहक को दिखने वाली संपर्क जानकारी और लिंक', const AdminPlatformSettingsScreen()),
      _item(context, Icons.toggle_on_rounded, 'सभी सेवाएँ चालू / बंद', 'Intelligent और सेवा मॉड्यूल नियंत्रण', const AdminServiceControlsScreen()),
      _item(context, Icons.location_city_rounded, 'खाना: शहर चालू / बंद', 'Haridwar और अन्य Food service city controls', const AdminFoodCityControlsScreen()),
      _item(context, Icons.verified_user_rounded, 'Provider और Product मंजूरी', 'Worker, Restaurant, Product, वाहन/कमरा/Catering और Marriage profile', const AdminProviderApprovalScreen()),
      _item(context, Icons.payments_rounded, 'पेमेंट और QR सेटिंग', 'UPI, QR, बैंक विवरण और PayPal जानकारी', const AdminPaymentSettingsScreen()),
      _item(context, Icons.people_alt_rounded, 'ग्राहक जानकारी', 'पंजीकृत ग्राहक रिकॉर्ड देखना और खोजना', AdminCustomerDirectoryScreen()),
      _item(context, Icons.card_membership_rounded, 'सदस्यता कार्ड सेटिंग', 'मौजूदा membership cards का नियंत्रण', const AdminMembershipCardsScreen()),
      _item(context, Icons.favorite_rounded, 'विवाह और सेवा Matching', 'Matching प्रस्ताव और दोनों पक्षों की सहमति', AdminGeminiMatchingScreen()),
      _item(context, Icons.directions_car_rounded, 'गाड़ी / कमरा / Catering Matching', 'Provider प्रस्तावों का मैन्युअल निर्णय', const AdminServiceMatchingScreen()),
      _item(context, Icons.account_balance_rounded, 'सरकारी स्कीम प्रबंधन', 'स्कीम और नौकरी requests / processing', const AdminGovernmentSchemesScreen()),
      _item(context, Icons.security_rounded, 'Admin सुरक्षा', 'Biometric, Authenticator और recovery विकल्प', AdminLocalSecurityScreen()),
      _item(context, Icons.key_rounded, 'Gemini Worker सेटिंग जानकारी', 'सुरक्षित API key की स्थिति; key मोबाइल में नहीं दिखाई जाती', AdminGeminiSettingsScreen()),
      _item(context, Icons.system_update_alt_rounded, 'ऐप अपडेट जाँचें', 'उपलब्ध ऐप अपडेट की मैन्युअल जाँच',
        _ActionScreen(onOpen: () => AppUpdateService.instance.checkForUpdate(manual: true))),
      _item(context, Icons.menu_book_rounded, 'Intelligent Diary · वास्तविक काम का रिकॉर्ड', 'हर कार्रवाई, तरीका, जिम्मेदार, कारण, परिणाम और बाकी काम', const AdminIntelligentDiaryScreen()),
      _item(context, Icons.help_outline_rounded, 'मेरे लिए मैन्युअल', 'आसान हिंदी में Chat, Draft, Order, Manual और 95% / 5% की गाइड', const AdminOwnerManualScreen()),
      _item(context, Icons.list_alt_rounded, 'पुरानी Work Registry · कार्य सूची', 'पहले से मौजूद workflow सूची और roadmap; वास्तविक diary अलग है', const AdminWorkRegistryScreen()),
    ]),
  );
}

class _ActionScreen extends StatelessWidget {
  const _ActionScreen({required this.onOpen});
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        onOpen();
        Navigator.of(context).maybePop();
      }
    });
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
