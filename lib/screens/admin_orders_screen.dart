import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import 'service_receipt_screen.dart';

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key, this.embedded = false});
  final bool embedded;

  Future<void> _setQuote(BuildContext context, _ReceiptEntry entry) async {
    final controller = TextEditingController(text: entry.data['paymentAmount']?.toString() ?? '');
    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('सेवा का कोटेशन तय करें'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'ग्राहक से कुल राशि (₹)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द')),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(controller.text.trim());
              if (value != null && value.isFinite && value > 0 && value <= 1000000) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: const Text('कोटेशन सेव करें'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (amount == null || !context.mounted) return;
    try {
      await FirebaseFirestore.instance.collection(entry.collection).doc(entry.id).update({
        'paymentAmount': amount,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कोटेशन राशि सेव हो गई। ग्राहक को बुकिंग कन्फर्म होने पर भुगतान विकल्प दिखेगा।')));
      }
    } catch (error) {
      debugPrint('Service quote update failed: $error');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कोटेशन सेव नहीं हुआ। Firestore अनुमति जाँचें।')));
      }
    }
  }

  Future<void> _setServiceWorkflow(BuildContext context, _ReceiptEntry entry, Map<String, dynamic> changes) async {
    try {
      await FirebaseFirestore.instance.collection(entry.collection).doc(entry.id).update({
        ...changes, 'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('सेवा स्थिति अपडेट हुई।')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थिति अपडेट नहीं हुई: ' + e.toString())));
    }
  }

  Future<void> _assignApprovedProvider(BuildContext context, _ReceiptEntry entry) async {
    final providerType = switch (entry.prefix) {
      'CAT' => 'catering',
      'VEH' => 'vehicle',
      'ROOM' => 'room',
      _ => '',
    };
    if (providerType.isEmpty) return;
    try {
      final city = (entry.data['city'] ?? 'Haridwar').toString().trim();
      String cityKey(String value) => value.trim().toLowerCase()
          .replaceAll('हरिद्वार', 'haridwar')
          .replaceAll('hardwar', 'haridwar');
      final snapshot = await FirebaseFirestore.instance
          .collection('serviceProviders')
          .where('status', isEqualTo: 'approved')
          .get();
      final providers = snapshot.docs.where((doc) {
        final data = doc.data();
        final phone = (data['phone'] ?? '').toString();
        return data['providerType'] == providerType &&
            cityKey((data['city'] ?? '').toString()) == cityKey(city) &&
            RegExp(r'^[6-9][0-9]{9}
  @override
  Widget build(BuildContext context) {
    final inbox = StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, food) {
        if (food.hasError) return _error('खाना', food.error);
        if (!food.hasData) return const Center(child: CircularProgressIndicator());
        return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
          stream: FirebaseFirestore.instance.collection('cateringBookings').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, cat) {
            if (cat.hasError) return _error('कैटरिंग', cat.error);
            if (!cat.hasData) return const Center(child: CircularProgressIndicator());
            return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
              stream: FirebaseFirestore.instance.collection('haridwarTravelBookings').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, travel) {
                if (travel.hasError) return _error('यात्रा', travel.error);
                if (!travel.hasData) return const Center(child: CircularProgressIndicator());
                return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('specialServiceBookings').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, work) {
                    if (work.hasError) return _error('विशेष काम', work.error);
                    if (!work.hasData) return const Center(child: CircularProgressIndicator());
                    final rows = <_ReceiptEntry>[];
                    for (final d in food.data!.docs) {
                      if (d.data()['orderStatus'] != 'rejected') rows.add(_ReceiptEntry('FOOD', 'orders', d.id, d.data(), Icons.restaurant));
                    }
                    for (final d in cat.data!.docs) {
                      if (d.data()['bookingStatus'] != 'rejected') rows.add(_ReceiptEntry('CAT', 'cateringBookings', d.id, d.data(), Icons.restaurant_menu));
                    }
                    for (final d in travel.data!.docs) {
                      final vehicle = d.data()['bookingType'] == 'vehicle';
                      if (d.data()['bookingStatus'] != 'rejected') rows.add(_ReceiptEntry(vehicle ? 'VEH' : 'ROOM', 'haridwarTravelBookings', d.id, d.data(), vehicle ? Icons.local_taxi : Icons.home));
                    }
                    for (final d in work.data!.docs) {
                      if (d.data()['bookingStatus'] != 'rejected') rows.add(_ReceiptEntry('WORK', 'specialServiceBookings', d.id, d.data(), Icons.handyman_rounded));
                    }
                    rows.sort((a, b) => b.time.compareTo(a.time));
                    if (rows.isEmpty) return const Center(child: Text('अभी कोई ऑर्डर या बुकिंग नहीं है।'));
                    return ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: rows.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final entry = rows[i], data = entry.data;
                        final title = switch (entry.prefix) {
                          'FOOD' => 'खाना',
                          'CAT' => 'कैटरिंग',
                          'VEH' => 'गाड़ी',
                          'ROOM' => 'कमरा',
                          _ => (data['serviceCategory'] ?? data['workType'] ?? 'विशेष काम').toString(),
                        };
                        final name = (data['customerName'] ?? data['name'] ?? 'ग्राहक').toString();
                        final status = data[entry.prefix == 'FOOD' ? 'orderStatus' : 'bookingStatus'] ?? 'pending';
                        final uniqueId = '${entry.prefix}-${entry.id}';
                        return Card(child: Column(mainAxisSize: MainAxisSize.min, children: [
                          ListTile(
                            leading: CircleAvatar(child: Icon(entry.icon)),
                            title: Text('$title • $name'),
                            subtitle: Text('यूनिक ID: $uniqueId\nस्थिति: $status'
                              + (data['paymentAmount'] is num ? '\nराशि: ₹${(data['paymentAmount'] as num).toStringAsFixed(2)}' : '')),
                            trailing: const Icon(Icons.receipt_long),
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceReceiptScreen(collection: entry.collection, id: entry.id, prefix: entry.prefix))),
                          ),
                          if (entry.prefix != 'FOOD')
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                              child: Wrap(spacing: 6, runSpacing: 4, alignment: WrapAlignment.end, children: [
                                if ((entry.prefix == 'CAT' || entry.prefix == 'VEH' || entry.prefix == 'ROOM') && status == 'pending')
                                  OutlinedButton.icon(
                                    onPressed: () => _assignApprovedProvider(context, entry),
                                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                                    label: const Text('प्रदाता हाथ से चुनें'),
                                  ),
                                TextButton.icon(
                                  onPressed: () => _setQuote(context, entry),
                                  icon: const Icon(Icons.currency_rupee_rounded, size: 18),
                                  label: Text(data['paymentAmount'] is num ? 'राशि बदलें' : 'राशि तय करें'),
                                ),
                                if (status != 'confirmed' && status != 'completed' && status != 'rejected')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {entry.prefix == 'FOOD' ? 'orderStatus' : 'bookingStatus': 'confirmed'}),
                                    child: const Text('बुकिंग कन्फर्म'),
                                  ),
                                if (data['paymentStatus'] == 'pending_verification')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {'paymentStatus': 'verified'}),
                                    child: const Text('भुगतान सत्यापित'),
                                  ),
                                if ((entry.prefix == 'VEH' || entry.prefix == 'ROOM') && status == 'pending')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {'bookingStatus': 'contacted'}),
                                    child: const Text('संपर्क किया'),
                                  ),
                                if ((entry.prefix == 'VEH' || entry.prefix == 'ROOM') && status == 'confirmed')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {'bookingStatus': 'completed'}),
                                    child: const Text('सेवा पूरी'),
                                  ),
                                if ((entry.prefix == 'VEH' || entry.prefix == 'ROOM') && status != 'rejected' && status != 'completed')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {'bookingStatus': 'rejected'}),
                                    child: const Text('अस्वीकार'),
                                  ),
                              ]),
                            ),
                        ]));
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
    if (embedded) return inbox;
    return Scaffold(appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('सभी ऑर्डर और बुकिंग', maxLines: 1, overflow: TextOverflow.ellipsis))])), body: inbox);
  }
  static Widget _error(String label,Object? error)=>Center(child:Padding(padding:const EdgeInsets.all(16),child:Text('$label लोड नहीं हुआ।\n$error',textAlign:TextAlign.center)));
}
class _ReceiptEntry {
  const _ReceiptEntry(this.prefix,this.collection,this.id,this.data,this.icon);
  final String prefix,collection,id;
  final Map<String,dynamic> data;
  final IconData icon;
  int get time=>data['createdAt'] is Timestamp?(data['createdAt'] as Timestamp).millisecondsSinceEpoch:0;
}

