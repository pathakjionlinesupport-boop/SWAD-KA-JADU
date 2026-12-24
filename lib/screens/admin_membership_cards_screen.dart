import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AdminMembershipCardsScreen extends StatefulWidget {
  const AdminMembershipCardsScreen({super.key});
  @override
  State<AdminMembershipCardsScreen> createState() => _AdminMembershipCardsScreenState();
}

class _AdminMembershipCardsScreenState extends State<AdminMembershipCardsScreen> {
  final _names = [TextEditingController(text: 'CLASSIC'), TextEditingController(text: 'GOLD'), TextEditingController(text: 'PREMIUM')];
  final _taglines = [TextEditingController(text: 'स्वाद • सेवा • विश्वास'), TextEditingController(text: 'विशेष पहचान • बेहतर प्रस्तुति'), TextEditingController(text: 'विशिष्ट पहचान • उत्कृष्ट प्रस्तुति')];
  final _benefits = [
    TextEditingController(text: 'यूनिक सदस्य आईडी के साथ डिजिटल पहचान\nकाम देने या काम पाने के लिए सदस्य प्रोफ़ाइल\nअपनी सदस्यता से जुड़े अनुरोधों का रिकॉर्ड\nमोबाइल में डिजिटल कार्ड रखने की सुविधा\nसामान्य सदस्य सहायता में अनुरोध दर्ज करें'),
    TextEditingController(text: 'Gold स्तर की अलग सदस्य पहचान\nप्रोफ़ाइल में कौशल और सेवा विवरण को बेहतर ढंग से दिखाएँ\nअनुभव और काम के नमूने साझा करने की सुविधा\nसदस्यता स्तर का स्पष्ट डिजिटल रिकॉर्ड\nएडमिन द्वारा पात्रता की समीक्षा और अपग्रेड'),
    TextEditingController(text: 'Premium स्तर की विशिष्ट सदस्य पहचान\nविस्तृत कौशल और सेवा पोर्टफोलियो\nअनुभव और काम के नमूनों की समृद्ध प्रस्तुति\nसदस्यता स्तर और अपग्रेड का स्पष्ट रिकॉर्ड\nएडमिन द्वारा विशेष पात्रता समीक्षा'),
  ];
  final _colors = [0xFF167454, 0xFFB68A35, 0xFF142B50];
  bool _saving = false;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final doc = await FirebaseFirestore.instance.doc('membershipCardSettings/current').get();
      final d = doc.data() ?? {};
      for (var i = 0; i < 3; i++) {
        final key = ['classic', 'gold', 'premium'][i];
        final card = d[key];
        if (card is Map) {
          _names[i].text = (card['name'] ?? _names[i].text).toString();
          _taglines[i].text = (card['tagline'] ?? _taglines[i].text).toString();
          _benefits[i].text = (card['benefits'] is List ? (card['benefits'] as List).join('\n') : _benefits[i].text);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_saving) return;
    final cards = <String, dynamic>{};
    for (var i = 0; i < 3; i++) {
      final lines = _benefits[i].text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      if (_names[i].text.trim().isEmpty || _taglines[i].text.trim().isEmpty || lines.length < 5 || lines.length > 8 || lines.any((e) => e.length > 180)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('हर कार्ड में नाम, टैगलाइन और 5 से 8 पूरे लाभ लिखें।')));
        return;
      }
      cards[['classic', 'gold', 'premium'][i]] = {'name': _names[i].text.trim(), 'tagline': _taglines[i].text.trim(), 'benefits': lines, 'color': _colors[i]};
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.doc('membershipCardSettings/current').set({
        ...cards, 'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('तीनों कार्ड का डिज़ाइन और लाभ सेव हो गए।')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('सेव नहीं हुआ। एडमिन अनुमति और इंटरनेट जाँचें।')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  void dispose() {
    for (final c in [..._names, ..._taglines, ..._benefits]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('सदस्यता कार्ड स्टूडियो')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(
          color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.gold)),
          child: const Text('नियम: हर नए सदस्य का शुरुआती स्तर Classic रहेगा। Gold और Premium केवल एडमिन द्वारा सेवा और पात्रता देखकर दिए जाएँगे। यह स्टूडियो कार्ड का डिज़ाइन और लाभ संपादित करता है; सदस्य को कार्ड जारी करने/अपग्रेड करने का रिकॉर्ड अलग से सक्रिय किया जाएगा।',
            style: TextStyle(height: 1.5, fontWeight: FontWeight.w600))),
        const SizedBox(height: 12),
        for (var i = 0; i < 3; i++) _editor(i),
        const SizedBox(height: 12),
        SizedBox(height: 50, child: ElevatedButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
          label: Text(_saving ? 'सेव हो रहा है…' : 'तीनों कार्ड सेव करें'),
        )),
      ],
    ),
  );

  Widget _editor(int i) {
    final titles = ['CLASSIC — पहला कार्ड', 'GOLD — एडमिन अपग्रेड', 'PREMIUM — एडमिन अपग्रेड'];
    final fg = [const Color(0xFF167454), const Color(0xFF8A641F), const Color(0xFF142B50)][i];
    return Card(margin: const EdgeInsets.only(bottom: 14), child: Padding(
      padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: double.infinity, padding: const EdgeInsets.all(13), decoration: BoxDecoration(
          gradient: LinearGradient(colors: [fg, fg.withOpacity(.78)]), borderRadius: BorderRadius.circular(13)),
          child: Text(titles[i], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16))),
        const SizedBox(height: 10),
        TextField(controller: _names[i], decoration: const InputDecoration(labelText: 'कार्ड का नाम')),
        TextField(controller: _taglines[i], decoration: const InputDecoration(labelText: 'टैगलाइन')),
        const SizedBox(height: 8),
        Text('लाभ — हर लाभ अलग पंक्ति में (कम-से-कम 5)', style: TextStyle(color: fg, fontWeight: FontWeight.w800)),
        TextField(controller: _benefits[i], minLines: 5, maxLines: 8,
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'हर पंक्ति में एक पूरा लाभ लिखें')),
      ]),
    ));
  }
}
