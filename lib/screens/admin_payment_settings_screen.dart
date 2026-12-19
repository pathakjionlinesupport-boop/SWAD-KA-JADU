import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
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
      if (!mounted) return;
      setState(() {
        _qr = qr == null ? null : base64Decode(qr);
        _upi.text = upi ?? '';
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
      if (bytes.length > 2000000) throw const FormatException('Image too large');
      await _storage.write(key: _qrKey, value: base64Encode(bytes));
      if (!mounted) return;
      setState(() => _qr = bytes);
      _message('QR फोटो इस डिवाइस पर सेव हुई। प्राप्तकर्ता जाँचें।');
    } catch (_) {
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
      if (mounted) _message('UPI ID इस डिवाइस पर सेव हुई।');
    } catch (_) {
      if (mounted) _message('UPI ID सेव नहीं हुई।');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _upi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('पेमेंट सेटिंग')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('UPI QR फोटो', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
      const SizedBox(height: 8),
      ElevatedButton(onPressed: _busy ? null : _saveUpi, child: const Text('UPI ID सेव करें')),
      const SizedBox(height: 16),
      const Text('QR और UPI ID का प्राप्तकर्ता अलग फोन से स्कैन करके जाँचें। ये सेटिंग केवल इस डिवाइस पर सेव होती हैं; ग्राहक के दूसरे फोन पर अपने आप नहीं पहुँचतीं।'),
    ]),
  );
}
