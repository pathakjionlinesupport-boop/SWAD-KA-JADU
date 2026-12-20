import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('सभी ऑर्डर'),
      actions: [
        IconButton(
          tooltip: 'कैटरिंग सूची अलग से खोलें',
          icon: const Icon(Icons.restaurant_menu_rounded),
          onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const CateringBookingsAdminScreen())),
        ),
      ],
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders')
        .orderBy('createdAt', descending: true).snapshots(),
      builder: (context, customerSnapshot) {
        if (customerSnapshot.hasError) {
          return _loadError(context, 'कस्टमर ऑर्डर', customerSnapshot.error);
        }
        if (!customerSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('cateringBookings')
            .orderBy('createdAt', descending: true).snapshots(),
          builder: (context, cateringSnapshot) {
            if (cateringSnapshot.hasError) {
              return _loadError(context, 'कैटरिंग ऑर्डर', cateringSnapshot.error);
            }
            if (!cateringSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final entries = <_AdminCombinedOrder>[];
            for (final doc in customerSnapshot.data!.docs) {
              final data = doc.data();
              entries.add(_AdminCombinedOrder(
                id: doc.id,
                displayId: 'CUS-${doc.id}',
                type: _AdminCombinedOrderType.customer,
                data: data,
                createdAt: data['createdAt'] is Timestamp
                    ? (data['createdAt'] as Timestamp).toDate()
                    : null,
              ));
            }
            for (final doc in cateringSnapshot.data!.docs) {
              final data = doc.data();
              entries.add(_AdminCombinedOrder(
                id: doc.id,
                displayId: 'CAT-${doc.id}',
                type: _AdminCombinedOrderType.catering,
                data: data,
                createdAt: data['createdAt'] is Timestamp
                    ? (data['createdAt'] as Timestamp).toDate()
                    : null,
              ));
            }
            entries.sort((a, b) {
              if (a.createdAt == null && b.createdAt == null) return 0;
              if (a.createdAt == null) return 1;
              if (b.createdAt == null) return -1;
              return b.createdAt!.compareTo(a.createdAt!);
            });

            if (entries.isEmpty) {
              return const Center(child: Text('अभी कोई ऑर्डर या कैटरिंग अनुरोध नहीं आया है।'));
            }
            final customerCount = customerSnapshot.data!.docs.length;
            final cateringCount = cateringSnapshot.data!.docs.length;
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Row(children: [
                  Expanded(child: _countChip('कस्टमर', customerCount, Icons.shopping_bag_outlined)),
                  const SizedBox(width: 8),
                  Expanded(child: _countChip('कैटरिंग / एड्रेस', cateringCount, Icons.restaurant_menu_rounded)),
                ]),
              ),
              Expanded(child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final data = entry.data;
                  final isCustomer = entry.type == _AdminCombinedOrderType.customer;
                  final date = entry.createdAt?.toLocal().toString() ?? 'समय उपलब्ध नहीं';
                  final name = data['customerName'] as String? ?? 'ग्राहक';
                  final phone = data['customerPhone'] as String? ?? '—';
                  final subtitle = isCustomer
                    ? 'मोबाइल: $phone\n₹${((data['total'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)} • ${_status(data)}\n$date'
                    : 'मोबाइल: $phone\nकार्यक्रम: ${data['eventType'] ?? '—'} • मेहमान: ${data['guestCount'] ?? '—'}\nस्थान: ${data['eventAddress'] ?? '—'}\nबुकिंग: ${data['bookingStatus'] ?? 'pending'} • भुगतान: ${data['paymentStatus'] ?? 'pending_verification'}\n$date';
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.cream,
                        child: Icon(
                          isCustomer ? Icons.shopping_bag_outlined : Icons.restaurant_menu_rounded,
                          color: AppTheme.emerald,
                        ),
                      ),
                      title: Row(children: [
                        Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w800))),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isCustomer ? AppTheme.emerald.withOpacity(.10) : AppTheme.gold.withOpacity(.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isCustomer ? 'कस्टमर ऑर्डर' : 'कैटरिंग / एड्रेस ऑर्डर',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ]),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SelectableText('यूनिक ID: ${entry.displayId}'),
                          Text(subtitle),
                        ]),
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        if (isCustomer) {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => AdminOrderDetailScreen(orderId: entry.id)));
                        } else {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => const CateringBookingsAdminScreen()));
                        }
                      },
                    ),
                  );
                },
              )),
            ]);
          },
        );
      },
    ),
  );

  static Widget _countChip(String label, int count, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(12)),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 17, color: AppTheme.emerald),
      const SizedBox(width: 6),
      Flexible(child: Text('$label: $count', overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
    ]),
  );

  static Widget _loadError(BuildContext context, String label, Object? error) {
    final user = FirebaseAuth.instance.currentUser;
    debugPrint('Admin combined $label stream failed: $error');
    return Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.lock_outline_rounded, size: 42, color: AppTheme.muted),
        const SizedBox(height: 10),
        Text('$label लोड नहीं हुए', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        const SizedBox(height: 8),
        Text('Firebase त्रुटि: $error', textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text('एडमिन अकाउंट: ${user?.email ?? 'लॉगिन नहीं'}', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const AdminOrdersScreen())),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('दोबारा जाँचें'),
        ),
      ]),
    ));
  }

  static String _status(Map<String, dynamic> data) {
    final payment = data['paymentStatus'] == 'verified' ? 'भुगतान सत्यापित' : data['paymentStatus'] == 'rejected' ? 'भुगतान अस्वीकार' : 'भुगतान जाँच बाकी';
    final order = data['orderStatus'] == 'accepted' ? 'ऑर्डर स्वीकार' : data['orderStatus'] == 'rejected' ? 'ऑर्डर अस्वीकार' : 'नया ऑर्डर';
    return order + ' • ' + payment;
  }
}

