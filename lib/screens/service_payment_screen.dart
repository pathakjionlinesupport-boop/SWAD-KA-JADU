import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/service_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/payment_details_panel.dart';
import 'service_receipt_screen.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/service_brand_poster.dart';

/// Payment entry for a confirmed service booking.
class ServicePaymentScreen extends StatefulWidget {
  const ServicePaymentScreen({super.key, required this.bookingId, required this.amount, this.collection = 'haridwarTravelBookings', this.prefix = ''});
  final String bookingId;
  final String collection;
  final String prefix;
  final double amount;
  @override
  State<ServicePaymentScreen> createState() => _ServicePaymentScreenState();
}

class _ServicePaymentScreenState extends State<ServicePaymentScreen> {
  final _utr = TextEditingController();
  bool _saving = false;
  bool _quoteLoading = false;
  String? _country;
  String? _currencyCode;
  String? _foreignAmount;

  String _currencyFor(String? country) => switch (country) {
    'United States' => 'USD', 'United Kingdom' => 'GBP',
    'United Arab Emirates' => 'AED', 'Canada' => 'CAD',
    'Australia' => 'AUD', _ => 'USD',
  };

  Future<void> _loadForeignQuote(String country) async {
    final currency = _currencyFor(country);
    setState(() { _quoteLoading = true; _currencyCode = currency; _foreignAmount = null; });
    try {
      final response = await http.get(Uri.https('open.er-api.com', '/v6/latest/INR'))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw StateError('Exchange rate unavailable');
      final decoded = jsonDecode(response.body);
      final rates = decoded is Map ? decoded['rates'] : null;
      final rate = rates is Map ? rates[currency] : null;
      if (rate is! num || !rate.isFinite || rate <= 0) throw StateError('Currency rate unavailable');
      final converted = (widget.amount * rate).toStringAsFixed(2);
      if (mounted && _country == country) setState(() => _foreignAmount = converted);
    } catch (_) {
      if (mounted && _country == country) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'विदेशी मुद्रा दर अभी नहीं मिली। कृपया बाद में फिर प्रयास करें।'))));
      }
    } finally { if (mounted && _country == country) setState(() => _quoteLoading = false); }
  }
  @override
  void dispose() { _utr.dispose(); super.dispose(); }

  Future<void> _pay() async {
    if (_country == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'पहले अपना देश चुनें।'))));
      return;
    }
    try {
      final snap = await FirebaseFirestore.instance.doc('paymentSettings/current').get();
      final data = snap.data();
      if (_country == 'India') {
        final upi = data?['upiId'];
        final name = data?['payeeName'];
        if (upi is! String || upi.trim().isEmpty) throw StateError('UPI unavailable');
        final uri = Uri(scheme: 'upi', host: 'pay', queryParameters: {
          'pa': upi.trim(), 'pn': name is String ? name : 'SEVA SANGAM',
          'am': widget.amount.toStringAsFixed(2), 'cu': 'INR',
        });
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) throw StateError('UPI unavailable');
      } else {
        var link = (data?['paypalPaymentLink'] as String? ?? '').trim();
        if (link.isEmpty) throw StateError('PayPal payment link Admin ने सेट नहीं किया है।');
        if (_foreignAmount == null || _currencyCode == null) throw StateError('विदेशी मुद्रा की सही दर उपलब्ध नहीं है।');
        link = link.replaceAll('{amount}', _foreignAmount!).replaceAll('{currency}', _currencyCode!);
        var uri = Uri.tryParse(link);
        if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) throw StateError('PayPal link सही नहीं है।');
        if (uri.host.toLowerCase() == 'paypal.me') {
          final segments = uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
          if (segments.length == 1) {
            uri = uri.replace(path: '/' + segments.first + '/' + _foreignAmount! + _currencyCode!);
          }
        }
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) throw StateError('PayPal नहीं खुला।');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is StateError ? e.message : serviceText(context, 'भुगतान विकल्प नहीं खुला। Admin से भुगतान सेटिंग जाँचें।'))));
    }
  }

  Future<void> _submit() async {
    if (!RegExp(r'^[A-Za-z0-9-]{8,40}$').hasMatch(_utr.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'सही UPI UTR / PayPal transaction reference दर्ज करें।'))));
      return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection(widget.collection).doc(widget.bookingId).update({
        'paymentUtr': _utr.text.trim(), 'paymentStatus': 'pending_verification',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'UTR भेज दिया गया। भुगतान सत्यापन बाकी है।'))));
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) =>
          ServiceReceiptScreen(collection: widget.collection, id: widget.bookingId,
            prefix: widget.prefix, customerMode: true)));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'UTR सेव नहीं हुआ। दोबारा प्रयास करें।'))));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'एकीकृत भुगतान')), actions: const [CustomerChatAction()]),
    body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 0), child: const ServiceBrandPoster(brand: 'seva', compact: true)),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(serviceText(context, 'भुगतान देश चुनें'), style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _country,
            decoration: InputDecoration(border: const OutlineInputBorder(), hintText: serviceText(context, 'देश चुनें')),
            items: [
              DropdownMenuItem(value: 'India', child: Text(serviceText(context, 'भारत — UPI'))),
              DropdownMenuItem(value: 'United States', child: Text('United States')),
              DropdownMenuItem(value: 'United Kingdom', child: Text('United Kingdom')),
              DropdownMenuItem(value: 'United Arab Emirates', child: Text('United Arab Emirates')),
              DropdownMenuItem(value: 'Canada', child: Text('Canada')),
              DropdownMenuItem(value: 'Australia', child: Text('Australia')),
              DropdownMenuItem(value: 'Other', child: Text(serviceText(context, 'अन्य देश'))),

            ],
            onChanged: _saving ? null : (value) { setState(() { _country = value; _foreignAmount = null; _currencyCode = value == null || value == 'India' ? null : _currencyFor(value); }); if (value != null && value != 'India') _loadForeignQuote(value); },
          ),
          const SizedBox(height: 8),
          Text(_country == null ? serviceText(context, 'कुल राशि: ₹') + widget.amount.toStringAsFixed(2) : _country == 'India' ? serviceText(context, 'कुल राशि: ₹') + widget.amount.toStringAsFixed(2) : _foreignAmount == null ? (_quoteLoading ? 'Loading exchange rate…' : 'Foreign currency quote unavailable') : 'Total: $_currencyCode $_foreignAmount', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        ]),
      ),
      Expanded(child: _country == 'India'
          ? PaymentDetailsPanel(amount: widget.amount, onPayWithUpi: _pay)
          : Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_country != null && _country != 'India'
                ? serviceText(context, 'विदेश से भुगतान PayPal के माध्यम से करें। PayPal लिंक Admin की भुगतान सेटिंग से लिया जाएगा।')
                : serviceText(context, 'भुगतान शुरू करने से पहले देश चुनें.'),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 15)),
            ))),
      Padding(padding: const EdgeInsets.all(12), child: Column(children: [
        if (_country != null && _country != 'India')
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: _saving || _quoteLoading || _foreignAmount == null ? null : _pay,
            icon: const Icon(Icons.open_in_new_rounded), label: Text(serviceText(context, 'PayPal खोलें')),
          )),
        TextField(controller: _utr, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.characters,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]'))],
          decoration: InputDecoration(labelText: _country != null && _country != 'India' ? 'PayPal Transaction Reference' : 'UPI UTR / Transaction Reference')),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: FilledButton(
          onPressed: _saving || _country == null ? null : _submit,
          child: Text(serviceText(context, _saving ? 'जमा हो रहा है…' : 'भुगतान संदर्भ जमा करें')),
        )),
      ])),
    ])),
  );
}
