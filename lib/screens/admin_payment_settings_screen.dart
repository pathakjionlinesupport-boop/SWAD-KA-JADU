import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/intelligent_diary_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';

class AdminPaymentSettingsScreen extends StatefulWidget {
  const AdminPaymentSettingsScreen({super.key});
  @override
  State<AdminPaymentSettingsScreen> createState() => _AdminPaymentSettingsScreenState();
}

class _AdminPaymentSettingsScreenState extends State<AdminPaymentSettingsScreen> {
  static const _storage = FlutterSecureStorage();
  static const _qrKey = 'swad_payment_qr_image_v1';
  static const _upiKey = 'swad_payment_upi_id_v1';
  final _upi = TextEditingController();
  final _payeeName = TextEditingController(text: 'ANUPAM KUMAR PATHAK');
  final _bankName = TextEditingController();
  final _accountName = TextEditingController();
  final _accountNumber = TextEditingController();
  final _ifsc = TextEditingController();
  final _paypalAccount = TextEditingController();
  final _paypalLink = TextEditingController();
  Uint8List? _qr;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final qr = await _storage.read(key: _qrKey);
      final upi = await _storage.read(key: _upiKey);
      final doc = await FirebaseFirestore.instance.doc('paymentSettings/current').get();
      final data = doc.data();
      if (!mounted) return;
      setState(() {
        final image = data?['qrBase64'] as String? ?? qr;
        _qr = image == null || image.isEmpty ? null : base64Decode(image);
        _upi.text = data?['upiId'] as String? ?? upi ?? '';
        _payeeName.text = data?['payeeName'] as String? ?? 'ANUPAM KUMAR PATHAK';
        _bankName.text = data?['bankName'] as String? ?? '';
        _accountName.text = data?['accountName'] as String? ?? '';
        _accountNumber.text = data?['accountNumber'] as String? ?? '';
        _ifsc.text = data?['ifsc'] as String? ?? '';
        _paypalAccount.text = data?['paypalAccountEmail'] as String? ?? '';
        _paypalLink.text = data?['paypalPaymentLink'] as String? ?? '';
      });
    } catch (_) {
      if (mounted) _message('सेटिंग पढ़ी नहीं जा सकी।');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickQr() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200);
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.length > 600000) throw const FormatException('Image too large');
      await _storage.write(key: _qrKey, value: base64Encode(bytes));
      await FirebaseFirestore.instance.doc('paymentSettings/current').set({
        'qrBase64': base64Encode(bytes),
        'upiId': _upi.text.trim(),
        'payeeName': _payeeName.text.trim(),
        'bankName': _bankName.text.trim(),
        'accountName': _accountName.text.trim(),
        'accountNumber': _accountNumber.text.trim(),
        'ifsc': _ifsc.text.trim(),
        'paypalAccountEmail': _paypalAccount.text.trim(),
        'paypalPaymentLink': _paypalLink.text.trim(),
      });
      await IntelligentDiaryService.instance.record(
        action: 'Payment instructions / QR updated', how: 'Manual Setting → paymentSettings/current',
        why: 'मौजूदा payment instructions को Admin ने बदला', result: 'पेमेंट सेटिंग सेव हुई; UPI/QR/बैंक/PayPal मान डायरी में नहीं लिखे गए।',
        status: 'success', workDone: 1, workRemaining: 0);
      if (!mounted) return;
      setState(() => _qr = bytes);
      _message('QR फोटो सर्वर पर सेव हुई। प्राप्तकर्ता जाँचें।');
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Payment QR update failed', how: 'Manual Setting → paymentSettings/current',
        why: 'Admin ने QR update करने की कोशिश की', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1); } catch (_) {}
      if (mounted) _message('QR फोटो सेव नहीं हुई।');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveUpi() async {
    final value = _upi.text.trim();
    if (!RegExp(r'^[A-Za-z0-9._-]+@[A-Za-z0-9.-]+$').hasMatch(value)) {
      _message('कृपया सही UPI ID दर्ज करें।');
      return;
    }
    setState(() => _busy = true);
    try {
      await _storage.write(key: _upiKey, value: value);
      await FirebaseFirestore.instance.doc('paymentSettings/current').set({
        'upiId': value,
        'qrBase64': _qr == null ? '' : base64Encode(_qr!),
        'payeeName': _payeeName.text.trim(),
        'bankName': _bankName.text.trim(),
        'accountName': _accountName.text.trim(),
        'accountNumber': _accountNumber.text.trim(),
        'ifsc': _ifsc.text.trim(),
        'paypalAccountEmail': _paypalAccount.text.trim(),
        'paypalPaymentLink': _paypalLink.text.trim(),
      });
      await IntelligentDiaryService.instance.record(
        action: 'Payment instructions updated', how: 'Manual Setting → paymentSettings/current',
        why: 'मौजूदा payment instructions को Admin ने बदला', result: 'पेमेंट सेटिंग सेव हुई; संवेदनशील payment मान डायरी में नहीं लिखे गए।',
        status: 'success', workDone: 1, workRemaining: 0);
      if (mounted) _message('UPI ID सर्वर पर सेव हुई।');
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Payment instructions update failed', how: 'Manual Setting → paymentSettings/current',
        why: 'Admin ने payment instructions update करने की कोशिश की', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1); } catch (_) {}
      if (mounted) _message('UPI ID सेव नहीं हुई।');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _upi.dispose();
    _payeeName.dispose();
    _bankName.dispose();
    _accountName.dispose();
    _accountNumber.dispose();
    _ifsc.dispose();
    _paypalAccount.dispose();
    _paypalLink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('पेमेंट सेटिंग', maxLines: 1, overflow: TextOverflow.ellipsis))])),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('एकीकृत पेमेंट सेटिंग', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const Text('यही UPI और बैंक जानकारी सभी सेवाओं के भुगतान निर्देशों के लिए केंद्रीय रिकॉर्ड रहेगी।', style: TextStyle(fontSize: 12)),
      const SizedBox(height: 12),
      if (_qr != null) Image.memory(_qr!, height: 220, fit: BoxFit.contain),
      if (_qr == null) const Text('अभी QR फोटो नहीं लगी है।'),
      const SizedBox(height: 8),
      ElevatedButton.icon(onPressed: _busy ? null : _pickQr,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('QR फोटो चुनें / बदलें')),
      const SizedBox(height: 20),
      TextField(controller: _upi, enabled: !_busy,
        decoration: const InputDecoration(labelText: 'UPI ID')),
      const SizedBox(height: 12),
      TextField(controller: _payeeName, enabled: !_busy,
        decoration: const InputDecoration(labelText: 'पेमेंट प्राप्तकर्ता का नाम')),
      const SizedBox(height: 8),
      ElevatedButton(onPressed: _busy ? null : _saveUpi, child: const Text('UPI ID सेव करें')),
      const SizedBox(height: 20),
      const Text('बड़े ऑर्डर के लिए बैंक ट्रांसफर', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      TextField(controller: _accountName, enabled: !_busy, decoration: const InputDecoration(labelText: 'खाताधारक का नाम')),
      const SizedBox(height: 8),
      TextField(controller: _bankName, enabled: !_busy, decoration: const InputDecoration(labelText: 'बैंक का नाम')),
      const SizedBox(height: 8),
      TextField(controller: _accountNumber, enabled: !_busy, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'खाता संख्या')),
      const SizedBox(height: 8),
      TextField(controller: _ifsc, enabled: !_busy, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'IFSC कोड')),
      const SizedBox(height: 8),
      ElevatedButton(onPressed: _busy ? null : _saveUpi, child: const Text('सभी पेमेंट सेटिंग सेव करें')),
      const SizedBox(height: 16),
      const Divider(height: 28),
      const Text('विदेशी ग्राहक — PayPal (Manual)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const Text('यहाँ अपनी वास्तविक PayPal जानकारी स्वयं भरें। कोई जानकारी भरी न होने पर ग्राहक को PayPal विकल्प नहीं दिखेगा। भुगतान की जाँच Admin ही करेगा।', style: TextStyle(fontSize: 12)),
      const SizedBox(height: 8),
      TextField(controller: _paypalAccount, enabled: !_busy, keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(labelText: 'PayPal account / email (वैकल्पिक)')),
      const SizedBox(height: 8),
      TextField(controller: _paypalLink, enabled: !_busy, keyboardType: TextInputType.url,
        decoration: const InputDecoration(labelText: 'PayPal payment link (वैकल्पिक)', hintText: 'अपना वास्तविक https:// लिंक')),
      const SizedBox(height: 8),
      ElevatedButton(onPressed: _busy ? null : _saveUpi, child: const Text('UPI और PayPal सेटिंग सेव करें')),
      const SizedBox(height: 12),
      const Text('QR और UPI ID का प्राप्तकर्ता अलग फोन से स्कैन करके जाँचें। सेव करने पर सेटिंग ग्राहक के फोन पर भी उपलब्ध होगी।'),
    ]),
  );
}
