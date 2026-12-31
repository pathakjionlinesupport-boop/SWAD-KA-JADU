import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/admin_draft_store.dart';
import '../services/firestore_trash_service.dart';

class AdminTrashScreen extends StatefulWidget {
  const AdminTrashScreen({super.key});
  @override
  State<AdminTrashScreen> createState() => _AdminTrashScreenState();
}

class _AdminTrashScreenState extends State<AdminTrashScreen> {
  late Future<List<AdminTrashEntry>> _local = AdminDraftStore.instance.trashEntries();
  bool _busy = false;

  Future<void> _restoreLocal(String id) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await AdminDraftStore.instance.restore(id);
      setState(() => _local = AdminDraftStore.instance.trashEntries());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Draft वापस Draft Box में आ गया।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restore नहीं हुआ: $e')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _restoreCloud(String id) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await FirestoreTrashService.instance.restore(id);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('रिकॉर्ड मूल ID पर Restore हुआ।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restore नहीं हुआ: $e')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  String _date(dynamic value) {
    final date = value is Timestamp ? value.toDate().toLocal() : null;
    if (date == null) return 'तारीख उपलब्ध नहीं';
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('कूड़ादान और Restore')),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      const Card(child: Padding(padding: EdgeInsets.all(14), child: Text(
        'आम Draft और चुने हुए Admin records 30 दिन तक यहाँ से Restore किए जा सकते हैं। 30 दिन बाद Firestore TTL अपने-आप Trash snapshot मिटाएगा। Orders, payment proofs, customer records और Intelligent Diary Trash में नहीं भेजे जा सकते।',
        style: TextStyle(fontWeight: FontWeight.w700),
      ))),
      const Padding(padding: EdgeInsets.fromLTRB(6, 12, 6, 6), child: Text('स्थानीय Draft', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
      FutureBuilder<List<AdminTrashEntry>>(
        future: _local,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('Local Trash नहीं पढ़ा गया: ${snapshot.error}');
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.isEmpty) return const ListTile(title: Text('कोई स्थानीय Draft Trash में नहीं है।'));
          return Column(children: snapshot.data!.map((entry) => Card(child: ListTile(
            title: Text(entry.draft.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('Draft ID: ${entry.id}\nसमाप्ति: ${_date(Timestamp.fromDate(entry.expiresAt))}'),
            trailing: TextButton(onPressed: _busy ? null : () => _restoreLocal(entry.id), child: const Text('Restore')),
          ))).toList());
        },
      ),
      const Padding(padding: EdgeInsets.fromLTRB(6, 16, 6, 6), child: Text('Firestore रिकॉर्ड', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirestoreTrashService.instance.watchTrash(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('Firestore Trash नहीं पढ़ा गया: ${snapshot.error}');
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return const ListTile(title: Text('कोई Firestore रिकॉर्ड Trash में नहीं है।'));
          return Column(children: snapshot.data!.docs.map((doc) {
            final data = doc.data();
            final payload = data['snapshot'] is Map ? Map<String, dynamic>.from(data['snapshot'] as Map) : <String, dynamic>{};
            final title = (payload['title'] ?? payload['name'] ?? payload['serviceType'] ?? payload['proposalStatus'] ?? doc.id).toString();
            return Card(child: ListTile(
              title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('स्रोत: ${data['sourceCollection']}\nID: ${data['sourceId']}\nजुड़े रिकॉर्ड: ${data['linkedRecordCount'] ?? '—'}\nसमाप्ति: ${_date(data['expiresAt'])}'),
              isThreeLine: true,
              trailing: TextButton(onPressed: _busy ? null : () => _restoreCloud(doc.id), child: const Text('Restore')),
            ));
          }).toList());
        },
      ),
      const SizedBox(height: 18),
      const Text('इस स्क्रीन पर permanent delete का बटन नहीं है। 30 दिन की server-side TTL configuration Firebase deploy होने के बाद सक्रिय होगी।', style: TextStyle(fontSize: 12)),
    ]),
  );
}
