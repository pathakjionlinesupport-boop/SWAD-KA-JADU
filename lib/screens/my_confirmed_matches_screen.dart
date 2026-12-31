import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../widgets/service_brand_poster.dart';

class MyConfirmedMatchesScreen extends StatelessWidget {
  const MyConfirmedMatchesScreen({super.key});

  String _date(dynamic value, bool hi) {
    if (value is! Timestamp) return '';
    final d = value.toDate().toLocal();
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return hi ? 'पक्की हुई: $day/$month/${d.year}' : 'Confirmed: $day/$month/${d.year}';
  }

  List<Widget> _profileLines(Map<String, dynamic> p, bool hi) {
    const labels = {
      'profileType': ['परिचय', 'Profile'],
      'age': ['आयु', 'Age'],
      'education': ['शिक्षा', 'Education'],
      'profession': ['पेशा', 'Profession'],
      'city': ['शहर', 'City'],
      'about': ['परिचय विवरण', 'About'],
      'category': ['काम की श्रेणी', 'Category'],
      'description': ['काम का विवरण', 'Description'],
      'area': ['कार्य क्षेत्र', 'Area'],
      'skills': ['हुनर', 'Skills'],
      'experienceYears': ['अनुभव (वर्ष)', 'Experience (years)'],
      'serviceArea': ['सेवा क्षेत्र', 'Service area'],
      'expectedRate': ['अपेक्षित फीस', 'Expected rate'],
    };
    return p.entries.where((e) => e.value != null && e.value.toString().trim().isNotEmpty)
      .map((e) {
        final label = labels[e.key];
        final title = label == null ? e.key : label[hi ? 0 : 1];
        return Text('$title: ${e.value}');
      }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final hi = Localizations.localeOf(context).languageCode != 'en';
    if (uid == null) return Scaffold(
      appBar: AppBar(title: Text(hi ? 'मेरी पक्की डील' : 'My confirmed matches')),
      body: Center(child: Text(hi ? 'कृपया पहले लॉगिन करें।' : 'Please sign in.')),
    );
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'मेरी पक्की डील' : 'My confirmed matches')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('confirmedMatches')
          .where('partyUids', arrayContains: uid).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(hi ? 'जानकारी लोड नहीं हुई।' : 'Could not load confirmed matches.'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          if (snap.data!.docs.isEmpty) return Center(child: Text(hi ? 'अभी कोई डील पक्की नहीं हुई।' : 'No confirmed matches yet.'));
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: snap.data!.docs.length,
            itemBuilder: (context, i) {
              final d = snap.data!.docs[i].data();
              final a = Map<String, dynamic>.from(d['partyA'] ?? {});
              final b = Map<String, dynamic>.from(d['partyB'] ?? {});
              final other = a['uid'] == uid ? b : a;
              final profile = Map<String, dynamic>.from(other['profile'] ?? {});
              final confirmedDate = _date(d['acceptedAt'] ?? d['createdAt'], hi);
              return Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ServiceBrandPoster(brand: d['serviceType'] == 'marriage' ? 'vivah' : 'rozgar', compact: true),
                  Text(
                    d['serviceType'] == 'marriage'
                      ? (hi ? 'विवाह परिचय' : 'Marriage match')
                      : (hi ? 'काम / सेवा डील' : 'Work / service match'),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                  ),
                  if (confirmedDate.isNotEmpty) Text(confirmedDate, style: Theme.of(context).textTheme.bodySmall),
                  const Divider(),
                  Text('${hi ? 'नाम' : 'Name'}: ${other['name'] ?? '—'}'),
                  SelectableText('${hi ? 'मोबाइल' : 'Phone'}: ${other['phone'] ?? '—'}'),
                  if ((other['email'] ?? '').toString().isNotEmpty)
                    SelectableText('Email: ${other['email']}'),
                  ..._profileLines(profile, hi),
                  const SizedBox(height: 8),
                  Text(
                    hi
                      ? 'यह संपर्क एडमिन द्वारा दोनों पक्षों की सहमति दर्ज करने के बाद साझा किया गया है।'
                      : 'Contact shared after the admin recorded consent from both parties.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ]),
              ));
            },
          );
        },
      ),
    );
  }
}
