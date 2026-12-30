import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/service_brand_poster.dart';
import '../utils/service_localization.dart';

class ServiceProviderJobsScreen extends StatelessWidget {
  const ServiceProviderJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'मेरे असाइन किए गए काम')), actions: const [CustomerChatAction()]),
      body: uid == null ? Center(child: Text(serviceText(context, 'पहले लॉगिन करें।')))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('specialServiceBookings')
                  .where('workerUid', isEqualTo: uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text(serviceText(context, 'काम की सूची लोड नहीं हुई।')));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final x = a.data()['createdAt'], y = b.data()['createdAt'];
                    return (y is Timestamp ? y.millisecondsSinceEpoch : 0)
                        .compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0);
                  });
                if (docs.isEmpty) return Center(child: Padding(
                  padding: const EdgeInsets.all(24), child: Text(serviceText(context, 'अभी आपके नाम कोई काम असाइन नहीं हुआ है।'))));
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24), itemCount: docs.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) return Column(children: [const ServiceBrandPoster(brand: 'rozgar'), const RozgarJobPosterSlider(), _jobsHeader(context, docs.length)]);
                    final doc = docs[index - 1], data = doc.data();
                    final status = (data['bookingStatus'] ?? 'pending').toString();
                    final confirmed = data['workerConfirmed'] == true;
                    final dark = Theme.of(context).brightness == Brightness.dark;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF14211B) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: dark ? const Color(0xFF526B5A) : const Color(0xFFE2D4B5)),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .16 : .045), blurRadius: 14, offset: const Offset(0, 5))],
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${data['serviceCategory'] ?? ''} • ${data['workType'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                        const SizedBox(height: 6),
                        Text(serviceText(context, 'ग्राहक: ') + (data['customerName'] ?? '').toString()),
                        Text(serviceText(context, 'मोबाइल: ') + (data['customerPhone'] ?? '').toString()),
                        Text(serviceText(context, 'काम: ') + (data['description'] ?? '').toString()),
                        Text(serviceText(context, 'स्थान: ') + (data['serviceAddress'] ?? '').toString()),
                        Container(
                          margin: const EdgeInsets.only(top: 8, bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            color: status == 'confirmed' ? const Color(0xFF1B7A50).withOpacity(.13) : const Color(0xFFD69A25).withOpacity(.14),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(serviceText(context, 'स्थिति: ') + status, style: TextStyle(fontWeight: FontWeight.w800, color: status == 'confirmed' ? const Color(0xFF299765) : const Color(0xFFC18A20))),
                        ),
                        Text(serviceText(context, 'ग्राहक की पुष्टि: ') + serviceText(context, data['customerConfirmed'] == true ? 'हाँ' : 'बाकी')),
                        Text(serviceText(context, 'आपकी पुष्टि: ') + serviceText(context, confirmed ? 'हाँ' : 'बाकी')),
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
                                  SnackBar(content: Text(serviceText(context, 'आपकी काम-पूर्ण पुष्टि दर्ज हो गई। एडमिन अंतिम हिसाब जाँचेगा।'))));
                              } catch (_) {
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(serviceText(context, 'पुष्टि दर्ज नहीं हुई। कृपया बाद में प्रयास करें।'))));
                              }
                            },
                            icon: const Icon(Icons.check_circle_outline),
                            label: Text(serviceText(context, 'काम पूरा होने की पुष्टि करें')))
                        else if (confirmed)
                          Text(serviceText(context, 'आपकी पुष्टि दर्ज है। एडमिन अंतिम जाँच करेगा।')),
                      ]),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _jobsHeader(BuildContext context, int count) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: dark ? const [Color(0xFF164B37), Color(0xFF10291F)] : const [Color(0xFF0B4935), Color(0xFF167454)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE6C46A), width: 1.2),
      ),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFFFD978).withOpacity(.18), borderRadius: BorderRadius.circular(15)),
          child: const Icon(Icons.assignment_turned_in_rounded, color: Color(0xFFFFD978), size: 27)),
        const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(serviceText(context, 'आपको सौंपे गए काम'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(serviceText(context, 'यहाँ केवल वही काम दिखेंगे जो एडमिन ने आपके नाम दिए हैं।'), style: const TextStyle(color: Color(0xFFE7F2EB), fontSize: 11, height: 1.4)),
          const SizedBox(height: 7),
          Text('$count ${serviceText(context, 'काम उपलब्ध')}', style: const TextStyle(color: Color(0xFFFFD978), fontSize: 11, fontWeight: FontWeight.w800)),
        ])),
      ]),
    );
  }
}
