import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/app_update_service.dart';
import '../services/gemini_matching_service.dart';
import '../services/intelligent_diary_service.dart';
import 'admin_government_schemes_screen.dart';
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
import 'admin_gemini_matching_screen.dart';
import 'admin_service_controls_screen.dart';
import 'admin_smart_draft_box_screen.dart';
import 'admin_manual_settings_screen.dart';
import 'admin_smart_order_box_screen.dart';
import '../widgets/brand_identity.dart';

class AdminHomeScreen extends StatefulWidget {
  AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  bool _locking = false;
  bool _providerMatchingRunning = false;
  bool _providerMatchingQueued = false;
  bool _serviceMatchingRunning = false;
  bool _serviceMatchingQueued = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _travelBookingsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _cateringBookingsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _specialBookingsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _marriageProfilesSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _intelligentSettingsSubscription;

  @override
  void initState() {
    super.initState();
    _listenForMatchingEvents();
  }

  void _listenForMatchingEvents() {
    final db = FirebaseFirestore.instance;
    // Event listeners replace polling. AI only creates proposals; Admin still confirms.
    _travelBookingsSubscription = db.collection('haridwarTravelBookings')
        .where('bookingStatus', isEqualTo: 'pending').snapshots()
        .listen((_) => _queueProviderMatching(),
            onError: (Object error) => debugPrint('Travel matching listener: $error'));
    _cateringBookingsSubscription = db.collection('cateringBookings')
        .where('bookingStatus', isEqualTo: 'pending').snapshots()
        .listen((_) => _queueProviderMatching(),
            onError: (Object error) => debugPrint('Catering matching listener: $error'));
    _specialBookingsSubscription = db.collection('specialServiceBookings')
        .where('bookingStatus', isEqualTo: 'pending').snapshots()
        .listen((_) => _queueServiceMatching(),
            onError: (Object error) => debugPrint('Service matching listener: $error'));
    _marriageProfilesSubscription = db.collection('marriageProfiles')
        .where('status', isEqualTo: 'approved').snapshots()
        .listen((_) => _queueServiceMatching(),
            onError: (Object error) => debugPrint('Marriage matching listener: $error'));
    _intelligentSettingsSubscription = db.doc('serviceControls/current').snapshots()
        .listen((snapshot) {
      if (snapshot.data()?['intelligentEnabled'] != false) {
        _queueProviderMatching();
        _queueServiceMatching();
      }
    }, onError: (Object error) => debugPrint('Intelligent settings listener: $error'));
  }

  void _queueProviderMatching() {
    if (_providerMatchingRunning) {
      _providerMatchingQueued = true;
      return;
    }
    unawaited(_runAutomaticProviderMatching());
  }

  Future<void> _runAutomaticProviderMatching() async {
    if (_providerMatchingRunning) {
      _providerMatchingQueued = true;
      return;
    }
    _providerMatchingRunning = true;
    try {
      do {
        _providerMatchingQueued = false;
        await GeminiMatchingService.instance.runProviderBatch();
      } while (_providerMatchingQueued && mounted && !_locking);
    } catch (error) {
      debugPrint('Automatic provider matching deferred: $error');
      try {
        await IntelligentDiaryService.instance.record(
          action: 'Automatic provider matching failed',
          how: 'Admin app Firestore listener → Gemini provider matching batch',
          why: 'Pending vehicle/room/catering booking matching',
          result: error.toString(), status: 'failed', workDone: 0, workRemaining: 1);
      } catch (_) {}
    } finally {
      _providerMatchingRunning = false;
      if (_providerMatchingQueued && mounted && !_locking) _queueProviderMatching();
    }
  }

  void _queueServiceMatching() {
    if (_serviceMatchingRunning) {
      _serviceMatchingQueued = true;
      return;
    }
    unawaited(_runAutomaticServiceMatching());
  }

