import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/intelligent_diary_service.dart';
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
      await IntelligentDiaryService.instance.record(
        action: 'Membership card designs updated', how: 'Manual Setting → membershipCardSettings/current',
        why: 'तीनों membership tiers के नाम, टैगलाइन और लाभ अपडेट', result: 'कार्ड डिज़ाइन सेव हुआ।',
        status: 'success', workDone: 1, workRemaining: 0);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('तीनों कार्ड का डिज़ाइन और लाभ सेव हो गए।')));
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Membership card design save failed', how: 'Manual Setting → membershipCardSettings/current',
        why: 'Membership card design update', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1); } catch (_) {}
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('सेव नहीं हुआ। एडमिन अनुमति और इंटरनेट जाँचें।')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _issueClassicCard(String uid, Map<String, dynamic> profile) async {
    final number = profile['customerNumber'];
    if (number is! int || number < 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('इस ग्राहक की स्थायी ग्राहक आईडी उपलब्ध नहीं है।')));
      return;
    }
    final cardRef = FirebaseFirestore.instance.collection('membershipCards').doc(uid);
    try {
      final created = await FirebaseFirestore.instance.runTransaction<bool>((transaction) async {
        final existing = await transaction.get(cardRef);
        if (existing.exists) return false;
        final cardId = 'SKJ-CL-${number.toString().padLeft(6, '0')}';
        transaction.set(cardRef, {
          'uid': uid, 'customerNumber': number, 'cardId': cardId,
          'tier': 'classic', 'status': 'active',
          'issuedBy': FirebaseAuth.instance.currentUser?.uid ?? '',
          'issuedAt': FieldValue.serverTimestamp(), 'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return true;
      });
      await IntelligentDiaryService.instance.record(
        action: 'Classic membership card issue attempted', how: 'Manual Setting → customer membership action',
        why: 'पात्र ग्राहक को Classic membership card जारी करना',
        result: created ? 'Classic कार्ड जारी हुआ।' : 'कार्ड पहले से मौजूद था; नया कार्ड नहीं बना।',
        status: 'success', safeDetails: {'customerUid': uid});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(created ? 'Classic कार्ड जारी हो गया।' : 'इस सदस्य का कार्ड पहले से मौजूद है।')));
        setState(() {});
      }
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Classic membership card issue failed', how: 'Manual Setting → membership card issue',
        why: 'पात्र ग्राहक को Classic card जारी करना', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1); } catch (_) {}
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कार्ड जारी नहीं हुआ। एडमिन अनुमति और इंटरनेट जाँचें।')));
    }
  }

  @override
  void dispose() {
    for (final c in [..._names, ..._taglines, ..._benefits]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('सदस्यता कार्ड स्टूडियो', maxLines: 1, overflow: TextOverflow.ellipsis))])),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(
          color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.gold)),
          child: const Text('नियम: हर नए सदस्य का शुरुआती स्तर Classic रहेगा। Gold और Premium केवल एडमिन द्वारा सेवा और पात्रता देखकर दिए जाएँगे। कार्ड का डिज़ाइन यहाँ संपादित होता है और नीचे ग्राहक सूची से Classic कार्ड जारी किया जाता है। Gold और Premium अभी जारी नहीं किए जाते।',
            style: TextStyle(height: 1.5, fontWeight: FontWeight.w600))),
        const SizedBox(height: 12),
        for (var i = 0; i < 3; i++) _editor(i),
        const SizedBox(height: 12),
        SizedBox(height: 50, child: ElevatedButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
          label: Text(_saving ? 'सेव हो रहा है…' : 'तीनों कार्ड सेव करें'),
        )),
        const SizedBox(height: 22),
        _cardIssuancePanel(),
      ],
    ),
  );

  Widget _cardIssuancePanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Classic कार्ड जारी करें', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
    const SizedBox(height: 6),
    const Text('ग्राहक की स्थायी आईडी के आधार पर एक व्यक्ति को एक ही Classic कार्ड जारी होगा। कार्ड जारी करने का अधिकार केवल एडमिन के पास है।', style: TextStyle(fontSize: 12, height: 1.45)),
    const SizedBox(height: 10),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('customers').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('ग्राहक सूची लोड नहीं हुई।');
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty) return const Text('अभी कोई ग्राहक पंजीकृत नहीं है।');
        return Column(children: snapshot.data!.docs.map((customer) {
          final profile = customer.data();
          return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance.collection('membershipCards').doc(customer.id).get(),
            builder: (context, cardSnapshot) {
              final card = cardSnapshot.data?.data();
              final issued = cardSnapshot.data?.exists == true;
              return Card(margin: const EdgeInsets.only(bottom: 9), child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  const Icon(Icons.person_outline_rounded, color: AppTheme.emerald, size: 27),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text((profile['name'] ?? 'नाम उपलब्ध नहीं').toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
                    Text('ग्राहक आईडी: ${profile['customerNumber'] ?? '—'}', style: const TextStyle(fontSize: 11)),
                    if (issued) Text('${card?['cardId'] ?? ''} • ${card?['status'] ?? ''}', style: const TextStyle(fontSize: 11, color: AppTheme.emerald, fontWeight: FontWeight.w800)),
                  ])),
                  if (cardSnapshot.connectionState == ConnectionState.waiting)
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  else if (issued)
                    const Icon(Icons.verified_rounded, color: AppTheme.emerald)
                  else
                    TextButton(onPressed: () => _issueClassicCard(customer.id, profile), child: const Text('Classic जारी करें')),
                ]),
              ));
            },
          );
        }).toList());
      },
    ),
  ]);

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
