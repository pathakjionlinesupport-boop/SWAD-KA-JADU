import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/service_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/payment_details_panel.dart';
import 'service_receipt_screen.dart';
import '../widgets/customer_chat_action.dart';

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
  @override
  void dispose() { _utr.dispose(); super.dispose(); }

  Future<void> _pay() async {
    try {
      final snap = await FirebaseFirestore.instance.doc('paymentSettings/current').get();
      final data = snap.data();
      final upi = data?['upiId'];
      final name = data?['payeeName'];
      if (upi is! String || upi.trim().isEmpty) throw StateError('UPI unavailable');
      final uri = Uri(scheme: 'upi', host: 'pay', queryParameters: {
        'pa': upi.trim(), 'pn': name is String ? name : 'SWAD KA JADU',
        'am': widget.amount.toStringAsFixed(2), 'cu': 'INR',
      });
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) throw StateError('UPI unavailable');
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'UPI ऐप नहीं खुला। उपलब्ध QR या बैंक विवरण का उपयोग करें।'))));
    }
  }

  Future<void> _submit() async {
    if (!RegExp(r'^[A-Za-z0-9-]{8,40}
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
      Expanded(child: PaymentDetailsPanel(amount: widget.amount, onPayWithUpi: _pay)),
      Padding(padding: const EdgeInsets.all(12), child: Column(children: [
        TextField(controller: _utr, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.characters,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]'))],
          decoration: InputDecoration(labelText: serviceText(context, 'UPI UTR / PayPal Transaction Reference'))),
        const SizedBox(height: 8),
        FilledButton(onPressed: _saving ? null : _submit, child: Text(serviceText(context, 'UTR जमा करें'))),
      ])),
    ])),
  );
}
).hasMatch(_utr.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'सही UTR नंबर दर्ज करें।'))));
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
    appBar: AppBar(title: Text(serviceText(context, 'एकीकृत भुगतान'))),
    body: SafeArea(child: Column(children: [
      Expanded(child: PaymentDetailsPanel(amount: widget.amount, onPayWithUpi: _pay)),
      Padding(padding: const EdgeInsets.all(12), child: Column(children: [
        TextField(controller: _utr, keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: serviceText(context, 'UTR / Transaction Number'))),
        const SizedBox(height: 8),
        FilledButton(onPressed: _saving ? null : _submit, child: Text(serviceText(context, 'UTR जमा करें'))),
      ])),
    ])),
  );
}
