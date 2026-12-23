import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ServiceProviderJobsScreen extends StatelessWidget {
  const ServiceProviderJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('मेरे असाइन किए गए काम')),
      body: uid == null ? const Center(child: Text('पहले लॉगिन करें।'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('specialServiceBookings')
                  .where('workerUid', isEqualTo: uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('काम की सूची लोड नहीं हुई।'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final x = a.data()['createdAt'], y = b.data()['createdAt'];
                    return (y is Timestamp ? y.millisecondsSinceEpoch : 0)
                        .compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0);
                  });
                if (docs.isEmpty) return const Center(child: Padding(
                  padding: EdgeInsets.all(24), child: Text('अभी आपके नाम कोई काम असाइन नहीं हुआ है।')));
                return ListView.builder(
                  padding: const EdgeInsets.all(12), itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index], data = doc.data();
                    final status = (data['bookingStatus'] ?? 'pending').toString();
                    final confirmed = data['workerConfirmed'] == true;
                    return Card(child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${data['serviceCategory'] ?? ''} • ${data['workType'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                        const SizedBox(height: 6),
                        Text('ग्राहक: ${data['customerName'] ?? ''}'),
                        Text('मोबाइल: ${data['customerPhone'] ?? ''}'),
                        Text('काम: ${data['description'] ?? ''}'),
                        Text('स्थान: ${data['serviceAddress'] ?? ''}'),
                        Text('स्थिति: $status'),
                        Text('ग्राहक की पुष्टि: ${data['customerConfirmed'] == true ? 'हाँ' : 'बाकी'}'),
                        Text('आपकी पुष्टि: ${confirmed ? 'हाँ' : 'बाकी'}'),
                        const SizedBox(height: 8),
                        if (status == 'confirmed' && !confirmed)
                          FilledButton.icon(
                            onPressed: () async {
                              try {
                                await FirebaseFirestore.instance.collection('specialServiceBookings')
                                    .doc(doc.id).update({
                                  'workerConfirmed': true, 'updatedAt': FieldValue.serverTimestamp(),
                                });
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('आपकी काम-पूर्ण पुष्टि दर्ज हो गई। एडमिन अंतिम हिसाब जाँचेगा।')));
                              } catch (_) {
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('पुष्टि दर्ज नहीं हुई। कृपया बाद में प्रयास करें।')));
                              }
                            },
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('काम पूरा होने की पुष्टि करें'))
                        else if (confirmed)
                          const Text('आपकी पुष्टि दर्ज है। एडमिन अंतिम जाँच करेगा।'),
                      ]),
                    ));
                  },
                );
              },
            ),
    );
  }
}