  Future<void> _runAutomaticServiceMatching() async {
    if (_serviceMatchingRunning) {
      _serviceMatchingQueued = true;
      return;
    }
    _serviceMatchingRunning = true;
    try {
      do {
        _serviceMatchingQueued = false;
        await GeminiMatchingService.instance.runBatch();
      } while (_serviceMatchingQueued && mounted && !_locking);
    } catch (error) {
      debugPrint('Automatic service/marriage matching deferred: $error');
      try {
        await IntelligentDiaryService.instance.record(
          action: 'Automatic service/marriage matching failed',
          how: 'Admin app Firestore listener → Gemini service/marriage matching batch',
          why: 'Pending special service or approved marriage profile matching',
          result: error.toString(), status: 'failed', workDone: 0, workRemaining: 1);
      } catch (_) {}
    } finally {
      _serviceMatchingRunning = false;
      if (_serviceMatchingQueued && mounted && !_locking) _queueServiceMatching();
    }
  }

  @override
  void dispose() {
    _travelBookingsSubscription?.cancel();
    _cateringBookingsSubscription?.cancel();
    _specialBookingsSubscription?.cancel();
    _marriageProfilesSubscription?.cancel();
    _intelligentSettingsSubscription?.cancel();
    super.dispose();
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

  // ignore: unused_element
  void _openApplicationOption(String value) {
    switch (value) {
      case 'government_schemes': _open(const AdminGovernmentSchemesScreen()); break;
      case 'platform': _open(const AdminPlatformSettingsScreen()); break;
      case 'food_cities': _open(const AdminFoodCityControlsScreen()); break;
      case 'provider_approvals': _open(const AdminProviderApprovalScreen()); break;
      case 'service_matching': _open(const AdminServiceMatchingScreen()); break;
      case 'gemini_matching': _open(AdminGeminiMatchingScreen()); break;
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

  Widget _adminQuickAction(BuildContext context, {required IconData icon, required String title, required String subtitle, required Color accent, required VoidCallback onTap}) {
    return Expanded(child: Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), border: Border.all(color: accent.withOpacity(.28))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 38, height: 38, decoration: BoxDecoration(color: accent.withOpacity(.12), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: accent, size: 21)),
            const SizedBox(height: 7),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: Theme.of(context).colorScheme.onSurface.withOpacity(.62))),
          ]),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(mainAxisSize: MainAxisSize.min, children: [const BrandEmblem(size: 36), const SizedBox(width: 9), const Flexible(child: BrandWordmark(compact: true))]),
      actions: [IconButton(tooltip: 'लॉगआउट करें', onPressed: _locking ? null : _lockAdmin, icon: const Icon(Icons.logout_rounded))],
    ),
    body: SafeArea(child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('OWNER WORKSPACE', style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
          const SizedBox(height: 4),
          const Text('आपका नियंत्रण केंद्र', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 11),
          Row(children: [
            _adminQuickAction(context, icon: Icons.inbox_rounded, title: 'Draft Box', subtitle: 'प्रस्ताव देखें', accent: AppTheme.crimson, onTap: () => _open(const AdminSmartDraftBoxScreen())),
            const SizedBox(width: 8),
            _adminQuickAction(context, icon: Icons.receipt_long_rounded, title: 'Order Box', subtitle: 'ऑर्डर देखें', accent: AppTheme.emerald, onTap: () => _open(const AdminSmartOrderBoxScreen())),
            const SizedBox(width: 8),
            _adminQuickAction(context, icon: Icons.tune_rounded, title: 'Manual Setting', subtitle: 'नियंत्रण', accent: AppTheme.gold, onTap: () => _open(const AdminManualSettingsScreen())),
          ]),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
        child: Row(children: [
          Container(width: 34, height: 34, decoration: BoxDecoration(color: AppTheme.forest.withOpacity(.10), borderRadius: BorderRadius.circular(11)), child: Icon(Icons.forum_rounded, color: AppTheme.forest, size: 19)),
          const SizedBox(width: 9),
          const Expanded(child: Text('SMART CHAT BOX', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: .35))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: AppTheme.emerald.withOpacity(.10), borderRadius: BorderRadius.circular(20)), child: Text('OWNER ONLY', style: TextStyle(color: AppTheme.emerald, fontSize: 9, fontWeight: FontWeight.w900))),
        ]),
      ),
      const Divider(height: 1),
      Expanded(child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: ClipRRect(borderRadius: BorderRadius.circular(18), child: AdminGeminiChatScreen(embedded: true)),
      )),
    ])),
  );

}

