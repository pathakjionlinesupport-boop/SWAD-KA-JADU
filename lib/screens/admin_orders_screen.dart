import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ग्राहक ऑर्डर')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('ऑर्डर लोड नहीं हुए। एडमिन लॉगिन और Firestore Rules जाँचें।', textAlign: TextAlign.center)));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final orders = snapshot.data!.docs;
        if (orders.isEmpty) return const Center(child: Text('अभी कोई ग्राहक ऑर्डर नहीं आया है।'));
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: orders.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final doc = orders[index];
            final data = doc.data();
            final created = data['createdAt'] is Timestamp ? (data['createdAt'] as Timestamp).toDate() : null;
            final total = (data['total'] as num?)?.toDouble() ?? 0;
            final utr = data['utr'] as String? ?? '—';
            final date = created == null ? 'समय लोड हो रहा है' : created.toLocal().toString();
            return Card(child: ListTile(
              leading: const CircleAvatar(backgroundColor: AppTheme.cream, child: Icon(Icons.receipt_long, color: AppTheme.emerald)),
              title: Text(data['customerName'] as String? ?? 'ग्राहक', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('₹' + total.toStringAsFixed(2) + ' • UTR: ' + utr + '\n' + date + '\nस्थिति: ' + _status(data)),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminOrderDetailScreen(orderId: doc.id))),
            ));
          },
        );
      },
    ),
  );

  static String _status(Map<String, dynamic> data) {
    final payment = data['paymentStatus'] == 'verified' ? 'भुगतान सत्यापित' : data['paymentStatus'] == 'rejected' ? 'भुगतान अस्वीकार' : 'भुगतान जाँच बाकी';
    final order = data['orderStatus'] == 'accepted' ? 'ऑर्डर स्वीकार' : data['orderStatus'] == 'rejected' ? 'ऑर्डर अस्वीकार' : 'नया ऑर्डर';
    return order + ' • ' + payment;
  }
}

class AdminOrderDetailScreen extends StatelessWidget {
  const AdminOrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  Future<void> _update(BuildContext context, Map<String, dynamic> changes) async {
    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({...changes, 'updatedAt': FieldValue.serverTimestamp()});
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ऑर्डर स्थिति अपडेट हुई।')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('स्थिति अपडेट नहीं हुई।')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderRef = FirebaseFirestore.instance.collection('orders').doc(orderId);
    return Scaffold(
      appBar: AppBar(title: const Text('ऑर्डर विवरण')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: orderRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('ऑर्डर विवरण नहीं खुला।'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final data = snapshot.data!.data();
          if (data == null) return const Center(child: Text('ऑर्डर उपलब्ध नहीं है।'));
          final items = data['items'] as List<dynamic>? ?? const [];
          final total = (data['total'] as num?)?.toDouble() ?? 0;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(data['customerName'] as String? ?? 'ग्राहक', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.forest)),
            SelectableText('ऑर्डर आईडी: ' + orderId),
            const SizedBox(height: 10),
            _info('मोबाइल', data['customerPhone'] as String? ?? '—'),
            _info('ईमेल', data['customerEmail'] as String? ?? '—'),
            _info('डिलीवरी पता', data['deliveryAddress'] as String? ?? '—'),
            if (data['deliveryLatitude'] is num && data['deliveryLongitude'] is num) ...[
              _info('GPS निर्देशांक',
                '${(data['deliveryLatitude'] as num).toStringAsFixed(6)}, ${(data['deliveryLongitude'] as num).toStringAsFixed(6)}'),
              OutlinedButton.icon(
                onPressed: () {
                  final lat = (data['deliveryLatitude'] as num).toString();
                  final lng = (data['deliveryLongitude'] as num).toString();
                  launchUrl(Uri.parse('https://www.openstreetmap.org/?mlat=$lat&mlon=$lng#map=17/$lat/$lng'),
                    mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.map_outlined),
                label: const Text('डिलीवरी स्थान नक्शे पर खोलें'),
              ),
            ],
            _info('UTR / Transaction ID', data['utr'] as String? ?? '—'),
            _info('कुल राशि', '₹' + total.toStringAsFixed(2)),
            const SizedBox(height: 10),
            const Text('ऑर्डर के आइटम', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            ...items.map((raw) {
              final item = Map<String, dynamic>.from(raw as Map);
              final price = (item['price'] as num?)?.toDouble() ?? 0;
              final lineTotal = (item['lineTotal'] as num?)?.toDouble() ?? 0;
              return ListTile(contentPadding: EdgeInsets.zero, title: Text(item['name'] as String? ?? 'आइटम'), subtitle: Text('₹' + price.toStringAsFixed(2) + ' × ' + (item['quantity'] ?? 0).toString()), trailing: Text('₹' + lineTotal.toStringAsFixed(2)));
            }),
            const Divider(),
            FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: orderRef.collection('paymentProof').doc('submission').get(),
              builder: (context, proofSnapshot) {
                if (!proofSnapshot.hasData) return const ListTile(title: Text('भुगतान स्क्रीनशॉट'), subtitle: Text('लोड हो रहा है…'));
                final proof = proofSnapshot.data!.data();
                if (proof == null) return const ListTile(title: Text('भुगतान स्क्रीनशॉट नहीं मिला'));
                try {
                  final bytes = base64Decode(proof['imageBase64'] as String);
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('ग्राहक का भुगतान स्क्रीनशॉट', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(bytes, fit: BoxFit.contain)),
                  ]);
                } catch (_) { return const ListTile(title: Text('स्क्रीनशॉट पढ़ा नहीं जा सका।')); }
              },
            ),
            const SizedBox(height: 14),
            const Text('एडमिन नियंत्रण', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(onPressed: () => _update(context, {'paymentStatus': 'verified'}), child: const Text('भुगतान सत्यापित')),
              OutlinedButton(onPressed: () => _update(context, {'paymentStatus': 'rejected'}), child: const Text('भुगतान अस्वीकार')),
              OutlinedButton(onPressed: () => _update(context, {'orderStatus': 'accepted'}), child: const Text('ऑर्डर स्वीकार')),
              OutlinedButton(onPressed: () => _update(context, {'orderStatus': 'rejected'}), child: const Text('ऑर्डर अस्वीकार')),
            ]),
          ]);
        },
      ),
    );
  }

  Widget _info(String title, String value) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.muted, fontWeight: FontWeight.w700)),
    const SizedBox(height: 4),
    SelectableText(value, style: const TextStyle(fontWeight: FontWeight.w600)),
  ])));
}