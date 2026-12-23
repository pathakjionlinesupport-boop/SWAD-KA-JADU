import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AdminRestaurantPartnersScreen extends StatelessWidget {
  const AdminRestaurantPartnersScreen({super.key});

  Future<void> _reviewPartner(BuildContext context, String uid, String status) async {
    final note = TextEditingController();
    final confirmed = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(status == 'approved' ? 'पार्टनर मंजूर करें?' : status == 'rejected' ? 'आवेदन अस्वीकार करें?' : 'पार्टनर रोकें?'),
      content: TextField(controller: note, maxLines: 3, decoration: const InputDecoration(labelText: 'जाँच नोट (वैकल्पिक)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('वापस')),
        ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('पुष्टि करें')),
      ],
    ));
    if (confirmed != true) { note.dispose(); return; }
    try {
      await FirebaseFirestore.instance.collection('restaurantPartners').doc(uid).update({
        'status': status, 'reviewNote': note.text.trim(), 'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('पार्टनर स्थिति अपडेट हुई।')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('अपडेट नहीं हुआ: $e')));
    } finally { note.dispose(); }
  }

  Future<void> _reviewProduct(BuildContext context, String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('restaurantProducts').doc(id).update({
        'status': status, 'available': status == 'approved',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('प्रोडक्ट स्थिति अपडेट हुई।')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('अपडेट नहीं हुआ: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(title: const Text('रेस्टोरेंट पार्टनर जाँच'), bottom: const TabBar(tabs: [
        Tab(text: 'पार्टनर आवेदन'), Tab(text: 'प्रोडक्ट जाँच'),
      ])),
      body: TabBarView(children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('restaurantPartners').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('आवेदन सूची नहीं खुली।'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Center(child: Text('अभी कोई पार्टनर आवेदन नहीं है।'));
            return ListView(padding: const EdgeInsets.all(12), children: docs.map((doc) {
              final d=doc.data(); final status=d['status'] as String? ?? 'pending';
              return Card(child: ExpansionTile(
                leading: const Icon(Icons.storefront_rounded, color: AppTheme.emerald),
                title: Text(d['businessName'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${d['city'] ?? ''}, ${d['state'] ?? ''} · $status'),
                children: [
                  ListTile(title: Text('मालिक: ${d['ownerName'] ?? ''}'), subtitle: Text('मोबाइल: ${d['phone'] ?? ''}')),
                  ListTile(title: const Text('पता'), subtitle: Text(d['address'] as String? ?? '')),
                  ListTile(title: const Text('FSSAI नंबर'), subtitle: Text(d['fssaiNumber'] as String? ?? '')),
                  if (status != 'approved') ButtonBar(children: [
                    TextButton(onPressed: () => _reviewPartner(context, doc.id, 'rejected'), child: const Text('अस्वीकार')),
                    ElevatedButton(onPressed: () => _reviewPartner(context, doc.id, 'approved'), child: const Text('मंजूर करें')),
                  ]) else ButtonBar(children: [
                    TextButton(onPressed: () => _reviewPartner(context, doc.id, 'paused'), child: const Text('अस्थायी रोक')),
                  ]),
                ],
              ));
            }).toList());
          },
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('restaurantProducts').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('प्रोडक्ट सूची नहीं खुली।'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Center(child: Text('अभी कोई प्रोडक्ट नहीं है।'));
            return ListView(padding: const EdgeInsets.all(12), children: docs.map((doc) {
              final d=doc.data(); final status=d['status'] as String? ?? 'pending';
              return Card(child: ListTile(
                title: Text(d['name'] as String? ?? ''),
                subtitle: Text('${d['businessName'] ?? ''} · ₹${(d['price'] as num?)?.toStringAsFixed(2) ?? '0.00'} · $status'),
                isThreeLine: true,
                trailing: status == 'approved' ? IconButton(
                  tooltip: 'छिपाएँ', icon: const Icon(Icons.visibility_off_rounded),
                  onPressed: () => _reviewProduct(context, doc.id, 'paused'),
                ) : PopupMenuButton<String>(
                  onSelected: (value) => _reviewProduct(context, doc.id, value),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'approved', child: Text('मंजूर और प्रकाशित करें')),
                    PopupMenuItem(value: 'rejected', child: Text('अस्वीकार करें')),
                  ],
                ),
              ));
            }).toList());
          },
        ),
      ]),
    ),
  );
}
