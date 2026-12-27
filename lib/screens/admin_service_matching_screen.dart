import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/gemini_matching_service.dart';

class AdminServiceMatchingScreen extends StatelessWidget {
  const AdminServiceMatchingScreen({super.key});

  Future<void> _decideProposal(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> proposal,
    String decision,
  ) async {
    try {
      final data = proposal.data();
      if (decision == 'rejected') {
        await proposal.reference.update({
          'proposalStatus': 'rejected',
          'adminDecisionNote': 'Admin ने प्रस्ताव अस्वीकार किया।',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final db = FirebaseFirestore.instance;
        final providerRef = db.collection('serviceProviders').doc((data['providerId'] ?? '').toString());
        final bookingRef = db.collection((data['bookingCollection'] ?? '').toString()).doc((data['bookingId'] ?? '').toString());
        final providerSnap = await providerRef.get();
        final bookingSnap = await bookingRef.get();
        if (!providerSnap.exists || !bookingSnap.exists) {
          throw Exception('प्रदाता या बुकिंग रिकॉर्ड उपलब्ध नहीं है।');
        }
        final provider = providerSnap.data() ?? <String, dynamic>{};
        final booking = bookingSnap.data() ?? <String, dynamic>{};
        if (provider['status'] != 'approved' || provider['providerType'] != data['providerType']) {
          throw Exception('यह प्रदाता अब मंजूर स्थिति में नहीं है।');
        }
        if (booking['bookingStatus'] != 'pending') {
          throw Exception('बुकिंग अब लंबित नहीं है; पहले उसकी वर्तमान स्थिति जाँचें।');
        }
        final phone = (provider['phone'] ?? '').toString();
        if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone)) {
          throw Exception('प्रदाता का मोबाइल नंबर सत्यापित नहीं है।');
        }
        final batch = db.batch();
        batch.update(bookingRef, {
          'bookingStatus': 'confirmed',
          'assignedProviderId': providerRef.id,
          'assignedProviderName': (provider['name'] ?? '').toString(),
          'assignedProviderPhone': phone,
          'assignedProviderRate': (provider['expectedRate'] ?? '').toString(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        batch.update(proposal.reference, {
          'proposalStatus': 'approved',
          'adminDecisionNote': 'Admin ने प्रदाता मिलान और बुकिंग की पुष्टि की।',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        await batch.commit();
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(decision == 'approved'
              ? 'Admin की मंजूरी के बाद प्रदाता बुकिंग से जोड़ दिया गया।'
              : 'AI प्रस्ताव अस्वीकार कर दिया गया।'),
        ));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('निर्णय लागू नहीं हुआ: $error')));
      }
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
              return Text('बुकिंग: ' + (data['bookingId'] ?? '').toString() + ' • ' + (provider['serviceArea'] ?? '').toString() + ' • ' + (provider['phone'] ?? '').toString() + ' • ' + (provider['expectedRate'] ?? '').toString() + '\nAI: ' + (data['aiReason'] ?? '').toString() + ' • भरोसा: ' + (data['confidence'] ?? '').toString() + ' • ' + status);
            },
          ),
          trailing: status == 'pending_admin_review' ? PopupMenuButton<String>(
            onSelected: (v) => _decideProposal(context, d, v),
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
      appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), const Expanded(child: Text('गाड़ी / कमरा / Catering Match', maxLines: 1, overflow: TextOverflow.ellipsis))]), bottom: const TabBar(tabs: [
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
