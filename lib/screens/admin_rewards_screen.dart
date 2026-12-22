import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/reward_month_rules.dart';
import '../theme/app_theme.dart';
import 'admin_orders_screen.dart';

class AdminRewardsScreen extends StatefulWidget {
  const AdminRewardsScreen({super.key});
  @override
  State<AdminRewardsScreen> createState() => _AdminRewardsScreenState();
}

class _AdminRewardsScreenState extends State<AdminRewardsScreen> {
  final _brand = TextEditingController(text: 'SWAD KA JADU');
  final _title = TextEditingController(text: 'विशेष ग्राहक सम्मान');
  final _tagline = TextEditingController(text: 'स्वाद, विश्वास और सम्मान');
  final _seal = TextEditingController(text: 'सम्मानित ग्राहक');
  bool _showPhoto = true;
  bool _showCustomerId = true;
  bool _showGender = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadDesign();
  }

  @override
  void dispose() {
    _brand.dispose();
    _title.dispose();
    _tagline.dispose();
    _seal.dispose();
    super.dispose();
  }

  Future<void> _loadDesign() async {
    try {
      final snap = await FirebaseFirestore.instance.doc('rewardSettings/current').get();
      final d = snap.data() ?? {};
      _brand.text = (d['brandName'] ?? _brand.text).toString();
      _title.text = (d['cardTitle'] ?? _title.text).toString();
      _tagline.text = (d['tagline'] ?? _tagline.text).toString();
      _seal.text = (d['sealText'] ?? _seal.text).toString();
      _showPhoto = d['showPhoto'] != false;
      _showCustomerId = d['showCustomerId'] != false;
      _showGender = d['showGender'] == true;
    } catch (error) {
      debugPrint('Reward card design load failed: $error');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveDesign() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.doc('rewardSettings/current').set({
        'brandName': _brand.text.trim(),
        'cardTitle': _title.text.trim(),
        'tagline': _tagline.text.trim(),
        'sealText': _seal.text.trim(),
        'showPhoto': _showPhoto,
        'showCustomerId': _showCustomerId,
        'showGender': _showGender,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('सम्मान कार्ड का डिज़ाइन सेव हो गया।')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('डिज़ाइन सेव नहीं हुआ। Firestore नियम जाँचें।')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _review(DocumentSnapshot<Map<String, dynamic>> doc, String status) async {
    final data = doc.data() ?? {};
    final customerNumber = data['customerNumber'];
    if (status == 'approved' && customerNumber is! int) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ग्राहक आईडी सत्यापित नहीं हुई; कार्ड जारी नहीं किया।')));
      return;
    }
    try {
      await doc.reference.update({
        'status': status,
        if (status == 'approved') 'cardNumber': 'SKJ-HON-${customerNumber.toString().padLeft(6, '0')}-${(data['month'] ?? '').toString().replaceAll('-', '')}',
        if (status == 'approved') 'approvedAt': FieldValue.serverTimestamp(),
        'reviewedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(status == 'approved' ? 'सम्मान कार्ड मंज़ूर और जारी हुआ।' : 'आवेदन अस्वीकार किया गया।')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('आवेदन की स्थिति अपडेट नहीं हुई।')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ग्राहक लाभ एवं सम्मान')),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : ListView(padding: const EdgeInsets.all(16), children: [
        const Card(child: Padding(padding: EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('मासिक पात्रता', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('गिनती हर महीने की पहली तारीख को भारतीय समय के अनुसार नए सिरे से शुरू होती है। केवल सत्यापित भुगतान वाले पूर्ण ऑर्डर गिने जाते हैं।'),
          ],
        ))),
        ListTile(title: const Text('विशेष ऑफर'), subtitle: Text('${RewardMonthRules.specialOfferOrders} सफल मासिक ऑर्डर')),
        ListTile(title: const Text('विशेष सम्मान पत्र'), subtitle: Text('${RewardMonthRules.honorPassOrders} सफल मासिक ऑर्डर')),
        ListTile(title: const Text('कैशबैक देय समय'), subtitle: Text('${RewardMonthRules.cashbackDelay.inHours} घंटे बाद; भुगतान अभी मैन्युअल सत्यापन पर निर्भर है')),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('सम्मान कार्ड डिज़ाइन', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.forest)),
            TextField(controller: _brand, decoration: const InputDecoration(labelText: 'ब्रांड नाम')),
            TextField(controller: _title, decoration: const InputDecoration(labelText: 'कार्ड शीर्षक')),
            TextField(controller: _tagline, decoration: const InputDecoration(labelText: 'टैगलाइन')),
            TextField(controller: _seal, decoration: const InputDecoration(labelText: 'वर्चुअल सील पर टेक्स्ट')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: _showPhoto, onChanged: (v) => setState(() => _showPhoto = v), title: const Text('ग्राहक फोटो दिखाएँ')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: _showCustomerId, onChanged: (v) => setState(() => _showCustomerId = v), title: const Text('ग्राहक आईडी दिखाएँ')),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: _showGender, onChanged: (v) => setState(() => _showGender = v), title: const Text('जेंडर दिखाएँ')),
            ElevatedButton.icon(onPressed: _saving ? null : _saveDesign, icon: const Icon(Icons.save_rounded), label: Text(_saving ? 'सेव हो रहा है…' : 'डिज़ाइन सेव करें')),
          ]),
        )),
        const SizedBox(height: 12),
        const Text('ग्राहक आवेदन', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.forest)),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('honorApplications').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Text('आवेदन सूची नहीं खुली। Firestore नियम जाँचें।');
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            if (snapshot.data!.docs.isEmpty) return const Text('अभी कोई आवेदन नहीं आया।');
            return Column(children: snapshot.data!.docs.map((doc) {
              final d = doc.data();
              final photo = d['photoBase64'];
              return Card(child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (photo is String)
                    Center(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(base64Decode(photo), height: 150, fit: BoxFit.cover))),
                  Text((d['name'] ?? 'ग्राहक').toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                  Text('ग्राहक आईडी: ${d['customerId'] ?? '—'}'),
                  Text('मोबाइल: ${d['phone'] ?? '—'} · ${d['gender'] ?? ''}'),
                  Text('माह: ${d['month'] ?? '—'} · स्थिति: ${d['status'] ?? 'pending'}'),
                  if (d['status'] == 'pending') Wrap(spacing: 8, children: [
                    ElevatedButton(onPressed: () => _review(doc, 'approved'), child: const Text('मंज़ूर करें')),
                    OutlinedButton(onPressed: () => _review(doc, 'rejected'), child: const Text('अस्वीकार करें')),
                  ]),
                  if (d['status'] == 'approved') Text('कार्ड क्रमांक: ${d['cardNumber'] ?? '—'}'),
                ]),
              ));
            }).toList());
          },
        ),
        const SizedBox(height: 12),
        Card(child: ListTile(
          leading: const Icon(Icons.receipt_long),
          title: const Text('ऑर्डर नियंत्रण'),
          subtitle: const Text('भुगतान सत्यापन और ऑर्डर पूर्ण होने की स्थिति'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminOrdersScreen())),
        )),
        const Text('कैशबैक का वास्तविक भुगतान अभी इस ऐप से अपने-आप नहीं होता। ग्राहक इतिहास में केवल एडमिन द्वारा दर्ज रिकॉर्ड दिखेंगे।'),
      ]),
  );
}
