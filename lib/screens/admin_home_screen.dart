import 'package:flutter/material.dart';
import '../services/owner_security_service.dart';
import '../services/admin_draft_store.dart';
import '../services/gemini_api_service.dart';
import 'admin_chat_center_screen.dart';
import 'admin_gemini_settings_screen.dart';
import 'admin_manual_control_screen.dart';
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
          tooltip: 'सेटिंग / मैन्युअल कंट्रोल',
          onPressed: () => _open(const AdminManualControlScreen()),
          icon: const Icon(Icons.settings_rounded),
        ),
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
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF211A2A), Color(0xFF563344), Color(0xFF9C493B)],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppTheme.gold.withOpacity(.8), width: 1.2),
            boxShadow: [
              BoxShadow(color: const Color(0xFF302431).withOpacity(.22), blurRadius: 22, offset: const Offset(0, 9)),
            ],
          ),
          child: Stack(
            children: [
              Positioned(right: -10, top: -18,
                child: Icon(Icons.temple_hindu_rounded, size: 124, color: Colors.white.withOpacity(.07))),
              Positioned(right: 18, bottom: -22,
                child: Icon(Icons.waves_rounded, size: 92, color: const Color(0xFF9AD9E5).withOpacity(.13))),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFFE9B8), AppTheme.gold]),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(.75)),
                        ),
                        child: const Icon(Icons.temple_hindu_rounded, color: Color(0xFF302431), size: 29),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('स्वाद का जादू', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white)),
                            SizedBox(height: 3),
                            Text('मालिक नियंत्रण कक्ष', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.gold, letterSpacing: .7)),
                          ],
                        ),
                      ),
                      const Icon(Icons.verified_user_rounded, color: AppTheme.gold, size: 25),
                    ],
                  ),
                  const SizedBox(height: 19),
                  const Text('आपका सुरक्षित एडमिन पैनल', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white)),
                  const SizedBox(height: 7),
                  Text(
                    'यहाँ से ऐप की निगरानी और जरूरी फैसलों पर आपका पूरा नियंत्रण रहेगा।',
                    style: TextStyle(fontSize: 12, height: 1.5, color: Colors.white.withOpacity(.86), fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withOpacity(.16),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: AppTheme.gold.withOpacity(.55)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_rounded, size: 13, color: AppTheme.gold),
                        SizedBox(width: 6),
                        Text('मालिक की अनुमति के बिना बदलाव लागू नहीं', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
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
        const SizedBox(height: 20),
        const Text('मुख्य कंट्रोल', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.forest)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _primaryControl(
            icon: Icons.chat_bubble_rounded,
            title: 'स्मार्ट चैट बॉक्स',
            subtitle: 'निर्देश और AI कार्य',
            onTap: () => _open(const AdminChatCenterScreen()),
          )),
          const SizedBox(width: 12),
          Expanded(child: _primaryControl(
            icon: Icons.settings_rounded,
            title: 'सेटिंग / मैन्युअल कंट्रोल',
            subtitle: 'सभी एडमिन टूल एक जगह',
            onTap: () => _open(const AdminManualControlScreen()),
          )),
        ]),
        const SizedBox(height: 16),
        Card(child: ListTile(
          leading: const Icon(Icons.smart_toy_rounded, color: AppTheme.emerald, size: 28),
          title: const Text('Gemini AI', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('Gemini चैट और API सेटिंग अब सेटिंग सेंटर में उपलब्ध हैं।'),
          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
          onTap: () => _open(const AdminManualControlScreen()),
        )),
        const SizedBox(height: 12),
        const Card(child: Padding(padding: EdgeInsets.all(14), child: Text(
          'स्मार्ट चैट बॉक्स और मैन्युअल कंट्रोल इस पैनल के दो मुख्य रास्ते हैं। Gemini AI प्रस्ताव तैयार कर सकता है; संवेदनशील बदलाव मालिक की मंजूरी के बाद ही होंगे।',
          style: TextStyle(fontSize: 12, height: 1.5, color: AppTheme.muted),
        ))),

      ],
    ),
  );

  static Widget _primaryControl({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: AppTheme.gold, size: 26),
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppTheme.forest)),
          const SizedBox(height: 5),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
        ]),
      ),
    ),
  );

  static Widget _summaryCount(String label, int value, {Color color = AppTheme.forest}) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$value', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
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