enum _AdminCombinedOrderType { customer, catering }

class _AdminCombinedOrder {
  const _AdminCombinedOrder({
    required this.id,
    required this.displayId,
    required this.type,
    required this.data,
    required this.createdAt,
  });
  final String id;
  final String displayId;
  final _AdminCombinedOrderType type;
  final Map<String, dynamic> data;
  final DateTime? createdAt;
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

class CateringBookingsAdminScreen extends StatelessWidget {
  const CateringBookingsAdminScreen({super.key});

  Future<void> _setPaymentStatus(BuildContext context, String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('cateringBookings').doc(id).update({
        'paymentStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('भुगतान स्थिति अपडेट हुई।')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('भुगतान स्थिति अपडेट नहीं हुई।')));
      }
    }
  }

  Future<void> _setStatus(BuildContext context, String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('cateringBookings').doc(id).update({
        'bookingStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कैटरिंग स्थिति अपडेट हुई।')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('स्थिति अपडेट नहीं हुई। Firestore Rules जाँचें।')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('कैटरिंग अनुरोध')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('cateringBookings')
        .orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final user = FirebaseAuth.instance.currentUser;
          debugPrint('Admin catering stream failed: ${snapshot.error}');
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock_outline_rounded, size: 42, color: AppTheme.muted),
              const SizedBox(height: 10),
              const Text('कैटरिंग अनुरोध लोड नहीं हुए', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              const SizedBox(height: 8),
              Text('Firebase त्रुटि: ${snapshot.error}', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('एडमिन अकाउंट: ${user?.email ?? 'लॉगिन नहीं'}', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const CateringBookingsAdminScreen())),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('दोबारा जाँचें'),
              ),
            ]),
          ));
        }
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('अभी कोई कैटरिंग अनुरोध नहीं है।'));
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final doc = docs[index];
            final d = doc.data();
            final date = d['eventDate'] is Timestamp
              ? (d['eventDate'] as Timestamp).toDate().toLocal().toString().split(' ').first : '—';
            final menu = d['menu'] is Map ? Map<String, dynamic>.from(d['menu'] as Map) : <String, dynamic>{};
            final menuText = menu.entries.map((e) => '${e.key} × ${e.value}').join(', ');
            final status = d['bookingStatus'] as String? ?? 'pending';
            return Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d['customerName'] as String? ?? 'ग्राहक', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 5),
                SelectableText('अनुरोध ID: ${doc.id}'),
                Text('मोबाइल: ${d['customerPhone'] ?? '—'}'),
                Text('कार्यक्रम: ${d['eventType'] ?? '—'} · तारीख: $date'),
                Text('मेहमान: ${d['guestCount'] ?? '—'} · हलवाई: ${d['needHalwai'] == true ? 'हाँ' : 'नहीं'}'),
                Text('मेन्यू: ${menuText.isEmpty ? 'कोई आइटम नहीं' : menuText}'),
                Text('स्थान: ${d['eventAddress'] ?? '—'}'),
                if (d['eventLatitude'] is num && d['eventLongitude'] is num)
                  SelectableText('GPS: ${d['eventLatitude']}, ${d['eventLongitude']}'),
                Text('भुगतान UTR: ${(d['paymentUtr'] as String?)?.isNotEmpty == true ? d['paymentUtr'] : 'नहीं दिया'}'),
                Text('बुकिंग स्थिति: $status'),
                Text('भुगतान स्थिति: ${d['paymentStatus'] ?? 'pending_verification'}'),
                if ((d['notes'] as String? ?? '').isNotEmpty) Text('निर्देश: ${d['notes']}'),
                if (d['eventLatitude'] is num && d['eventLongitude'] is num)
                  TextButton.icon(
                    onPressed: () {
                      final lat = d['eventLatitude'].toString();
                      final lng = d['eventLongitude'].toString();
                      launchUrl(Uri.parse('https://www.openstreetmap.org/?mlat=$lat&mlon=$lng#map=17/$lat/$lng'),
                        mode: LaunchMode.externalApplication);
                    },
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('कार्यक्रम स्थान नक्शे पर खोलें'),
                  ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'contacted'), child: const Text('संपर्क किया')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'confirmed'), child: const Text('बुकिंग पक्की')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'rejected'), child: const Text('अस्वीकार')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'completed'), child: const Text('पूरा हुआ')),
                  OutlinedButton(onPressed: () => _setPaymentStatus(context, doc.id, 'verified'), child: const Text('भुगतान सत्यापित')),
                  OutlinedButton(onPressed: () => _setPaymentStatus(context, doc.id, 'rejected'), child: const Text('भुगतान अस्वीकार')),
                ]),
              ]),
            ));
          },
        );
      },
    ),
  );
}
