import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/intelligent_diary_service.dart';

class AdminFoodCityControlsScreen extends StatefulWidget {
  const AdminFoodCityControlsScreen({super.key});
  @override
  State<AdminFoodCityControlsScreen> createState() => _AdminFoodCityControlsScreenState();
}

class _AdminFoodCityControlsScreenState extends State<AdminFoodCityControlsScreen> {
  final _city = TextEditingController();
  bool _saving = false;
  String _id(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'haridwar' || normalized == 'हरिद्वार') return 'haridwar';
    return base64Url.encode(utf8.encode(normalized)).replaceAll('=', '');
  }

  Future<void> _setCity(String name, bool enabled) async {
    final city = name.trim();
    if (city.isEmpty) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('foodCityControls').doc(_id(city)).set({
        'city': city, 'enabled': enabled, 'updatedAt': FieldValue.serverTimestamp(),
      });
      await IntelligentDiaryService.instance.record(
        action: 'Food city availability changed', how: 'Manual Setting → foodCityControls',
        why: 'खाद्य सेवा की शहर-वार उपलब्धता नियंत्रित करना',
        result: '${city}: ${enabled ? 'चालू' : 'बंद'}', status: 'success',
        safeDetails: {'city': city, 'enabled': enabled});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(city + ': ' + (enabled ? 'चालू' : 'बंद'))));
    } catch (e) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Food city availability change failed', how: 'Manual Setting → foodCityControls',
        why: 'खाद्य सेवा शहर की उपलब्धता बदलना', result: e.toString(), status: 'failed',
        workDone: 0, workRemaining: 1, safeDetails: {'city': city}); } catch (_) {}
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('सेटिंग सेव नहीं हुई: ' + e.toString())));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  void dispose() { _city.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('खाना: शहर चालू / बंद', maxLines: 1, overflow: TextOverflow.ellipsis))])),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('हरिद्वार डिफॉल्ट रूप से चालू है। अन्य शहर तब तक बंद रहेंगे जब तक Admin उन्हें चालू न करे। यह नियंत्रण Intelligent सेवा से स्वतंत्र है।'),
      const SizedBox(height: 16),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('foodCityControls').snapshots(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];
          final haridwar = docs.where((d) => d.id == 'haridwar').toList();
          return Column(children: [
            Card(child: SwitchListTile(
              title: const Text('हरिद्वार'),
              subtitle: const Text('मुख्य फूड डिलीवरी शहर'),
              value: haridwar.isEmpty || haridwar.first.data()['enabled'] == true,
              onChanged: _saving ? null : (v) => _setCity('Haridwar', v),
            )),
            ...docs.where((d) => d.id != 'haridwar').map((d) => Card(child: SwitchListTile(
              title: Text((d.data()['city'] ?? d.id).toString()),
              value: d.data()['enabled'] == true,
              onChanged: _saving ? null : (v) => _setCity((d.data()['city'] ?? d.id).toString(), v),
            ))),
          ]);
        },
      ),
      const SizedBox(height: 18),
      const Text('नया शहर जोड़ें', style: TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      TextField(controller: _city, decoration: const InputDecoration(labelText: 'शहर का नाम', border: OutlineInputBorder())),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: _saving ? null : () async { final v = _city.text.trim(); if (v.isNotEmpty) { await _setCity(v, true); _city.clear(); } },
        icon: const Icon(Icons.add_location_alt_rounded), label: const Text('शहर चालू करें'),
      ),
    ]),
  );
}
