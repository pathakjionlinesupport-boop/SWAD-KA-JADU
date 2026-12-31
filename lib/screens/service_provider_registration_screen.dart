import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/service_brand_poster.dart';
import '../utils/service_localization.dart';

class ServiceProviderRegistrationScreen extends StatefulWidget {
  const ServiceProviderRegistrationScreen({super.key, this.initialType = 'vehicle'});
  final String initialType;
  @override
  State<ServiceProviderRegistrationScreen> createState() => _ServiceProviderRegistrationScreenState();
}

class _ServiceProviderRegistrationScreenState extends State<ServiceProviderRegistrationScreen> {
  final _name = TextEditingController(), _phone = TextEditingController(), _city = TextEditingController(text: 'Haridwar');
  final _area = TextEditingController(), _details = TextEditingController(), _rate = TextEditingController();
  late String _type;
  bool _saving = false;
  @override
  void initState() { super.initState(); _type = widget.initialType; }
  @override
  void dispose() { for (final c in [_name,_phone,_city,_area,_details,_rate]) { c.dispose(); } super.dispose(); }

  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'पहले सत्यापित ग्राहक खाते से लॉगिन करें।')))); return;
    }
    if (_name.text.trim().length < 2 || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_phone.text.trim()) ||
        _city.text.trim().isEmpty || _area.text.trim().length < 2 || _details.text.trim().length < 5 || _rate.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'सभी जानकारी सही भरें।')))); return;
    }
    setState(() => _saving = true);
    try {
      final ref = FirebaseFirestore.instance.collection('serviceProviders').doc();
      await ref.set({
        'uid': user.uid, 'providerType': _type, 'name': _name.text.trim(),
        'phone': _phone.text.trim(), 'city': _city.text.trim(), 'serviceArea': _area.text.trim(),
        'serviceDetails': _details.text.trim(), 'expectedRate': _rate.text.trim(),
        'status': 'pending', 'adminNotes': '', 'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'पंजीकरण जमा हुआ। Admin मंजूरी के बाद ID: ') + ref.id)));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'पंजीकरण जमा नहीं हुआ: ') + e.toString())));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Widget _field(String label, TextEditingController controller, {TextInputType? keyboard, int lines = 1}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: controller, keyboardType: keyboard, maxLines: lines,
      decoration: InputDecoration(labelText: serviceText(context, label), border: const OutlineInputBorder())));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'सेवा प्रदाता पंजीकरण'))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      ServiceBrandPoster(brand: _type == 'catering' ? 'daawat' : 'yatra'),
      Text(serviceText(context, 'वाहन, कमरा या Catering सेवा देने वाले अपना विवरण जमा करें। सेवा केवल Admin की मंजूरी के बाद मैचिंग में शामिल होगी।')),
      const SizedBox(height: 16),
      DropdownButtonFormField<String>(
        value: _type,
        decoration: InputDecoration(labelText: serviceText(context, 'सेवा का प्रकार'), border: const OutlineInputBorder()),
        items: [
          DropdownMenuItem(value: 'vehicle', child: Text(serviceText(context, 'गाड़ी / वाहन'))),
          DropdownMenuItem(value: 'room', child: Text(serviceText(context, 'कमरा / ठहराव'))),
          DropdownMenuItem(value: 'catering', child: Text(serviceText(context, 'Catering / भोजन आयोजन'))),
        ],
        onChanged: (v) { if (v != null) setState(() => _type = v); },
      ),
      const SizedBox(height: 12),
      _field('नाम / व्यवसाय का नाम', _name),
      _field('मोबाइल नंबर', _phone, keyboard: TextInputType.phone),
      _field('शहर', _city),
      _field('सेवा क्षेत्र', _area),
      _field('वाहन/कमरा/मेन्यू और क्षमता का विवरण', _details, lines: 3),
      _field('अनुमानित दर / कीमत', _rate),
      SizedBox(height: 50, child: FilledButton.icon(
        onPressed: _saving ? null : _submit,
        icon: _saving ? const SizedBox(width: 18,height: 18,child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
        label: Text(serviceText(context, _saving ? 'जमा हो रहा है…' : 'पंजीकरण जमा करें')),
      )),
    ]),
  );
}