class AdminOrderDetailScreen extends StatelessWidget {
  AdminOrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  Future<void> _update(BuildContext context, Map<String, dynamic> changes) async {
    try {
      final ref = FirebaseFirestore.instance.collection('orders').doc(orderId);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);
        final current = snapshot.data();
        if (current == null) throw StateError('ऑर्डर नहीं मिला।');
        if (changes['orderStatus'] == 'completed') {
          if (current['paymentStatus'] != 'verified' ||
              current['orderStatus'] == 'rejected') {
            throw StateError('केवल सत्यापित और अस्वीकृत न किए गए ऑर्डर को पूर्ण करें।');
          }
          if (current['orderStatus'] == 'completed') return;
        }
        transaction.update(ref, {
          ...changes,
          if (changes['orderStatus'] == 'completed') 'completedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ऑर्डर स्थिति अपडेट हुई।')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थिति अपडेट नहीं हुई।')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderRef = FirebaseFirestore.instance.collection('orders').doc(orderId);
    return Scaffold(
      appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('ऑर्डर विवरण', maxLines: 1, overflow: TextOverflow.ellipsis))])),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: orderRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('ऑर्डर विवरण नहीं खुला।'));
          if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
          final data = snapshot.data!.data();
          if (data == null) return Center(child: Text('ऑर्डर उपलब्ध नहीं है।'));
          final items = data['items'] as List<dynamic>? ?? [];
          final total = (data['total'] as num?)?.toDouble() ?? 0;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(data['customerName'] as String? ?? 'ग्राहक', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
            SelectableText('ऑर्डर आईडी: ' + orderId),
            SizedBox(height: 10),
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
                icon: Icon(Icons.map_outlined),
                label: Text('डिलीवरी स्थान नक्शे पर खोलें'),
              ),
            ],
            _info('UTR / Transaction ID', data['utr'] as String? ?? '—'),
            _info('कुल राशि', '₹' + total.toStringAsFixed(2)),
            SizedBox(height: 10),
            Text('ऑर्डर के आइटम', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            ...items.map((raw) {
              final item = Map<String, dynamic>.from(raw as Map);
              final price = (item['price'] as num?)?.toDouble() ?? 0;
              final lineTotal = (item['lineTotal'] as num?)?.toDouble() ?? 0;
              return ListTile(contentPadding: EdgeInsets.zero, title: Text(item['name'] as String? ?? 'आइटम'), subtitle: Text('₹' + price.toStringAsFixed(2) + ' × ' + (item['quantity'] ?? 0).toString()), trailing: Text('₹' + lineTotal.toStringAsFixed(2)));
            }),
            Divider(),
            FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: orderRef.collection('paymentProof').doc('submission').get(),
              builder: (context, proofSnapshot) {
                if (proofSnapshot.hasError) return ListTile(title: Text('भुगतान स्क्रीनशॉट'), subtitle: Text('स्क्रीनशॉट लोड नहीं हुआ। कृपया इंटरनेट जाँचकर दोबारा खोलें।'));
                if (!proofSnapshot.hasData) return ListTile(title: Text('भुगतान स्क्रीनशॉट'), subtitle: Text('लोड हो रहा है…'));
                final proof = proofSnapshot.data!.data();
                if (proof == null) return ListTile(title: Text('भुगतान स्क्रीनशॉट नहीं मिला'));
                try {
                  final bytes = base64Decode(proof['imageBase64'] as String);
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('ग्राहक का भुगतान स्क्रीनशॉट', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                    SizedBox(height: 8),
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(bytes, fit: BoxFit.contain)),
                  ]);
                } catch (_) { return ListTile(title: Text('स्क्रीनशॉट पढ़ा नहीं जा सका।')); }
              },
            ),
            SizedBox(height: 14),
            Text('एडमिन नियंत्रण', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(onPressed: () => _update(context, {'paymentStatus': 'verified'}), child: Text('भुगतान सत्यापित')),
              OutlinedButton(onPressed: () => _update(context, {'paymentStatus': 'rejected'}), child: Text('भुगतान अस्वीकार')),
              OutlinedButton(onPressed: () => _update(context, {'orderStatus': 'accepted'}), child: Text('ऑर्डर स्वीकार')),
              OutlinedButton(onPressed: () => _update(context, {'orderStatus': 'rejected'}), child: Text('ऑर्डर अस्वीकार')),
              OutlinedButton(
                onPressed: data['paymentStatus'] == 'verified' && data['orderStatus'] != 'completed' && data['orderStatus'] != 'rejected'
                    ? () => _update(context, {'orderStatus': 'completed'})
                    : null,
                child: Text('ऑर्डर पूर्ण करें'),
              ),
            ]),
          ]);
        },
      ),
    );
  }

  Widget _info(String title, String value) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: TextStyle(fontSize: 12, color: AppTheme.adaptiveTextColor(AppTheme.muted), fontWeight: FontWeight.w700)),
    SizedBox(height: 4),
    SelectableText(value, style: TextStyle(fontWeight: FontWeight.w600)),
  ])));
}

