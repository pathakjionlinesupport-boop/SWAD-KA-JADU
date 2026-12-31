import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/trash_action_coordinator.dart';

class AdminPublishedSchemesScreen extends StatelessWidget {
  const AdminPublishedSchemesScreen({super.key});

  Future<void> _edit(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data();
    final title = TextEditingController(text: (data['title'] ?? data['name'] ?? '').toString());
    final summary = TextEditingController(text: (data['summary'] ?? '').toString());
    final description = TextEditingController(text: (data['description'] ?? '').toString());
    final source = TextEditingController(text: (data['sourceUrl'] ?? data['url'] ?? '').toString());
    final deadline = TextEditingController(text: (data['deadline'] ?? '').toString());
    final result = await showDialog<Map<String,String>>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('सरकारी स्कीम बदलें'),
      content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, maxLength: 150, decoration: const InputDecoration(labelText: 'शीर्षक')),
        TextField(controller: summary, maxLength: 4000, maxLines: 3, decoration: const InputDecoration(labelText: 'सारांश')),
        TextField(controller: description, maxLength: 4000, maxLines: 4, decoration: const InputDecoration(labelText: 'विवरण')),
        TextField(controller: source, maxLength: 1000, decoration: const InputDecoration(labelText: 'आधिकारिक URL')),
        TextField(controller: deadline, maxLength: 40, decoration: const InputDecoration(labelText: 'अंतिम तिथि')),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(ctx, {
          'title':title.text.trim(),'summary':summary.text.trim(),'description':description.text.trim(),
          'sourceUrl':source.text.trim(),'deadline':deadline.text.trim(),
        }), child: const Text('सेव')),
      ],
    ));
    title.dispose(); summary.dispose(); description.dispose(); source.dispose(); deadline.dispose();
    if (result == null) return;
    try {
      await doc.reference.update({...result, 'updatedAt': FieldValue.serverTimestamp()});
      final check = await doc.reference.get();
      if (check.data()?['title'] != result['title']) throw StateError('दोबारा पढ़कर सत्यापन विफल।');
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('सरकारी स्कीम सेव हुई।')));
    } catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्कीम नहीं बदली: $e'))); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('प्रकाशित सरकारी स्कीम')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('governmentSchemes').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('स्कीम सूची नहीं मिली: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty) return const Center(child: Text('अभी कोई प्रकाशित स्कीम नहीं है।'));
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context,index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data();
            final visible = data['status'] == 'approved';
            final title = (data['title'] ?? data['name'] ?? 'बिना शीर्षक स्कीम').toString();
            return Card(child: ListTile(
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${data['status'] ?? 'draft'} · ID: ${doc.id}'),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (choice) async {
                  if (choice == 'edit') await _edit(context, doc);
                  if (choice == 'delete') await TrashActionCoordinator.move(context: context, collection: 'governmentSchemes', id: doc.id, displayName: title);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('बदलें')),
                  PopupMenuItem(value: 'delete', child: Text('कूड़ादान में भेजें')),
                ],
              ),
              leading: Switch(value: visible, onChanged: (value) async {
                try {
                  await doc.reference.update({'status': value ? 'approved' : 'hidden', 'updatedAt': FieldValue.serverTimestamp()});
                  final check = await doc.reference.get();
                  if (check.data()?['status'] != (value ? 'approved' : 'hidden')) throw StateError('स्थिति सत्यापित नहीं हुई।');
                } catch (e) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थिति नहीं बदली: $e')));
                }
              }),
            ));
          },
        );
      },
    ),
  );
}
