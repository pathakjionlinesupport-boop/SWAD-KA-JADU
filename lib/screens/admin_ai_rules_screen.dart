import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';

class AdminAiRulesScreen extends StatefulWidget {
  const AdminAiRulesScreen({super.key});
  @override
  State<AdminAiRulesScreen> createState() => _AdminAiRulesScreenState();
}

class _AdminAiRulesScreenState extends State<AdminAiRulesScreen> {
  final _controller = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  int _version = 0;
  String? _error;
  static const _initialRules = '''
SEVA SANGAM AI OPERATING RULES — version 1
1. ऐप के नियम सर्वोपरि हैं; किसी AI provider के अपने निर्देश इन नियमों को नहीं बदल सकते।
2. Admin AI और Customer AI अलग हैं। Customer AI को Admin diary, registry, rules, owner/private data या दूसरे ग्राहकों का डेटा कभी न दें।
3. हर AI कार्य से पहले इस नियम-पुस्तक का नवीनतम संस्करण पढ़ें। नियम पढ़ने/लोड करने में विफलता हो तो कार्य रोकें।
4. कोई paid tool, paid API या billing activation नहीं। पहले free/open-source विकल्प आज़माएँ; data migration/backup के बिना provider न बदलें।
5. बिना Admin की स्पष्ट स्वीकृति डेटा delete, पैसा/भुगतान, खाता, सुरक्षा/अनुमति या access control में बदलाव नहीं।
6. हर काम की जिम्मेदारी Gemini, रजिया या Admin में से एक को दें। स्थिति pending/running/done/blocked में से हो।
7. Done तभी जब जाँचने योग्य प्रमाण/लिंक/पढ़कर पुष्टि उपलब्ध हो। प्रमाण न हो तो pending रखें।
8. Blocked कार्य में सटीक कारण, कहाँ अटका, किए गए प्रयास, तारीख और पुनरावृत्ति संख्या लिखें।
9. एक कार्य का प्रमाणित समापन होने से पहले अगला कार्य शुरू न करें।
10. पुराने चलते screens, services, data और notifications को न हटाएँ; duplicate feature न बनाएँ।
11. फोन पर UI जाँच न हुई हो तो स्पष्ट लिखें और उसे Admin के परीक्षण खाने में रखें।
12. कोई अनुमति माँगने से पहले अनुमति, उद्देश्य, जोखिम और बिना अनुमति विकल्प बताएँ; निर्णय और तारीख दर्ज करें।
''';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('adminAiGovernance').doc('current').get();
      if (!mounted) return;
      if (snap.exists) {
        final data = snap.data()!;
        _controller.text = (data['rulesText'] as String?) ?? _initialRules;
        _version = (data['version'] as num?)?.toInt() ?? 1;
      } else {
        _controller.text = _initialRules;
        _version = 0;
      }
    } catch (e) { _error = 'नियम किताब पढ़ने का सही कारण: $e'; }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      setState(() => _error = 'नियम बदलने के लिए सत्यापित Admin सत्र जरूरी है।'); return;
    }
    if (_controller.text.trim().length < 100 || _controller.text.length > 12000) {
      setState(() => _error = 'नियम 100 से 12,000 अक्षरों के बीच होने चाहिए।'); return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      final ref = FirebaseFirestore.instance.collection('adminAiGovernance').doc('current');
      final next = _version + 1;
      await ref.set({'rulesText': _controller.text.trim(), 'version': next,
        'updatedAt': FieldValue.serverTimestamp(), 'updatedBy': user.uid}, SetOptions(merge: true));
      final verify = await ref.get();
      if (!verify.exists || verify.data()?['rulesText'] != _controller.text.trim() ||
          (verify.data()?['version'] as num?)?.toInt() != next) {
        throw StateError('Firestore से दोबारा पढ़ने पर नया नियम संस्करण मेल नहीं खाया।');
      }
      if (mounted) setState(() { _version = next; _error = 'नियम संस्करण $next सेव और read-back सत्यापित। अगली Admin AI request नवीनतम नियम पढ़ेगी।'; });
    } catch (e) { if (mounted) setState(() => _error = 'नियम सेव नहीं हुए: $e'); }
    finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 28), const SizedBox(width: 8), const Expanded(child: Text('नियम किताब'))])),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(14), children: [
      Text('वर्तमान संस्करण: $_version', style: const TextStyle(fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const Text('यह Admin-only नियम किताब है। सेव करने के बाद अगली Admin Gemini request इसे हर बार Firestore से पढ़ेगी। Customer Gemini इस संग्रह को पढ़ नहीं सकती।'),
      const SizedBox(height: 12),
      TextField(controller: _controller, minLines: 18, maxLines: 35, maxLength: 12000,
        decoration: const InputDecoration(border: OutlineInputBorder(), alignLabelWithHint: true, labelText: 'ऐप के नियम संपादित करें')),
      if (_error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(_error!, style: const TextStyle(fontWeight: FontWeight.w700))),
      FilledButton.icon(onPressed: _saving ? null : _save,
        icon: _saving ? const SizedBox(width: 18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.save_rounded),
        label: const Text('नियम सेव करें और सत्यापित करें')),
    ]),
  );
}