class CateringBookingsAdminScreen extends StatelessWidget {
  Future<void> _setQuote(BuildContext context, String id, num? existing) async {
    final controller = TextEditingController(text: existing?.toString() ?? '');
    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('कैटरिंग कोटेशन'),
        content: TextField(controller: controller, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'कुल राशि (₹)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द')),
          TextButton(onPressed: () {
            final value = double.tryParse(controller.text.trim());
            if (value != null && value.isFinite && value > 0) Navigator.pop(dialogContext, value);
          }, child: const Text('राशि चुनें')),
        ],
      ),
    );
    controller.dispose();
    if (amount == null || !context.mounted) return;
    try {
      await FirebaseFirestore.instance.collection('cateringBookings').doc(id).update({
        'paymentAmount': amount, 'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कोटेशन राशि सेव हुई।')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कोटेशन सेव नहीं हुआ।')));
    }
  }

  CateringBookingsAdminScreen({super.key});

  Future<void> _setPaymentStatus(BuildContext context, String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('cateringBookings').doc(id).update({
        'paymentStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('भुगतान स्थिति अपडेट हुई।')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('भुगतान स्थिति अपडेट नहीं हुई।')));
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('कैटरिंग स्थिति अपडेट हुई।')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थिति अपडेट नहीं हुई। Firestore Rules जाँचें।')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('कैटरिंग अनुरोध', maxLines: 1, overflow: TextOverflow.ellipsis))])),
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
              Icon(Icons.lock_outline_rounded, size: 42, color: AppTheme.adaptiveTextColor(AppTheme.muted)),
              SizedBox(height: 10),
              Text('कैटरिंग अनुरोध लोड नहीं हुए', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              SizedBox(height: 8),
              Text('Firebase त्रुटि: ${snapshot.error}', textAlign: TextAlign.center),
              SizedBox(height: 8),
              Text('एडमिन अकाउंट: ${user?.email ?? 'लॉगिन नहीं'}', textAlign: TextAlign.center),
              SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => CateringBookingsAdminScreen())),
                icon: Icon(Icons.refresh_rounded),
                label: Text('दोबारा जाँचें'),
              ),
            ]),
          ));
        }
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return Center(child: Text('अभी कोई कैटरिंग अनुरोध नहीं है।'));
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => SizedBox(height: 10),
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
                Text(d['customerName'] as String? ?? 'ग्राहक', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                SizedBox(height: 5),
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
                Text('कोटेशन राशि: ${d['paymentAmount'] ?? 'अभी तय नहीं'}'),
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
                    icon: Icon(Icons.map_outlined),
                    label: Text('कार्यक्रम स्थान नक्शे पर खोलें'),
                  ),
                SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(onPressed: () => _setQuote(context, doc.id, d['paymentAmount'] is num ? d['paymentAmount'] as num : null), child: const Text('कोटेशन राशि')), 
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'contacted'), child: Text('संपर्क किया')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'confirmed'), child: Text('बुकिंग पक्की')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'rejected'), child: Text('अस्वीकार')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'completed'), child: Text('पूरा हुआ')),
                  OutlinedButton(onPressed: () => _setPaymentStatus(context, doc.id, 'verified'), child: Text('भुगतान सत्यापित')),
                  OutlinedButton(onPressed: () => _setPaymentStatus(context, doc.id, 'rejected'), child: Text('भुगतान अस्वीकार')),
                ]),
              ]),
            ));
          },
        );
      },
    ),
  );
}
).hasMatch(phone);
      }).toList();
      if (providers.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(city + ' में मंजूर ' + providerType + ' प्रदाता उपलब्ध नहीं है।')),
          );
        }
        return;
      }

      String? selectedId = providers.first.id;
      final chosenId = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('मंजूर प्रदाता चुनें'),
            content: DropdownButtonFormField<String>(
              value: selectedId,
              isExpanded: true,
              items: providers.map((provider) {
                final data = provider.data();
                final label = (data['name'] ?? 'प्रदाता').toString() +
                    ' • ' + (data['phone'] ?? '').toString() +
                    '\n' + (data['expectedRate'] ?? '').toString();
                return DropdownMenuItem<String>(
                  value: provider.id,
                  child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (value) => setDialogState(() => selectedId = value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('वापस'),
              ),
              FilledButton(
                onPressed: selectedId == null
                    ? null
                    : () => Navigator.pop(dialogContext, selectedId),
                child: const Text('प्रदाता चुनें'),
              ),
            ],
          ),
        ),
      );
      if (chosenId == null || !context.mounted) return;
      final selected = providers.firstWhere((provider) => provider.id == chosenId);
      final provider = selected.data();
      final bookingRef = FirebaseFirestore.instance
          .collection(entry.collection).doc(entry.id);
      final booking = await bookingRef.get();
      if (booking.data()?['bookingStatus'] != 'pending') {
        throw StateError('बुकिंग अब लंबित नहीं है; पहले उसकी वर्तमान स्थिति जाँचें।');
      }
      await bookingRef.update({
        'assignedProviderId': selected.id,
        'assignedProviderName': (provider['name'] ?? '').toString(),
        'assignedProviderPhone': (provider['phone'] ?? '').toString(),
        'assignedProviderRate': (provider['expectedRate'] ?? '').toString(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('प्रदाता जोड़ दिया गया। बुकिंग की अंतिम पुष्टि Admin अलग से करेगा।')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('प्रदाता नहीं जोड़ा गया: ' + error.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inbox = StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, food) {
        if (food.hasError) return _error('खाना', food.error);
        if (!food.hasData) return const Center(child: CircularProgressIndicator());
        return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
          stream: FirebaseFirestore.instance.collection('cateringBookings').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, cat) {
            if (cat.hasError) return _error('कैटरिंग', cat.error);
            if (!cat.hasData) return const Center(child: CircularProgressIndicator());
            return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
              stream: FirebaseFirestore.instance.collection('haridwarTravelBookings').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, travel) {
                if (travel.hasError) return _error('यात्रा', travel.error);
                if (!travel.hasData) return const Center(child: CircularProgressIndicator());
                return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('specialServiceBookings').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, work) {
                    if (work.hasError) return _error('विशेष काम', work.error);
                    if (!work.hasData) return const Center(child: CircularProgressIndicator());
                    final rows = <_ReceiptEntry>[];
                    for (final d in food.data!.docs) {
                      if (d.data()['orderStatus'] != 'rejected') rows.add(_ReceiptEntry('FOOD', 'orders', d.id, d.data(), Icons.restaurant));
                    }
                    for (final d in cat.data!.docs) {
                      if (d.data()['bookingStatus'] != 'rejected') rows.add(_ReceiptEntry('CAT', 'cateringBookings', d.id, d.data(), Icons.restaurant_menu));
                    }
                    for (final d in travel.data!.docs) {
                      final vehicle = d.data()['bookingType'] == 'vehicle';
                      if (d.data()['bookingStatus'] != 'rejected') rows.add(_ReceiptEntry(vehicle ? 'VEH' : 'ROOM', 'haridwarTravelBookings', d.id, d.data(), vehicle ? Icons.local_taxi : Icons.home));
                    }
                    for (final d in work.data!.docs) {
                      if (d.data()['bookingStatus'] != 'rejected') rows.add(_ReceiptEntry('WORK', 'specialServiceBookings', d.id, d.data(), Icons.handyman_rounded));
                    }
                    rows.sort((a, b) => b.time.compareTo(a.time));
                    if (rows.isEmpty) return const Center(child: Text('अभी कोई ऑर्डर या बुकिंग नहीं है।'));
                    return ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: rows.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final entry = rows[i], data = entry.data;
                        final title = switch (entry.prefix) {
                          'FOOD' => 'खाना',
                          'CAT' => 'कैटरिंग',
                          'VEH' => 'गाड़ी',
                          'ROOM' => 'कमरा',
                          _ => (data['serviceCategory'] ?? data['workType'] ?? 'विशेष काम').toString(),
                        };
                        final name = (data['customerName'] ?? data['name'] ?? 'ग्राहक').toString();
                        final status = data[entry.prefix == 'FOOD' ? 'orderStatus' : 'bookingStatus'] ?? 'pending';
                        final uniqueId = '${entry.prefix}-${entry.id}';
                        return Card(child: Column(mainAxisSize: MainAxisSize.min, children: [
                          ListTile(
                            leading: CircleAvatar(child: Icon(entry.icon)),
                            title: Text('$title • $name'),
                            subtitle: Text('यूनिक ID: $uniqueId\nस्थिति: $status'
                              + (data['paymentAmount'] is num ? '\nराशि: ₹${(data['paymentAmount'] as num).toStringAsFixed(2)}' : '')),
                            trailing: const Icon(Icons.receipt_long),
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceReceiptScreen(collection: entry.collection, id: entry.id, prefix: entry.prefix))),
                          ),
                          if (entry.prefix != 'FOOD')
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                              child: Wrap(spacing: 6, runSpacing: 4, alignment: WrapAlignment.end, children: [
                                TextButton.icon(
                                  onPressed: () => _setQuote(context, entry),
                                  icon: const Icon(Icons.currency_rupee_rounded, size: 18),
                                  label: Text(data['paymentAmount'] is num ? 'राशि बदलें' : 'राशि तय करें'),
                                ),
                                if (status != 'confirmed' && status != 'completed' && status != 'rejected')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {entry.prefix == 'FOOD' ? 'orderStatus' : 'bookingStatus': 'confirmed'}),
                                    child: const Text('बुकिंग कन्फर्म'),
                                  ),
                                if (data['paymentStatus'] == 'pending_verification')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {'paymentStatus': 'verified'}),
                                    child: const Text('भुगतान सत्यापित'),
                                  ),
                                if ((entry.prefix == 'VEH' || entry.prefix == 'ROOM') && status == 'pending')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {'bookingStatus': 'contacted'}),
                                    child: const Text('संपर्क किया'),
                                  ),
                                if ((entry.prefix == 'VEH' || entry.prefix == 'ROOM') && status == 'confirmed')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {'bookingStatus': 'completed'}),
                                    child: const Text('सेवा पूरी'),
                                  ),
                                if ((entry.prefix == 'VEH' || entry.prefix == 'ROOM') && status != 'rejected' && status != 'completed')
                                  OutlinedButton(
                                    onPressed: () => _setServiceWorkflow(context, entry, {'bookingStatus': 'rejected'}),
                                    child: const Text('अस्वीकार'),
                                  ),
                              ]),
                            ),
                        ]));
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
    if (embedded) return inbox;
    return Scaffold(appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('सभी ऑर्डर और बुकिंग', maxLines: 1, overflow: TextOverflow.ellipsis))])), body: inbox);
  }
  static Widget _error(String label,Object? error)=>Center(child:Padding(padding:const EdgeInsets.all(16),child:Text('$label लोड नहीं हुआ।\n$error',textAlign:TextAlign.center)));
}
class _ReceiptEntry {
  const _ReceiptEntry(this.prefix,this.collection,this.id,this.data,this.icon);
  final String prefix,collection,id;
  final Map<String,dynamic> data;
  final IconData icon;
  int get time=>data['createdAt'] is Timestamp?(data['createdAt'] as Timestamp).millisecondsSinceEpoch:0;
}

