import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/gemini_matching_service.dart';

class AdminServiceMatchingScreen extends StatelessWidget {
  const AdminServiceMatchingScreen({super.key});

  Future<void> _propose(BuildContext context, String collection, QueryDocumentSnapshot<Map<String, dynamic>> booking, String type) async {
    try {
      final city = (booking.data()['city'] ?? 'Haridwar').toString().toLowerCase();
      final providers = await FirebaseFirestore.instance.collection('serviceProviders')
          .where('status', isEqualTo: 'approved').get();
      String normalizeCity(String value) {
        final normalized = value.trim().toLowerCase();
        return normalized == 'हरिद्वार' ? 'haridwar' : normalized;
      }
      final eligible = providers.docs.where((p) =>
        p.data()['providerType'] == type &&
        normalizeCity((p.data()['city'] ?? '').toString()) == normalizeCity(city)).toList();
      if (!context.mounted) return;
      if (eligible.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('इस शहर और सेवा के लिए कोई मंजूर प्रदाता उपलब्ध नहीं है।')));
        return;
      }
      final selected = await showModalBottomSheet<QueryDocumentSnapshot<Map<String, dynamic>>>(
        context: context, isScrollControlled: true,
        builder: (ctx) => SafeArea(child: ListView(
          shrinkWrap: true, padding: const EdgeInsets.all(16),
          children: [
            const Text('मंजूर प्रदाता चुनें', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            for (final p in eligible) ListTile(
              title: Text((p.data()['name'] ?? '').toString()),
              subtitle: Text((p.data()['serviceArea'] ?? '').toString() + ' • ' + (p.data()['expectedRate'] ?? '').toString()),
              trailing: const Icon(Icons.send_rounded),
              onTap: () => Navigator.pop(ctx, p),
            ),
          ],
        )),
      );
      if (selected == null) return;
      await FirebaseFirestore.instance.collection('serviceMatchProposals').add({
        'bookingCollection': collection, 'bookingId': booking.id,
        'providerId': selected.id, 'providerType': type,
        'customerUid': (booking.data()['uid'] ?? '').toString(),
        'proposalStatus': 'pending_admin_review',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('प्रस्ताव Admin review सूची में भेज दिया गया। कोई बुकिंग अपने-आप confirm नहीं हुई।')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('प्रस्ताव नहीं बन सका: ' + e.toString())));
    }
  }

  Widget _bookings(BuildContext context, String collection, String type) =>
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('बुकिंग नहीं खुलीं: ' + snapshot.error.toString()));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('कोई अनुरोध नहीं है।'));
        return ListView.builder(
          padding: const EdgeInsets.all(12), itemCount: docs.length,
          itemBuilder: (context, i) {
            final d = docs[i]; final data = d.data();
            final actualType = type == 'travel' ? (data['bookingType'] ?? 'vehicle').toString() : 'catering';
            return Card(child: ListTile(
              title: Text(type == 'travel' ? actualType + ' • ' + (data['customerName'] ?? '').toString() : (data['serviceType'] ?? 'Catering').toString()),
              subtitle: Text((data['city'] ?? 'Haridwar').toString() + ' • ' + (data['bookingStatus'] ?? 'pending').toString()),
              isThreeLine: false,
              trailing: IconButton(
                tooltip: 'मंजूर प्रदाता से प्रस्ताव',
                icon: const Icon(Icons.person_search_rounded),
                onPressed: () async {
                try {
                  final count = await GeminiMatchingService.instance.runProviderBatch();
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(count == 0 ? 'कोई नया उपयुक्त AI प्रस्ताव नहीं मिला।' : '$count AI प्रस्ताव Admin समीक्षा में आए।')));
                } catch (error) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('AI मिलान नहीं हो सका: $error')));
                }
              },
              ),
            ));
          },
        );
      },
    );

  Widget _proposals(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('serviceMatchProposals').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text('प्रस्ताव नहीं खुल सके: ' + snapshot.error.toString()));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final docs = snapshot.data!.docs;
      if (docs.isEmpty) return const Center(child: Text('अभी कोई प्रस्ताव नहीं है।'));
      return ListView.builder(padding: const EdgeInsets.all(12), itemCount: docs.length, itemBuilder: (context, i) {
        final d = docs[i], data = d.data();
        final status = (data['proposalStatus'] ?? '').toString();
        return Card(child: ListTile(
          title: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance.collection('serviceProviders').doc((data['providerId'] ?? '').toString()).get(),
            builder: (context, providerSnap) {
              final provider = providerSnap.data?.data() ?? {};
              return Text((provider['name'] ?? 'AI चयनित प्रदाता').toString());
            },
          ),
          subtitle: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance.collection('serviceProviders').doc((data['providerId'] ?? '').toString()).get(),
            builder: (context, providerSnap) {
              final provider = providerSnap.data?.data() ?? {};
              return Text('बुकिंग: ' + (data['bookingId'] ?? '').toString() + ' • ' + (provider['serviceArea'] ?? '').toString() + ' • ' + (provider['expectedRate'] ?? '').toString() + ' • ' + status);
            },
          ),
          trailing: status == 'pending_admin_review' ? PopupMenuButton<String>(
            onSelected: (v) => d.reference.update({'proposalStatus': v, 'updatedAt': FieldValue.serverTimestamp()}),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'approved', child: Text('प्रस्ताव मंजूर')),
              PopupMenuItem(value: 'rejected', child: Text('प्रस्ताव अस्वीकार')),
            ],
          ) : Text(status),
        ));
      });
    },
  );

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(title: const Text('गाड़ी / कमरा / Catering Match'), bottom: const TabBar(tabs: [
        Tab(text: 'यात्रा अनुरोध'), Tab(text: 'Catering अनुरोध'), Tab(text: 'Admin प्रस्ताव'),
      ])),
      body: TabBarView(children: [
        _bookings(context, 'haridwarTravelBookings', 'travel'),
        _bookings(context, 'cateringBookings', 'catering'),
        _proposals(context),
      ]),
    ),
  );
}
