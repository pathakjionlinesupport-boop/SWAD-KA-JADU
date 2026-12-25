import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'admin_draft_manager_screen.dart';
import 'admin_gemini_chat_screen.dart';
import 'admin_gemini_settings_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_customer_directory_screen.dart';
import 'admin_membership_cards_screen.dart';
import 'admin_payment_settings_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_identity.dart';

class AdminHomeScreen extends StatefulWidget {
  AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  bool _locking = false;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _lockAdmin() async {
    if (_locking) return;
    setState(() => _locking = true);
    try {
      await FirebaseAuth.instance.signOut();
      try {
        await GoogleSignIn().signOut();
      } catch (error) {
        debugPrint('Google picker sign-out failed: ' + error.toString());
      }
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      debugPrint('Admin sign-out failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('सुरक्षित लॉक नहीं हो सका। दोबारा प्रयास करें।')),
        );
      }
    } finally {
      if (mounted) setState(() => _locking = false);
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  void _openApplicationOption(String value) {
    switch (value) {
      case 'payment': _open(const AdminPaymentSettingsScreen()); break;
      case 'customers': _open(AdminCustomerDirectoryScreen()); break;
      case 'membership': _open(const AdminMembershipCardsScreen()); break;
      case 'gemini': _open(AdminGeminiSettingsScreen()); break;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(mainAxisSize: MainAxisSize.min, children: [BrandEmblem(size: 34), const SizedBox(width: 9), Flexible(child: BrandWordmark(compact: true))]),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'एप्लिकेशन सेटिंग',
          icon: const Icon(Icons.tune_rounded),
          onSelected: _openApplicationOption,
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'payment', child: Text('पेमेंट और QR सेटिंग')),
            PopupMenuItem(value: 'customers', child: Text('पंजीकृत ग्राहक जानकारी')),
            PopupMenuItem(value: 'membership', child: Text('सदस्यता कार्ड सेटिंग')),
            PopupMenuItem(value: 'gemini', child: Text('Gemini API Key सेटिंग')),
          ],
        ),
        PopupMenuButton<String>(
          tooltip: 'ऑर्डर और ड्राफ्ट',
          icon: const Icon(Icons.receipt_long_rounded),
          onSelected: (value) {
            if (value == 'orders') _open(AdminOrdersScreen());
            if (value == 'drafts') _open(AdminDraftManagerScreen());
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'orders', child: Text('सभी ऑर्डर और बुकिंग')),
            PopupMenuItem(value: 'drafts', child: Text('ड्राफ्ट बॉक्स')),
          ],
        ),
        IconButton(
          tooltip: 'लॉगआउट करें',
          onPressed: _locking ? null : _lockAdmin,
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    ),
    body: SafeArea(child: AdminOrdersScreen(embedded: true)),
  );
}

class AdminAppHealthScreen extends StatefulWidget {
  AdminAppHealthScreen({super.key});

  @override
  State<AdminAppHealthScreen> createState() => _AdminAppHealthScreenState();
}

class _AdminAppHealthScreenState extends State<AdminAppHealthScreen> {
  late final Future<bool> _apiKeyStatus;

  @override
  void initState() {
    super.initState();
    _apiKeyStatus = GeminiApiService.instance.hasApiKey();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('APP HEALTH')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('सिस्टम स्थिति', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
                SizedBox(height: 8),
                Text('यह स्क्रीन ऐप में मौजूद सुविधाओं की वर्तमान विकास-स्थिति बताती है। यह फोन से सर्वर या GitHub की लाइव जाँच नहीं करती।'),
              ],
            ),
          ),
        ),
        _healthItem(Icons.check_circle, 'Welcome और भाषा चयन', 'स्क्रीन उपलब्ध · चयन सुरक्षित रहता है', true),
        _healthItem(Icons.check_circle, 'गुप्त Admin Gate', '7 टैप और केवल स्वीकृत दो Google Gmail से प्रवेश', true),
        _healthItem(Icons.check_circle, 'AI Chat और Draft रिकॉर्ड', 'निर्देश व ड्राफ्ट स्थानीय रूप से सुरक्षित होते हैं', true),
        _healthItem(Icons.check_circle, 'Gemini डिफॉल्ट मॉडल', 'gemini-3.5-flash-lite', true),
        _healthItem(Icons.check_circle, 'Handover रजिस्टर', 'मालिक द्वारा दर्ज स्थानीय रिकॉर्ड', true),
        FutureBuilder<bool>(
          future: _apiKeyStatus,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return _healthItem(Icons.hourglass_empty, 'Gemini API Key', 'फोन में सेव Key की स्थिति जाँची जा रही है', false);
            }
            if (snapshot.hasError) {
              return _healthItem(Icons.warning_amber_rounded, 'Gemini API Key', 'सेव स्थिति पढ़ी नहीं जा सकी; Gemini API Settings खोलकर जाँचें', false);
            }
            final configured = snapshot.data == true;
            return _healthItem(
              configured ? Icons.key_rounded : Icons.info_outline,
              'Gemini API Key',
              configured
                  ? 'API Key फोन में सेव है। वास्तविक कनेक्शन की पुष्टि के लिए Settings में Test Connection चलाएँ।'
                  : 'API Key अभी सेव नहीं है। Gemini API Settings में Key डालकर सेव करें।',
              configured,
              status: configured ? 'Key सेव' : 'बाकी',
            );
          },
        ),
        _healthItem(Icons.check_circle, 'ग्राहक ऑर्डर और भुगतान प्रमाण', 'Firestore में सुरक्षित सेव; एडमिन पैनल में लाइव ऑर्डर सूची और UTR/स्क्रीनशॉट जाँच', true),
        _healthItem(Icons.info_outline, 'वास्तविक मेन्यू डेटा', 'असली आइटम, कीमत और फोटो मालिक से मिलने बाकी हैं', false),
        SizedBox(height: 12),
        Text('सुरक्षा नियम: मालिक की मंजूरी के बिना कोई AI बदलाव प्रकाशित नहीं होगा।', style: TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  static Widget _healthItem(IconData icon, String title, String detail, bool available, {String? status}) => Card(
    child: ListTile(
      leading: Icon(icon, color: available ? AppTheme.adaptiveTextColor(AppTheme.emerald) : AppTheme.adaptiveTextColor(Colors.black)),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(detail),
      trailing: Text(status ?? (available ? 'उपलब्ध' : 'बाकी'), style: TextStyle(fontSize: 11, color: available ? AppTheme.adaptiveTextColor(AppTheme.emerald) : AppTheme.adaptiveTextColor(Colors.black), fontWeight: FontWeight.bold)),
    ),
  );
}
