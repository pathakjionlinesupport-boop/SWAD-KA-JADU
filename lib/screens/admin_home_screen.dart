import 'package:flutter/material.dart';
import '../services/owner_security_service.dart';
import '../services/admin_draft_store.dart';
import '../services/gemini_api_service.dart';
import 'admin_draft_manager_screen.dart';
import 'admin_chat_center_screen.dart';
import 'admin_model_manager_screen.dart';
import 'admin_gemini_settings_screen.dart';
import 'admin_gemini_chat_screen.dart';
import 'admin_handover_screen.dart';
import 'admin_manual_control_screen.dart';
import 'admin_menu_manager_screen.dart';
import '../theme/app_theme.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late Future<List<AdminDraft>> _draftsFuture;
  late Future<bool> _apiKeyFuture;

  @override
  void initState() {
    super.initState();
    _refreshDashboard();
  }

  void _refreshDashboard() {
    _draftsFuture = AdminDraftStore.instance.load();
    _apiKeyFuture = GeminiApiService.instance.hasApiKey();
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
          tooltip: 'लॉक करें',
          onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
          icon: const Icon(Icons.lock_rounded),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Card(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SWAD KA JADU', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.forest)),
                SizedBox(height: 6),
                Text('Owner Control Center · प्रारंभिक संस्करण'),
                SizedBox(height: 10),
                Text('AI बदलाव केवल मालिक की मंजूरी के बाद लागू होंगे।', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 8, bottom: 8),
          child: Text('डैशबोर्ड सारांश', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        ),
        FutureBuilder<List<AdminDraft>>(
          future: _draftsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Card(child: Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())));
            }
            if (snapshot.hasError) {
              return const Card(child: ListTile(leading: Icon(Icons.warning_amber_rounded, color: Colors.orange), title: Text('Draft स्थिति उपलब्ध नहीं'), subtitle: Text('Draft Manager खोलकर दोबारा जाँचें।')));
            }
            final drafts = snapshot.data ?? [];
            final pending = drafts.where((draft) => draft.status == 'pending').length;
            final approved = drafts.where((draft) => draft.status == 'approved').length;
            final rejected = drafts.where((draft) => draft.status == 'rejected').length;
            return Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _summaryCount('कुल', drafts.length),
                    _summaryCount('लंबित', pending, color: Colors.orange),
                    _summaryCount('मंजूर', approved, color: AppTheme.emerald),
                    _summaryCount('अस्वीकृत', rejected, color: Colors.red),
                  ],
                ),
              ),
            );
          },
        ),
        FutureBuilder<bool>(
          future: _apiKeyFuture,
          builder: (context, snapshot) {
            final configured = snapshot.data == true;
            final label = snapshot.connectionState != ConnectionState.done
                ? 'Gemini API Key स्थिति जाँची जा रही है'
                : (configured ? 'Gemini API Key फोन में सेव है · कनेक्शन टेस्ट अलग से करें' : 'Gemini API Key अभी सेव नहीं है');
            return Card(
              child: ListTile(
                leading: Icon(configured ? Icons.key_rounded : Icons.key_off_rounded, color: configured ? AppTheme.emerald : Colors.orange),
                title: const Text('Gemini API'),
                subtitle: Text(snapshot.hasError ? 'Key स्थिति पढ़ने में समस्या हुई। Settings खोलकर जाँचें।' : label),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _open(const AdminGeminiSettingsScreen()),
              ),
            );
          },
        ),
        const Padding(
          padding: EdgeInsets.only(top: 12, bottom: 8),
          child: Text('त्वरित कार्य', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(onPressed: () => _open(const AdminDraftManagerScreen()), icon: const Icon(Icons.rate_review_outlined), label: const Text('Draft Review')),
            OutlinedButton.icon(onPressed: () => _open(const AdminGeminiChatScreen()), icon: const Icon(Icons.forum_outlined), label: const Text('AI Chat')),
            OutlinedButton.icon(onPressed: () => _open(const AdminManualControlScreen()), icon: const Icon(Icons.tune_rounded), label: const Text('Manual Control')),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(top: 18, bottom: 8),
          child: Text('सभी Admin Modules', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        ),
        _tile(Icons.key_rounded, 'Gemini API Settings', 'API Key डालें और कनेक्शन टेस्ट करें', onTap: () => _open(const AdminGeminiSettingsScreen())),
        _tile(Icons.forum_rounded, 'Gemini AI Chat', 'Gemini से बातचीत करें और जवाब Draft में सेव करें', onTap: () => _open(const AdminGeminiChatScreen())),
        _tile(Icons.chat_rounded, 'AI Chat Center', 'मालिक के निर्देश सुरक्षित करें और Draft में भेजें', onTap: () => _open(const AdminChatCenterScreen())),
        _tile(Icons.drafts_rounded, 'Draft Manager', 'प्रस्ताव सेव करें और मालिक का निर्णय दर्ज करें', onTap: () => _open(const AdminDraftManagerScreen())),
        _tile(Icons.tune_rounded, 'Manual Control Center', 'ग्राहक मेन्यू की कैटेगरी नियंत्रित करें', onTap: () => _open(const AdminManualControlScreen())),
        _tile(Icons.restaurant_menu_rounded, 'Menu Manager', 'खाने के नाम, कीमत और उपलब्धता नियंत्रित करें', onTap: () => _open(const AdminMenuManagerScreen())),
        _tile(Icons.smart_toy_rounded, 'AI Model Manager', 'केवल gemini-3.5-flash-lite डिफॉल्ट मॉडल', onTap: () => _open(const AdminModelManagerScreen())),
        _tile(Icons.swap_horiz_rounded, 'Handover & Activity', 'मॉडल बदलाव और कार्य हस्तांतरण का रिकॉर्ड', onTap: () => _open(const AdminHandoverScreen())),
        _tile(Icons.health_and_safety_rounded, 'App Health', 'ऐप के मॉड्यूल और कनेक्शन की स्थिति देखें', onTap: () => _open(const AdminAppHealthScreen())),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('मास्टर सुरक्षा', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('मास्टर कोड बदलने के लिए वर्तमान कोड दोबारा सत्यापित करना आवश्यक है।'),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _open(const ChangeOwnerPinScreen()),
                  icon: const Icon(Icons.password),
                  label: const Text('मास्टर कोड बदलें'),
                ),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('कोड रिकवरी'),
                      content: const Text('रिकवरी सुविधा सुरक्षित मालिक सत्यापन के साथ बाद में जोड़ी जाएगी। अभी कोड हटाने या बायपास करने का विकल्प उपलब्ध नहीं है।'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ठीक है')),
                      ],
                    ),
                  ),
                  child: const Text('Forgot Code / रिकवरी'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  static Widget _summaryCount(String label, int value, {Color color = AppTheme.forest}) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$value', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
    ],
  );

  static Widget _tile(IconData icon, String title, String subtitle, {VoidCallback? onTap}) => Card(
    child: ListTile(
      onTap: onTap,
      trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
      leading: Icon(icon, color: AppTheme.emerald),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
    ),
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
