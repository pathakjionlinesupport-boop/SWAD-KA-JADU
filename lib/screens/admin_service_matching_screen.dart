import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/gemini_matching_service.dart';
import '../services/intelligent_diary_service.dart';
import '../services/trash_action_coordinator.dart';
import '../services/platform_record_metadata.dart';

class AdminServiceMatchingScreen extends StatelessWidget {
  const AdminServiceMatchingScreen({super.key, this.embedded = false});
  final bool embedded;

  Future<void> _decideProposal(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> proposal,
    String decision,
  ) async {
    try {
      final data = proposal.data();
      if (decision == 'rejected') {
        final moved = await TrashActionCoordinator.move(
          context: context,
          collection: 'serviceMatchProposals',
          id: proposal.id,
          displayName: 'Provider matching proposal ${proposal.id}',
        );
        if (!moved) return;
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
        if ((provider['countryCode'] ?? '') != (booking['countryCode'] ?? '') ||
            (provider['city'] ?? '').toString().toLowerCase() != (booking['city'] ?? '').toString().toLowerCase()) {
          throw Exception('प्रदाता और ग्राहक की country/city समान नहीं है।');
        }
        final phone = (provider['phone'] ?? '').toString();
        if (!PlatformRecordMetadata.isValidPhone(phone, (booking['countryCode'] ?? 'IN').toString())) {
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
      await IntelligentDiaryService.instance.record(
        action: decision == 'approved' ? 'Admin approved provider matching proposal' : 'Admin rejected provider matching proposal',
        how: 'Manual decision in Smart Draft Box / provider proposal review',
        why: 'AI provider proposal का अंतिम Admin निर्णय',
        result: decision == 'approved' ? 'मंजूरी के बाद provider booking से जोड़ा गया।' : 'प्रस्ताव अस्वीकार करके मौजूदा प्रक्रिया के अनुसार हटाया गया।',
        status: 'success', safeDetails: {'proposalId': proposal.id, 'decision': decision});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(decision == 'approved'
              ? 'Admin की मंजूरी के बाद प्रदाता बुकिंग से जोड़ दिया गया।'
              : 'AI प्रस्ताव अस्वीकार करके स्थायी रूप से हटा दिया गया।'),
        ));
      }
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Provider proposal decision failed', how: 'Smart Draft Box → provider proposal review',
        why: 'AI provider proposal पर Admin निर्णय', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1, safeDetails: {'proposalId': proposal.id, 'decision': decision}); } catch (_) {}
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('निर्णय लागू नहीं हुआ: $error')));
      }
    }
  }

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
  Widget build(BuildContext context) => Scaffold(
    appBar: embedded ? null : AppBar(
      title: Row(children: [
        BrandEmblem(size: 30),
        const SizedBox(width: 9),
        const Expanded(child: Text('गाड़ी / कमरा / Catering प्रस्ताव', maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
      actions: [
        IconButton(
          tooltip: 'Admin के button से AI matching चलाएँ',
          icon: const Icon(Icons.auto_awesome_rounded),
          onPressed: () async {
            try {
              final count = await GeminiMatchingService.instance.runProviderBatch(force: true);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(count == 0 ? 'कोई नया उपयुक्त प्रस्ताव नहीं मिला।' : '$count प्रस्ताव Admin समीक्षा में आए।'),
              ));
            } catch (error) {
              try { await IntelligentDiaryService.instance.record(
                action: 'Manual provider matching failed', how: 'Smart Draft Box → run provider batch',
                why: 'Pending vehicle/room/catering bookings के लिए matching', result: error.toString(),
                status: 'failed', workDone: 0, workRemaining: 1); } catch (_) {}
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('AI matching नहीं हो सकी: $error')),
              );
            }
          },
        ),
      ],
    ),
    body: Column(children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Text('बुकिंग और ग्राहक स्थिति केवल “सभी ऑर्डर और बुकिंग” में रखें। यहाँ केवल AI प्रस्तावों की Admin समीक्षा होगी।'),
      ),
      Expanded(child: _proposals(context)),
    ]),
  );
}