class AdminOrderDetailScreen extends StatelessWidget {
  AdminOrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  Future<void> _update(BuildContext context, Map<String, dynamic> changes) async {
    try {
      final ref = FirebaseFirestore.instance.collection('orders').doc(orderId);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);
        final current = snapshot.data();
        if (current == null) throw StateError('ऑर्डर नहीं मिला।');
        if (changes['orderStatus'] == 'completed') {
          if (current['paymentStatus'] != 'verified' ||
              current['orderStatus'] == 'rejected') {
            throw StateError('केवल सत्यापित और अस्वीकृत न किए गए ऑर्डर को पूर्ण करें।');
          }
          if (current['orderStatus'] == 'completed') return;
        }
        transaction.update(ref, {
          ...changes,
          if (changes['orderStatus'] == 'completed') 'completedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ऑर्डर स्थिति अपडेट हुई।')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थिति अपडेट नहीं हुई।')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderRef = FirebaseFirestore.instance.collection('orders').doc(orderId);
    return Scaffold(
      appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('ऑर्डर विवरण', maxLines: 1, overflow: TextOverflow.ellipsis))])),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: orderRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('ऑर्डर विवरण नहीं खुला।'));
          if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
          final data = snapshot.data!.data();
          if (data == null) return Center(child: Text('ऑर्डर उपलब्ध नहीं है।'));
          final items = data['items'] as List<dynamic>? ?? [];
          final total = (data['total'] as num?)?.toDouble() ?? 0;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(data['customerName'] as String? ?? 'ग्राहक', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
            SelectableText('ऑर्डर आईडी: ' + orderId),
            SizedBox(height: 10),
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
                icon: Icon(Icons.map_outlined),
                label: Text('डिलीवरी स्थान नक्शे पर खोलें'),
              ),
            ],
            _info('UTR / Transaction ID', data['utr'] as String? ?? '—'),
            _info('कुल राशि', '₹' + total.toStringAsFixed(2)),
            SizedBox(height: 10),
            Text('ऑर्डर के आइटम', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            ...items.map((raw) {
              final item = Map<String, dynamic>.from(raw as Map);
              final price = (item['price'] as num?)?.toDouble() ?? 0;
              final lineTotal = (item['lineTotal'] as num?)?.toDouble() ?? 0;
              return ListTile(contentPadding: EdgeInsets.zero, title: Text(item['name'] as String? ?? 'आइटम'), subtitle: Text('₹' + price.toStringAsFixed(2) + ' × ' + (item['quantity'] ?? 0).toString()), trailing: Text('₹' + lineTotal.toStringAsFixed(2)));
            }),
            Divider(),
            FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: orderRef.collection('paymentProof').doc('submission').get(),
              builder: (context, proofSnapshot) {
                if (proofSnapshot.hasError) return ListTile(title: Text('भुगतान स्क्रीनशॉट'), subtitle: Text('स्क्रीनशॉट लोड नहीं हुआ। कृपया इंटरनेट जाँचकर दोबारा खोलें।'));
                if (!proofSnapshot.hasData) return ListTile(title: Text('भुगतान स्क्रीनशॉट'), subtitle: Text('लोड हो रहा है…'));
                final proof = proofSnapshot.data!.data();
                if (proof == null) return ListTile(title: Text('भुगतान स्क्रीनशॉट नहीं मिला'));
                try {
                  final bytes = base64Decode(proof['imageBase64'] as String);
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('ग्राहक का भुगतान स्क्रीनशॉट', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                    SizedBox(height: 8),
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(bytes, fit: BoxFit.contain)),
                  ]);
                } catch (_) { return ListTile(title: Text('स्क्रीनशॉट पढ़ा नहीं जा सका।')); }
              },
            ),
            SizedBox(height: 14),
            Text('एडमिन नियंत्रण', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(onPressed: () => _update(context, {'paymentStatus': 'verified'}), child: Text('भुगतान सत्यापित')),
              OutlinedButton(onPressed: () => _update(context, {'paymentStatus': 'rejected'}), child: Text('भुगतान अस्वीकार')),
              OutlinedButton(onPressed: () => _update(context, {'orderStatus': 'accepted'}), child: Text('ऑर्डर स्वीकार')),
              OutlinedButton(onPressed: () => _update(context, {'orderStatus': 'rejected'}), child: Text('ऑर्डर अस्वीकार')),
              OutlinedButton(
                onPressed: data['paymentStatus'] == 'verified' && data['orderStatus'] != 'completed' && data['orderStatus'] != 'rejected'
                    ? () => _update(context, {'orderStatus': 'completed'})
                    : null,
                child: Text('ऑर्डर पूर्ण करें'),
              ),
            ]),
          ]);
        },
      ),
    );
  }

  Widget _info(String title, String value) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: TextStyle(fontSize: 12, color: AppTheme.adaptiveTextColor(AppTheme.muted), fontWeight: FontWeight.w700)),
    SizedBox(height: 4),
    SelectableText(value, style: TextStyle(fontWeight: FontWeight.w600)),
  ])));
}

