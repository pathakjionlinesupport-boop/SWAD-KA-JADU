import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/intelligent_diary_service.dart';

class AdminProviderApprovalScreen extends StatelessWidget {
  const AdminProviderApprovalScreen({super.key, this.initialTabIndex = 0});
  final int initialTabIndex;

  Future<void> _setStatus(BuildContext context, String collection, String id, String status) async {
    final update = <String, dynamic>{'status': status, 'updatedAt': FieldValue.serverTimestamp()};
    if (collection == 'restaurantProducts') update['available'] = status == 'approved';
    if (collection == 'serviceProviders') update['adminNotes'] = '';
    if (collection == 'serviceWorkers') {
      update['adminNotes'] = '';
      update['performanceRecord'] = status == 'approved' ? 'reliable' : 'new';
    }
    if (collection == 'restaurantPartners') update['reviewNote'] = '';
    try {
      await FirebaseFirestore.instance.collection(collection).doc(id).update(update);
      await IntelligentDiaryService.instance.record(
        action: 'Provider / product approval status changed', how: 'Manual Setting → approval review',
        why: 'आवेदन की Admin जाँच और स्थिति तय करना', result: '${collection}: ${status}',
        status: 'success', safeDetails: {'collection': collection, 'recordId': id, 'status': status});
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('स्थिति अपडेट हो गई।')));
    } catch (e) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Provider / product approval failed', how: 'Manual Setting → approval review',
        why: 'आवेदन की Admin स्थिति बदलना', result: e.toString(), status: 'failed',
        workDone: 0, workRemaining: 1, safeDetails: {'collection': collection, 'recordId': id, 'status': status}); } catch (_) {}
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('अपडेट नहीं हुआ: ' + e.toString())));
    }
  }

  Widget _list(BuildContext context, String collection, String titleField, String subtitleField) =>
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('रिकॉर्ड नहीं खुल सके: ' + snapshot.error.toString()));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('अभी कोई आवेदन नहीं है।'));
        return ListView.builder(
          padding: const EdgeInsets.all(12), itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index]; final data = doc.data();
            final status = (data['status'] ?? 'pending').toString();
            final title = (data[titleField] ?? data['businessName'] ?? data['customerName'] ?? data['name'] ?? 'आवेदन').toString();
            final subtitle = (data[subtitleField] ?? data['city'] ?? data['category'] ?? '').toString();
            return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              if (subtitle.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle)),
              const SizedBox(height: 5),
              Text('स्थिति: ' + status, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 4, children: [
                for (final entry in const {'pending':'लंबित','approved':'मंजूर','rejected':'अस्वीकृत','paused':'रोकें'}.entries)
                  OutlinedButton(
                    onPressed: () => _setStatus(context, collection, doc.id, entry.key),
                    child: Text(entry.value),
                  ),
              ]),
            ])));
          },
        );
      },
    );

  @override
  Widget build(BuildContext context) => DefaultTabController(
    initialIndex: initialTabIndex.clamp(0, 4).toInt(),
    length: 5,
    child: Scaffold(
      appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('Provider और Product मंजूरी', maxLines: 1, overflow: TextOverflow.ellipsis))])),
      body: Column(children: [
        const TabBar(isScrollable: true, tabs: [
          Tab(text: 'Worker'), Tab(text: 'Restaurant Partner'), Tab(text: 'Products'), Tab(text: 'Vehicle / Room / Catering'), Tab(text: 'Marriage Profiles'),
        ]),
        Expanded(child: TabBarView(children: [
          _list(context, 'serviceWorkers', 'customerName', 'category'),
          _list(context, 'restaurantPartners', 'businessName', 'city'),
          _list(context, 'restaurantProducts', 'name', 'businessName'),
          _list(context, 'serviceProviders', 'name', 'providerType'),
          _list(context, 'marriageProfiles', 'name', 'profileType'),
        ])),
      ]),
    ),
  );
}
