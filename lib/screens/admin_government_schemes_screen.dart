import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/intelligent_diary_service.dart';

class AdminGovernmentSchemesScreen extends StatefulWidget {
  const AdminGovernmentSchemesScreen({super.key, this.embedded = false});
  final bool embedded;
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
        action: 'Government schemes update requested', how: 'Smart Draft Box → पहला टैब → governmentSchemeRequests queue',
        why: 'नए सरकारी स्कीम और नौकरी रिकॉर्ड लाने का अनुरोध',
        result: 'Request queue में दर्ज हुई; Worker अगले run में उठाएगा।',
        status: 'success', workDone: 1, workRemaining: 1);
      if (mounted) setState(() => status = 'माँग queue में दर्ज है। Worker इसे अगले run में उठाएगा। Draft इसी टैब में जाँच के लिए आएगा।');
    } catch (error) {
      try { await IntelligentDiaryService.instance.record(
        action: 'Government schemes request failed', how: 'Smart Draft Box → पहला टैब → governmentSchemeRequests queue',
        why: 'नए सरकारी स्कीम और नौकरी रिकॉर्ड माँगना', result: error.toString(), status: 'failed',
        workDone: 0, workRemaining: 1); } catch (_) {}
      if (mounted) setState(() => status = 'माँग दर्ज नहीं हुई: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _content() => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('सरकारी स्कीम / नौकरी अपडेट', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 8),
        const Text('Request भेजें। Worker से आने वाले स्कीम और नौकरी Draft इसी पहले टैब में Accept / Reject के लिए दिखेंगे।'),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: busy ? null : request,
          icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.sync),
          label: const Text('सरकारी स्कीम और नौकरी अपडेट करो'),
        )),
        if (status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(status)),
        const Divider(height: 22),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('governmentSchemeRequests').orderBy('createdAt', descending: true).limit(6).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text('माँग की स्थिति पढ़ने में त्रुटि: ${snapshot.error}');
            if (!snapshot.hasData) return const LinearProgressIndicator();
            if (snapshot.data!.docs.isEmpty) return const Text('अभी कोई Request दर्ज नहीं है।');
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: snapshot.data!.docs.map((doc) {
              final data = doc.data();
              final errors = (data['sourceErrors'] as List?) ?? [];
              return Padding(padding: const EdgeInsets.only(bottom: 8), child: DecoratedBox(
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
                child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('माँग की स्थिति: ${data['status'] ?? 'queued'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('Draft: ${data['draftCount'] ?? 0} · स्कीम: ${data['schemeDraftCount'] ?? 0} · नौकरी: ${data['jobDraftCount'] ?? 0}'),
                  ...errors.map((error) => Text('स्रोत समस्या: ${error['domain'] ?? ''} — ${error['error'] ?? ''}', style: const TextStyle(color: Colors.red))),
                ])),
              ));
            }).toList());
          },
        ),
      ],
    )),
  );

  @override
  Widget build(BuildContext context) => widget.embedded
      ? _content()
      : Scaffold(appBar: AppBar(title: const Text('सरकारी स्कीम / नौकरी अपडेट')),
          body: ListView(padding: const EdgeInsets.all(16), children: [_content()]));
}
