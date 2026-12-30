import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/intelligent_diary_service.dart';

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
        'requestedBy': user.uid, 'status': 'queued', 'createdAt': FieldValue.serverTimestamp(),
        'scope': ['central', 'punjab'], 'domains': ['pib.gov.in', 'india.gov.in', 'upsc.gov.in', 'ibps.in'],
      });
      await IntelligentDiaryService.instance.record(
        action: 'Government schemes update requested', how: 'Manual Setting → governmentSchemeRequests queue',
        why: 'नए सरकारी स्कीम और नौकरी रिकॉर्ड लाने का अनुरोध',
        result: 'Request queue में दर्ज हुई; Worker अगले run में उठाएगा।',
        status: 'success', workDone: 1, workRemaining: 1);
      setState(() => status = 'माँग queue में दर्ज है। Worker इसे अगले run में उठाएगा। Draft मुख्य Admin Draft Box में दिखाई देगा।');
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Government schemes request failed', how: 'Manual Setting → governmentSchemeRequests queue',
        why: 'नए सरकारी स्कीम और नौकरी रिकॉर्ड माँगना', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1); } catch (_) {}
      setState(() => status = 'माँग दर्ज नहीं हुई: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('सरकारी स्कीम / नौकरी अपडेट')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      FilledButton.icon(onPressed: busy ? null : request, icon: const Icon(Icons.sync), label: const Text('सरकारी स्कीम और नौकरी अपडेट करो')),
      const SizedBox(height: 12),
      const Text('सभी सरकारी स्कीम और नौकरी Draft मुख्य Admin Draft Box में आएँगे। हर Draft पर Accept, Reject और Another Option उपलब्ध रहेगा।'),
      if (status.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(status)),
      const SizedBox(height: 12),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('governmentSchemeRequests').orderBy('createdAt', descending: true).limit(6).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('माँग की स्थिति पढ़ने में त्रुटि: ${snapshot.error}');
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: snapshot.data!.docs.map((doc) {
            final data = doc.data();
            final errors = (data['sourceErrors'] as List?) ?? [];
            return Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('माँग की स्थिति: ${data['status'] ?? 'queued'}'),
              Text('Draft: ${data['draftCount'] ?? 0} · स्कीम: ${data['schemeDraftCount'] ?? 0} · नौकरी: ${data['jobDraftCount'] ?? 0}'),
              ...errors.map((error) => Text('स्रोत समस्या: ${error['domain'] ?? ''} — ${error['error'] ?? ''}', style: const TextStyle(color: Colors.red))),
            ])));
          }).toList());
        },
      ),
    ]),
  );
}
