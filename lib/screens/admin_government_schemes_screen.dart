import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminGovernmentSchemesScreen extends StatefulWidget {
  const AdminGovernmentSchemesScreen({super.key});
  @override
  State<AdminGovernmentSchemesScreen> createState() => _AdminGovernmentSchemesScreenState();
}

class _AdminGovernmentSchemesScreenState extends State<AdminGovernmentSchemesScreen> {
  final db = FirebaseFirestore.instance;
  bool busy = false;
  String status = '';

  Future<void> request() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || !user.emailVerified) throw Exception('Admin सत्यापन उपलब्ध नहीं।');
      await db.collection('governmentSchemeRequests').add({
        'requestedBy': user.uid,
        'status': 'queued',
        'createdAt': FieldValue.serverTimestamp(),
        'scope': ['central', 'punjab'],
        'domains': ['myscheme.gov.in', 'pib.gov.in', 'punjab.gov.in', 'india.gov.in'],
      });
      setState(() => status = 'माँग Firestore में दर्ज है। GitHub Actions worker 15 मिनट तक ले सकता है।');
    } catch (error) {
      setState(() => status = 'माँग दर्ज नहीं हुई: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> approve(QueryDocumentSnapshot<Map<String, dynamic>> draft) async {
    final data = draft.data();
    final deadline = data['deadline'] is Timestamp ? (data['deadline'] as Timestamp).toDate() : null;
    await db.collection('governmentSchemes').doc(draft.id).set({
      ...data,
      'status': 'approved',
      'approvedAt': FieldValue.serverTimestamp(),
      'deleteAfter': deadline == null ? null : Timestamp.fromDate(deadline.add(const Duration(days: 7))),
    });
    await draft.reference.delete();
  }

  Future<void> remove(DocumentReference<Map<String, dynamic>> ref) => ref.delete();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('सरकारी स्कीम Draft Box')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: busy ? null : request,
            icon: const Icon(Icons.sync),
            label: const Text('सरकारी स्कीम अपडेट करो'),
          ),
          const Text('Draft आने में 15 मिनट तक लग सकते हैं। Gemini API Key केवल GitHub Secret में रहती है।'),
          if (status.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(status)),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('governmentSchemeRequests').orderBy('createdAt', descending: true).limit(4).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: snapshot.data!.docs.map((doc) {
                  final data = doc.data();
                  final errors = (data['sourceErrors'] as List?) ?? [];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('वेबसाइट जाँच: ${data['status'] ?? 'queued'}'),
                          if (errors.isEmpty && data['status'] == 'completed')
                            const Text('सभी चार वेबसाइटों से कोई connection error दर्ज नहीं हुआ।'),
                          ...errors.map((error) => Text(
                            'उपलब्ध नहीं: ${error['domain'] ?? ''} — ${error['error'] ?? ''}',
                            style: const TextStyle(color: Colors.red),
                          )),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('governmentSchemeDrafts').orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Text('Draft पढ़ने में त्रुटि: ${snapshot.error}');
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snapshot.data!.docs;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Draft Box: ${docs.length} रिकॉर्ड', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ...docs.map((doc) {
                    final data = doc.data();
                    final job = data['type'] == 'job';
                    final source = (data['sourceUrl'] ?? '').toString();
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((data['name'] ?? 'नाम उपलब्ध नहीं').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(job ? 'सरकारी नौकरी' : 'सरकारी योजना • ${data['category'] ?? ''}'),
                            Text((data['benefit'] ?? data['department'] ?? '').toString()),
                            if (job) Text('पद: ${data['posts'] ?? ''} • पढ़ाई: ${data['education'] ?? ''} • उम्र: ${data['age'] ?? ''} • फीस: ${data['fee'] ?? ''}'),
                            Text('स्रोत: $source'),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: source.isEmpty ? null : () => launchUrl(Uri.parse(source), mode: LaunchMode.externalApplication),
                                  child: const Text('सरकारी स्रोत खोलें'),
                                ),
                                FilledButton(onPressed: () => approve(doc), child: const Text('मंज़ूर')),
                                TextButton(onPressed: () => remove(doc.reference), child: const Text('हटाओ')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
