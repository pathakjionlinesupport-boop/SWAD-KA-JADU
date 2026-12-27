import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

/// One shared source and presentation for all customer payment destinations.
class PaymentDetailsPanel extends StatelessWidget {
  const PaymentDetailsPanel({super.key, this.amount, this.onPayWithUpi});
  final double? amount;
  final VoidCallback? onPayWithUpi;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.doc('paymentSettings/current').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('भुगतान जानकारी लोड नहीं हो सकी। इंटरनेट जाँचें।'));
        }
        final data = snapshot.data?.data() ?? <String, dynamic>{};
        final qr = data['qrBase64'] is String ? data['qrBase64'] as String : '';
        final upi = (data['upiId'] as String? ?? '').trim();
        final payee = (data['payeeName'] as String? ?? data['accountName'] as String? ?? '').trim();
        final bank = (data['bankName'] as String? ?? '').trim();
        final accountName = (data['accountName'] as String? ?? '').trim();
        final account = (data['accountNumber'] as String? ?? '').trim();
        final ifsc = (data['ifsc'] as String? ?? '').trim();
        final paypalAccount = (data['paypalAccountEmail'] as String? ?? '').trim();
        final paypalLink = (data['paypalPaymentLink'] as String? ?? '').trim();
        final hasPaypal = paypalAccount.isNotEmpty || (Uri.tryParse(paypalLink)?.scheme == 'https' && Uri.tryParse(paypalLink)?.host.isNotEmpty == true);
        Uint8List? qrBytes;
        if (qr.isNotEmpty) {
          try { qrBytes = base64Decode(qr); } catch (_) {}
        }
        final hasDetails = qrBytes != null || upi.isNotEmpty || bank.isNotEmpty || account.isNotEmpty || hasPaypal;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('SWAD KA JADU — एकीकृत भुगतान', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              if (amount != null) ...[
                const SizedBox(height: 6),
                Text('भुगतान राशि: ₹${amount!.toStringAsFixed(2)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
                    color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
              ],
              if (qrBytes != null) ...[
                const SizedBox(height: 12),
                Center(child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: Image.memory(qrBytes, width: 210, height: 210, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Text('QR कोड पढ़ा नहीं जा सका।')),
                )),
                const SizedBox(height: 6),
                const Text('एक ही QR से भुगतान करें', textAlign: TextAlign.center),
              ],
              if (payee.isNotEmpty) ...[
                const Divider(height: 20),
                const Text('खाताधारक / प्राप्तकर्ता', style: TextStyle(fontWeight: FontWeight.w800)),
                SelectableText(payee, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              ],
              if (upi.isNotEmpty) ...[
                const Divider(height: 20),
                const Text('UPI ID', style: TextStyle(fontWeight: FontWeight.w800)),
                SelectableText(upi, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900,
                  color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
                Wrap(spacing: 8, children: [
                  TextButton.icon(onPressed: () => Clipboard.setData(ClipboardData(text: upi)),
                    icon: const Icon(Icons.copy_rounded), label: const Text('UPI कॉपी करें')),
                  if (onPayWithUpi != null)
                    TextButton.icon(onPressed: onPayWithUpi,
                      icon: const Icon(Icons.account_balance_wallet_outlined), label: const Text('UPI ऐप खोलें')),
                ]),
              ],
              if (bank.isNotEmpty || accountName.isNotEmpty || account.isNotEmpty || ifsc.isNotEmpty) ...[
                const Divider(height: 20),
                const Text('बैंक खाते की जानकारी', style: TextStyle(fontWeight: FontWeight.w900)),
                if (accountName.isNotEmpty) SelectableText('खाताधारक: $accountName'),
                if (bank.isNotEmpty) SelectableText('बैंक: $bank'),
                if (account.isNotEmpty) SelectableText('खाता संख्या: $account'),
                if (ifsc.isNotEmpty) SelectableText('IFSC: $ifsc'),
                TextButton.icon(
                  onPressed: () {
                    final details = [
                      if (accountName.isNotEmpty) 'खाताधारक: $accountName',
                      if (bank.isNotEmpty) 'बैंक: $bank',
                      if (account.isNotEmpty) 'खाता संख्या: $account',
                      if (ifsc.isNotEmpty) 'IFSC: $ifsc',
                    ].join('\n');
                    Clipboard.setData(ClipboardData(text: details));
                  },
                  icon: const Icon(Icons.copy_rounded), label: const Text('बैंक विवरण कॉपी करें')),
              ],
              if (hasPaypal) ...[
                const Divider(height: 24),
                const Text('विदेशी भुगतान — PayPal (Manual)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const Text('यह मैनुअल भुगतान विकल्प है। भुगतान की पुष्टि Admin करेगा; ऐप अपने-आप भुगतान सत्यापित नहीं करता।',
                  style: TextStyle(fontSize: 12, height: 1.4)),
                if (paypalAccount.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text('PayPal account / email', style: TextStyle(fontWeight: FontWeight.w800)),
                  SelectableText(paypalAccount, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  TextButton.icon(
                    onPressed: () => Clipboard.setData(ClipboardData(text: paypalAccount)),
                    icon: const Icon(Icons.copy_rounded), label: const Text('PayPal जानकारी कॉपी करें')),
                ],
                if (hasPaypal && paypalLink.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final uri = Uri.tryParse(paypalLink);
                      if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('PayPal payment link खोलें'),
                  ),
                ],
              ],
              if (!hasDetails)
                const Padding(padding: EdgeInsets.all(12),
                  child: Text('एडमिन ने अभी भुगतान विवरण उपलब्ध नहीं कराए हैं। भुगतान न करें।',
                    textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
        );
      },
    );
  }
}
