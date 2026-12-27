import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/app_update_service.dart';
import '../services/gemini_matching_service.dart';
import 'admin_draft_manager_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_gemini_chat_screen.dart';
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
import 'admin_service_controls_screen.dart';
import '../widgets/brand_identity.dart';

class AdminHomeScreen extends StatefulWidget {
  AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  bool _locking = false;
  bool _providerMatchingRunning = false;
  Timer? _providerMatchingTimer;

  @override
  void initState() {
    super.initState();
    // On Admin entry, automatically scan pending vehicle/room/catering requests.
    // Gemini only creates review proposals; it never confirms or contacts anyone.
    Future<void>.delayed(Duration.zero, _runAutomaticProviderMatching);
    _providerMatchingTimer = Timer.periodic(const Duration(minutes: 10), (_) {
      if (mounted && !_locking) _runAutomaticProviderMatching();
    });
  }

  @override
  void dispose() {
    _providerMatchingTimer?.cancel();
    super.dispose();
  }

  Future<void> _runAutomaticProviderMatching() async {
    if (_providerMatchingRunning) return;
    _providerMatchingRunning = true;
    try {
      await GeminiMatchingService.instance.runProviderBatch();
    } catch (error) {
      debugPrint('Automatic provider matching deferred: $error');
    } finally {
      _providerMatchingRunning = false;
    }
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
      case 'platform': _open(const AdminPlatformSettingsScreen()); break;
      case 'food_cities': _open(const AdminFoodCityControlsScreen()); break;
      case 'provider_approvals': _open(const AdminProviderApprovalScreen()); break;
      case 'service_matching': _open(const AdminServiceMatchingScreen()); break;
      case 'service_controls': _open(const AdminServiceControlsScreen()); break;
      case 'payment': _open(const AdminPaymentSettingsScreen()); break;
      case 'customers': _open(AdminCustomerDirectoryScreen()); break;
      case 'membership': _open(const AdminMembershipCardsScreen()); break;
      case 'gemini': _open(AdminGeminiSettingsScreen()); break;
      case 'security': _open(AdminLocalSecurityScreen()); break;
      case 'gemini_chat': _open(AdminGeminiChatScreen()); break;
      case 'app_update': AppUpdateService.instance.checkForUpdate(manual: true); break;
      case 'work_registry': _open(const AdminWorkRegistryScreen()); break;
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
            PopupMenuItem(value: 'platform', child: Text('केंद्रीय ऐप और संपर्क सेटिंग')),
            PopupMenuItem(value: 'food_cities', child: Text('खाना: शहर चालू / बंद')),
            PopupMenuItem(value: 'provider_approvals', child: Text('Worker / Restaurant / Product मंजूरी')),
            PopupMenuItem(value: 'service_matching', child: Text('गाड़ी / कमरा / Catering Match')),
            PopupMenuItem(value: 'service_controls', child: Text('सभी सेवाएँ चालू / बंद')),
            PopupMenuItem(value: 'payment', child: Text('पेमेंट और QR सेटिंग')),
            PopupMenuItem(value: 'customers', child: Text('पंजीकृत ग्राहक जानकारी')),
            PopupMenuItem(value: 'membership', child: Text('सदस्यता कार्ड सेटिंग')),
            PopupMenuItem(value: 'gemini', child: Text('Gemini API Key सेटिंग')),
            PopupMenuItem(value: 'security', child: Text('एडमिन सुरक्षा सेटिंग')),
            PopupMenuItem(value: 'gemini_chat', child: Text('Gemini कमांड चैट')),
            PopupMenuItem(value: 'app_update', child: Text('ऐप अपडेट जाँचें')),
            PopupMenuItem(value: 'work_registry', child: Text('काम का बँटवारा: Admin / Automatic')),
          ],
        ),
        PopupMenuButton<String>(
          tooltip: 'ऑर्डर और ड्राफ्ट',
          icon: const Icon(Icons.receipt_long_rounded),
          onSelected: (value) {
            if (value == 'drafts') _open(AdminDraftManagerScreen());
          },
          itemBuilder: (context) => const [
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
    body: SafeArea(child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Row(children: [
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('सभी ऑर्डर और बुकिंग', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            Text('खाना • कैटरिंग • यात्रा • विशेष काम', style: TextStyle(fontSize: 11)),
          ])),
          const Icon(Icons.inbox_rounded),
        ]),
      ),
      Expanded(child: AdminOrdersScreen(embedded: true)),
    ])),
  );
}

