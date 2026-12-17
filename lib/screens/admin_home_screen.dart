import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/owner_security_service.dart';
import '../services/admin_draft_store.dart';
import '../services/gemini_api_service.dart';
import 'admin_chat_center_screen.dart';
import 'admin_draft_manager_screen.dart';
import 'admin_gemini_chat_screen.dart';
import 'admin_manual_control_screen.dart';
import 'admin_customer_directory_screen.dart';
import '../theme/app_theme.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late Future<List<AdminDraft>> _draftsFuture;
  bool _locking = false;

  @override
  void initState() {
    super.initState();
    _refreshDashboard();
  }

  void _refreshDashboard() {
    _draftsFuture = AdminDraftStore.instance.load();
  }

  Future<void> _lockAdmin() async {
    if (_locking) return;
    setState(() => _locking = true);
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      debugPrint('Admin sign-out failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('सुरक्षित लॉक नहीं हो सका। दोबारा प्रयास करें।')),
        );
      }
    } finally {
      if (mounted) setState(() => _locking = false);
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) setState(_refreshDashboard);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('SMART ADMIN PANEL'),
      actions: [
        IconButton(
          tooltip: 'स्मार्ट कमांड सेंटर',
          onPressed: () => _open(const AdminChatCenterScreen()),
          icon: const Icon(Icons.hub_rounded),
        ),
        IconButton(
          tooltip: 'सेटिंग / मैन्युअल कंट्रोल',
          onPressed: () => _open(const AdminManualControlScreen()),
          icon: const Icon(Icons.settings_rounded),
        ),
        IconButton(
          tooltip: 'लॉक करें',
          onPressed: _locking ? null : _lockAdmin,
          icon: const Icon(Icons.lock_rounded),
        ),
      ],
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
        child: Column(
          children: [
            const Expanded(
              child: AdminGeminiChatScreen(embedded: true),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _open(const AdminCustomerDirectoryScreen()),
                icon: const Icon(Icons.people_alt_rounded),
                label: const Text('पंजीकृत ग्राहक सूची'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _open(const AdminDraftManagerScreen()),
                icon: const Icon(Icons.drafts_rounded),
                label: const Text('ड्राफ्ट बॉक्स खोलें'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            const SizedBox(height: 5),
            FutureBuilder<List<AdminDraft>>(
              future: _draftsFuture,
              builder: (context, snapshot) {
                final drafts = snapshot.data ?? const <AdminDraft>[];
                final pending = drafts.where((draft) => draft.status == 'pending').length;
                final approved = drafts.where((draft) => draft.status == 'approved' || draft.status == 'applied').length;
                final rejected = drafts.where((draft) => draft.status == 'rejected').length;
                return Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.forest, AppTheme.emerald]),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.gold.withOpacity(.7)),
                    boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(.13), blurRadius: 14, offset: const Offset(0, 5))],
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _summaryCount('कुल', drafts.length, color: AppTheme.gold),
                        _summaryCount('लंबित', pending, color: const Color(0xFFFFD98A)),
                        _summaryCount('मंजूर', approved, color: const Color(0xFFB8F0C8)),
                        _summaryCount('अस्वीकृत', rejected, color: const Color(0xFFFFB8B8)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );

  static Widget _summaryCount(String label, int value, {Color color = AppTheme.forest}) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$value', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
    ],
  );


}

class AdminAppHealthScreen extends StatefulWidget {
  const AdminAppHealthScreen({super.key});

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
    appBar: AppBar(title: const Text('APP HEALTH')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('सिस्टम स्थिति', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppTheme.forest)),
                SizedBox(height: 8),
                Text('यह स्क्रीन ऐप में मौजूद सुविधाओं की वर्तमान विकास-स्थिति बताती है। यह फोन से सर्वर या GitHub की लाइव जाँच नहीं करती।'),
              ],
            ),
          ),
        ),
        _healthItem(Icons.check_circle, 'Welcome और भाषा चयन', 'स्क्रीन उपलब्ध · चयन सुरक्षित रहता है', true),
        _healthItem(Icons.check_circle, 'गुप्त Admin Gate', '7 टैप, निजी 6-अंकीय PIN और अतिरिक्त पुष्टि', true),
        _healthItem(Icons.check_circle, 'AI Chat और Draft रिकॉर्ड', 'निर्देश व ड्राफ्ट स्थानीय रूप से सुरक्षित होते हैं', true),
        _healthItem(Icons.check_circle, 'AI Model Manager', 'केवल gemini-3.5-flash-lite मॉडल उपलब्ध', true),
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
        _healthItem(Icons.info_outline, 'ऑनलाइन भुगतान और ऑर्डर सर्वर', 'अभी demo/preview अवस्था; वास्तविक gateway/backend नहीं जुड़ा', false),
        _healthItem(Icons.info_outline, 'वास्तविक मेन्यू डेटा', 'असली आइटम, कीमत और फोटो मालिक से मिलने बाकी हैं', false),
        const SizedBox(height: 12),
        const Text('सुरक्षा नियम: मालिक की मंजूरी के बिना कोई AI बदलाव प्रकाशित नहीं होगा।', style: TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  static Widget _healthItem(IconData icon, String title, String detail, bool available, {String? status}) => Card(
    child: ListTile(
      leading: Icon(icon, color: available ? AppTheme.emerald : Colors.orange),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(detail),
      trailing: Text(status ?? (available ? 'उपलब्ध' : 'बाकी'), style: TextStyle(fontSize: 11, color: available ? AppTheme.emerald : Colors.orange, fontWeight: FontWeight.bold)),
    ),
  );
}

class ChangeOwnerPinScreen extends StatefulWidget {
  const ChangeOwnerPinScreen({super.key});

  @override
  State<ChangeOwnerPinScreen> createState() => _ChangeOwnerPinScreenState();
}

class _ChangeOwnerPinScreenState extends State<ChangeOwnerPinScreen> {
  final TextEditingController _old = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _error;

  Future<void> _change() async {
    final security = OwnerSecurityService.instance;
    if (await security.isAttemptLocked()) {
      setState(() => _error = 'बहुत प्रयास हुए। एक मिनट बाद कोशिश करें।');
      return;
    }
    if (!await security.verify(_old.text)) {
      final locked = await security.recordFailedPinAttempt();
      setState(() => _error = locked
          ? '5 गलत प्रयास हो चुके हैं। एक मिनट के लिए प्रवेश लॉक है।'
          : 'वर्तमान मास्टर कोड गलत है।');
      return;
    }
    if (_new.text != _confirm.text || !RegExp(r'^\d{6}$').hasMatch(_new.text)) {
      setState(() => _error = 'नया कोड दोनों जगह समान 6 अंकों का होना चाहिए।');
      return;
    }
    await OwnerSecurityService.instance.setPin(_new.text);
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('मास्टर कोड बदलें')),
    body: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        TextField(controller: _old, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'वर्तमान कोड', border: OutlineInputBorder())),
        TextField(controller: _new, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'नया 6 अंकों का कोड', border: OutlineInputBorder())),
        TextField(controller: _confirm, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, decoration: const InputDecoration(labelText: 'नया कोड दोबारा', border: OutlineInputBorder())),
        if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
        ElevatedButton(onPressed: _change, child: const Text('कोड अपडेट करें')),
      ],
    ),
  );
}
