import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/intelligent_diary_service.dart';
import '../theme/app_theme.dart';

class AdminPlatformSettingsScreen extends StatefulWidget {
  const AdminPlatformSettingsScreen({super.key});

  @override
  State<AdminPlatformSettingsScreen> createState() => _AdminPlatformSettingsScreenState();
}

class _AdminPlatformSettingsScreenState extends State<AdminPlatformSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  final _facebook = TextEditingController();
  final _instagram = TextEditingController();
  final _youtube = TextEditingController();
  final _telegram = TextEditingController();
  final _other = TextEditingController();
  final _contactTitle = TextEditingController();
  final _contactMessage = TextEditingController();
  bool _showPhone = true, _showWhatsapp = true, _showEmail = true;
  bool _showWebsite = false, _showFacebook = false, _showInstagram = false;
  bool _showYoutube = false, _showTelegram = false, _showOther = false;
  bool _loading = true, _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final doc = await FirebaseFirestore.instance.doc('contactSettings/current').get();
      final data = doc.data() ?? <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _phone.text = (data['phone'] ?? '').toString();
        _whatsapp.text = (data['whatsapp'] ?? '').toString();
        _email.text = (data['email'] ?? '').toString();
        _website.text = (data['website'] ?? '').toString();
        _facebook.text = (data['facebook'] ?? '').toString();
        _instagram.text = (data['instagram'] ?? '').toString();
        _youtube.text = (data['youtube'] ?? '').toString();
        _telegram.text = (data['telegram'] ?? '').toString();
        _other.text = (data['other'] ?? '').toString();
        _contactTitle.text = (data['title'] ?? 'हमसे संपर्क करें').toString();
        _contactMessage.text = (data['message'] ?? 'हम आपकी सहायता के लिए उपलब्ध हैं।').toString();
        _showPhone = data['showPhone'] != false;
        _showWhatsapp = data['showWhatsapp'] != false;
        _showEmail = data['showEmail'] != false;
        _showWebsite = data['showWebsite'] == true;
        _showFacebook = data['showFacebook'] == true;
        _showInstagram = data['showInstagram'] == true;
        _showYoutube = data['showYoutube'] == true;
        _showTelegram = data['showTelegram'] == true;
        _showOther = data['showOther'] == true;
      });
    } catch (_) {
      if (mounted) _message('सेटिंग लोड नहीं हो सकी। इंटरनेट और Admin access जाँचें।');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));

  String? _validateUrl(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || !['https', 'http'].contains(uri.scheme) || uri.host.isEmpty) {
      return 'पूरा लिंक https:// के साथ डालें';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.doc('contactSettings/current').set({
        'title': _contactTitle.text.trim(),
        'message': _contactMessage.text.trim(),
        'phone': _phone.text.trim(),
        'whatsapp': _whatsapp.text.trim(),
        'email': _email.text.trim(),
        'website': _website.text.trim(),
        'facebook': _facebook.text.trim(),
        'instagram': _instagram.text.trim(),
        'youtube': _youtube.text.trim(),
        'telegram': _telegram.text.trim(),
        'other': _other.text.trim(),
        'showPhone': _showPhone, 'showWhatsapp': _showWhatsapp, 'showEmail': _showEmail,
        'showWebsite': _showWebsite, 'showFacebook': _showFacebook, 'showInstagram': _showInstagram,
        'showYoutube': _showYoutube, 'showTelegram': _showTelegram, 'showOther': _showOther,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await IntelligentDiaryService.instance.record(
        action: 'Customer contact settings updated', how: 'Manual Setting → contactSettings/current',
        why: 'ग्राहक के लिए संपर्क और सोशल लिंक अपडेट', result: 'संपर्क सेटिंग सेव हुई।',
        status: 'success', workDone: 1, workRemaining: 0);
      if (mounted) _message('संपर्क और सोशल मीडिया सेटिंग सेव हो गई।');
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Customer contact settings update failed', how: 'Manual Setting → contactSettings/current',
        why: 'ग्राहक संपर्क सेटिंग बदलना', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1); } catch (_) {}
      if (mounted) _message('सेटिंग सेव नहीं हुई। Admin अनुमति और इंटरनेट जाँचें।');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(String label, TextEditingController controller, {bool url = false, TextInputType? keyboard}) =>
    Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
      controller: controller, keyboardType: keyboard ?? (url ? TextInputType.url : TextInputType.text),
      validator: url ? _validateUrl : null,
      decoration: InputDecoration(labelText: label, hintText: url ? 'https://' : null, border: OutlineInputBorder(borderRadius: BorderRadius.circular(13))),
    ));

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
    contentPadding: EdgeInsets.zero, title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    value: value, activeColor: AppTheme.emerald, onChanged: onChanged);

  Widget _section(String title, IconData icon, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, color: AppTheme.emerald), const SizedBox(width: 9), Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900))]),
      const SizedBox(height: 12), ...children,
    ])));

  @override
  void dispose() {
    for (final c in [_phone,_whatsapp,_email,_website,_facebook,_instagram,_youtube,_telegram,_other,_contactTitle,_contactMessage]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('केंद्रीय ऐप सेटिंग', maxLines: 1, overflow: TextOverflow.ellipsis))])),
    body: _loading ? const Center(child: CircularProgressIndicator()) : Form(
      key: _formKey,
      child: ListView(padding: const EdgeInsets.all(14), children: [
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
          borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.gold)),
          child: const Text('यहाँ से ग्राहक को दिखने वाली संपर्क जानकारी और सोशल मीडिया लिंक नियंत्रित करें। बदलाव सेव करने के बाद सभी ग्राहकों को दिखेंगे।',
            style: TextStyle(color: Colors.white, height: 1.45))),
        const SizedBox(height: 12),
        _section('संपर्क पेज का परिचय', Icons.contact_support_rounded, [
          _field('शीर्षक', _contactTitle), _field('छोटा संदेश', _contactMessage),
        ]),
        _section('फोन और सहायता', Icons.support_agent_rounded, [
          _toggle('फोन नंबर दिखाएँ', _showPhone, (v) => setState(() => _showPhone = v)), _field('फोन नंबर', _phone, keyboard: TextInputType.phone),
          _toggle('WhatsApp दिखाएँ', _showWhatsapp, (v) => setState(() => _showWhatsapp = v)), _field('WhatsApp नंबर (देश कोड सहित, जैसे 91...)', _whatsapp, keyboard: TextInputType.phone),
          _toggle('ईमेल दिखाएँ', _showEmail, (v) => setState(() => _showEmail = v)), _field('संपर्क ईमेल', _email, keyboard: TextInputType.emailAddress),
        ]),
        _section('सोशल मीडिया और वेबसाइट', Icons.public_rounded, [
          _toggle('वेबसाइट दिखाएँ', _showWebsite, (v) => setState(() => _showWebsite = v)), _field('वेबसाइट लिंक', _website, url: true),
          _toggle('Facebook दिखाएँ', _showFacebook, (v) => setState(() => _showFacebook = v)), _field('Facebook लिंक', _facebook, url: true),
          _toggle('Instagram दिखाएँ', _showInstagram, (v) => setState(() => _showInstagram = v)), _field('Instagram लिंक', _instagram, url: true),
          _toggle('YouTube दिखाएँ', _showYoutube, (v) => setState(() => _showYoutube = v)), _field('YouTube लिंक', _youtube, url: true),
          _toggle('Telegram दिखाएँ', _showTelegram, (v) => setState(() => _showTelegram = v)), _field('Telegram लिंक', _telegram, url: true),
          _toggle('अन्य लिंक दिखाएँ', _showOther, (v) => setState(() => _showOther = v)), _field('अन्य सोशल / लिंक', _other, url: true),
        ]),
        const SizedBox(height: 4),
        SizedBox(height: 52, child: ElevatedButton.icon(
          onPressed: _saving ? null : _save, icon: _saving ? const SizedBox(width: 18,height: 18,child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
          label: Text(_saving ? 'सेव हो रहा है…' : 'सभी सेटिंग सेव करें'))),
        const SizedBox(height: 20),
      ]),
    ),
  );
}
