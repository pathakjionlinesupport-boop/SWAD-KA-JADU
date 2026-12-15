import 'package:flutter/material.dart';
import '../services/owner_security_service.dart';
import 'admin_draft_manager_screen.dart';
import 'admin_chat_center_screen.dart';
import 'admin_model_manager_screen.dart';
import 'admin_handover_screen.dart';
import '../theme/app_theme.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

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
        _tile(Icons.chat_rounded, 'AI Chat Center', 'मालिक के निर्देश सुरक्षित करें और Draft में भेजें', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminChatCenterScreen()))),
        _tile(Icons.drafts_rounded, 'Draft Manager', 'प्रस्ताव सेव करें और मालिक का निर्णय दर्ज करें', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminDraftManagerScreen()))),
        _tile(Icons.tune_rounded, 'Manual Control Center', 'ऐप नियंत्रण — अगला चरण'),
        _tile(Icons.smart_toy_rounded, 'AI Model Manager', 'मॉडल और भूमिकाएँ प्रबंधित करें', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminModelManagerScreen()))),
        _tile(Icons.swap_horiz_rounded, 'Handover & Activity', 'मॉडल बदलाव और कार्य हस्तांतरण का रिकॉर्ड', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminHandoverScreen()))),
        _tile(Icons.health_and_safety_rounded, 'App Health', 'टेस्ट और बिल्ड स्थिति — अगला चरण'),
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
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangeOwnerPinScreen())),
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