class CateringBookingsAdminScreen extends StatelessWidget {
  Future<void> _setQuote(BuildContext context, String id, num? existing) async {
    final controller = TextEditingController(text: existing?.toString() ?? '');
    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('कैटरिंग कोटेशन'),
        content: TextField(controller: controller, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'कुल राशि (₹)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द')),
          TextButton(onPressed: () {
            final value = double.tryParse(controller.text.trim());
            if (value != null && value.isFinite && value > 0) Navigator.pop(dialogContext, value);
          }, child: const Text('राशि चुनें')),
        ],
      ),
    );
    controller.dispose();
    if (amount == null || !context.mounted) return;
    try {
      await FirebaseFirestore.instance.collection('cateringBookings').doc(id).update({
        'paymentAmount': amount, 'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कोटेशन राशि सेव हुई।')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कोटेशन सेव नहीं हुआ।')));
    }
  }

  CateringBookingsAdminScreen({super.key});

  Future<void> _setPaymentStatus(BuildContext context, String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('cateringBookings').doc(id).update({
        'paymentStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('भुगतान स्थिति अपडेट हुई।')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('भुगतान स्थिति अपडेट नहीं हुई।')));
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('कैटरिंग स्थिति अपडेट हुई।')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थिति अपडेट नहीं हुई। Firestore Rules जाँचें।')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('कैटरिंग अनुरोध', maxLines: 1, overflow: TextOverflow.ellipsis))])),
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
              Icon(Icons.lock_outline_rounded, size: 42, color: AppTheme.adaptiveTextColor(AppTheme.muted)),
              SizedBox(height: 10),
              Text('कैटरिंग अनुरोध लोड नहीं हुए', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              SizedBox(height: 8),
              Text('Firebase त्रुटि: ${snapshot.error}', textAlign: TextAlign.center),
              SizedBox(height: 8),
              Text('एडमिन अकाउंट: ${user?.email ?? 'लॉगिन नहीं'}', textAlign: TextAlign.center),
              SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => CateringBookingsAdminScreen())),
                icon: Icon(Icons.refresh_rounded),
                label: Text('दोबारा जाँचें'),
              ),
            ]),
          ));
        }
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return Center(child: Text('अभी कोई कैटरिंग अनुरोध नहीं है।'));
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => SizedBox(height: 10),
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
                Text(d['customerName'] as String? ?? 'ग्राहक', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                SizedBox(height: 5),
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
                Text('कोटेशन राशि: ${d['paymentAmount'] ?? 'अभी तय नहीं'}'),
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
                    icon: Icon(Icons.map_outlined),
                    label: Text('कार्यक्रम स्थान नक्शे पर खोलें'),
                  ),
                SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(onPressed: () => _setQuote(context, doc.id, d['paymentAmount'] is num ? d['paymentAmount'] as num : null), child: const Text('कोटेशन राशि')), 
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'contacted'), child: Text('संपर्क किया')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'confirmed'), child: Text('बुकिंग पक्की')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'rejected'), child: Text('अस्वीकार')),
                  OutlinedButton(onPressed: () => _setStatus(context, doc.id, 'completed'), child: Text('पूरा हुआ')),
                  OutlinedButton(onPressed: () => _setPaymentStatus(context, doc.id, 'verified'), child: Text('भुगतान सत्यापित')),
                  OutlinedButton(onPressed: () => _setPaymentStatus(context, doc.id, 'rejected'), child: Text('भुगतान अस्वीकार')),
                ]),
              ]),
            ));
          },
        );
      },
    ),
  );
}
