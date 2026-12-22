import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/reward_month_rules.dart';

class CustomerRewardsScreen extends StatefulWidget {
  const CustomerRewardsScreen({super.key});
  @override
  State<CustomerRewardsScreen> createState() => _CustomerRewardsScreenState();
}

class _CustomerRewardsScreenState extends State<CustomerRewardsScreen> {
  Timer? _timer;
  late DateTime _now;
  bool _applying = false;
  String _historyFilter = 'all';

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static String _t(bool hi, String h, String e) => hi ? h : e;

  Future<void> _applyForHonorPass(String uid, bool hi) async {
    if (_applying) return;
    setState(() => _applying = true);
    try {
      final firestore = FirebaseFirestore.instance;
      final profileSnap = await firestore.collection('customers').doc(uid).get();
      final profile = profileSnap.data();
      if (profile == null) throw StateError('ग्राहक प्रोफ़ाइल नहीं मिली।');
      final orderSnap = await firestore.collection('orders').where('uid', isEqualTo: uid).get();
      final completedTimes = <DateTime>[];
      for (final doc in orderSnap.docs) {
        final data = doc.data();
        final completedAt = data['completedAt'];
        if (data['orderStatus'] == 'completed' &&
            data['paymentStatus'] == 'verified' &&
            completedAt is Timestamp) {
          completedTimes.add(completedAt.toDate());
        }
      }
      final count = RewardMonthRules.countForMonth(completedTimes, DateTime.now());
      if (count < RewardMonthRules.honorPassOrders) {
        throw StateError(_t(hi, 'इस महीने 30 सफल ऑर्डर पूरे होने पर आवेदन कर सकेंगे।', 'You can apply after 30 successful orders this month.'));
      }
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 75,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (bytes.isEmpty || bytes.length > 300000) {
        throw StateError(_t(hi, 'फोटो 300 KB से छोटी रखें।', 'Please use a photo smaller than 300 KB.'));
      }
      final month = RewardMonthRules.monthKey(DateTime.now());
      final applicationId = '${uid}_${month}';
      final applicationRef = firestore.collection('honorApplications').doc(applicationId);
      final existing = await applicationRef.get();
      if (existing.exists && existing.data()?['status'] != 'rejected') {
        throw StateError(_t(hi, 'इस महीने का आवेदन पहले से जमा है।', 'An application for this month already exists.'));
      }
      await applicationRef.set({
        'uid': uid,
        'month': month,
        'customerNumber': profile['customerNumber'],
        'customerId': 'SKJ-CUS-${(profile['customerNumber'] as int).toString().padLeft(6, '0')}',
        'name': profile['name'] ?? '',
        'gender': profile['gender'] ?? '',
        'phone': profile['phone'] ?? '',
        'photoBase64': base64Encode(bytes),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t(hi, 'आवेदन एडमिन की मंज़ूरी के लिए भेज दिया गया है।', 'Application submitted for admin approval.')),
        ));
      }
    } catch (error) {
      if (mounted) {
        final message = error.toString().replaceFirst('Bad state: ', '');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final firestore = FirebaseFirestore.instance;
    return Scaffold(
      appBar: AppBar(title: Text(_t(hi, 'मेरे लाभ एवं सम्मान', 'My Rewards & Recognition'))),
      body: uid == null
          ? Center(child: Text(_t(hi, 'कृपया लॉगिन करें।', 'Please sign in.')))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: firestore.collection('orders').where('uid', isEqualTo: uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text(_t(hi, 'ऑर्डर की जानकारी अभी उपलब्ध नहीं है।', 'Order information is currently unavailable.')));
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final times = <DateTime>[];
                for (final doc in snapshot.data!.docs) {
                  final d = doc.data();
                  final completed = d['completedAt'];
                  if (d['orderStatus'] == 'completed' &&
                      d['paymentStatus'] == 'verified' &&
                      completed is Timestamp) {
                    times.add(completed.toDate());
                  }
                }
                final count = RewardMonthRules.countForMonth(times, _now);
                final special = RewardMonthRules.remaining(count, RewardMonthRules.specialOfferOrders);
                final honor = RewardMonthRules.remaining(count, RewardMonthRules.honorPassOrders);
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_t(hi, 'इस महीने के सफल ऑर्डर', 'Successful orders this month'), style: Theme.of(context).textTheme.titleMedium),
                        Text(RewardMonthRules.monthKey(_now), style: Theme.of(context).textTheme.bodySmall),
                        Text('$count', style: Theme.of(context).textTheme.headlineLarge),
                        const SizedBox(height: 12),
                        Text(_t(hi, 'विशेष ऑफर की पात्रता', 'Special offer eligibility')),
                        LinearProgressIndicator(value: (count / RewardMonthRules.specialOfferOrders).clamp(0.0, 1.0).toDouble()),
                        Text(special == 0 ? _t(hi, 'पात्रता पूरी', 'Eligible') : _t(hi, '$special और सफल ऑर्डर बाकी', '$special more successful orders')),
                        const SizedBox(height: 16),
                        Text(_t(hi, 'विशेष सम्मान पत्र', 'Customer Honor Pass')),
                        LinearProgressIndicator(value: (count / RewardMonthRules.honorPassOrders).clamp(0.0, 1.0).toDouble()),
                        Text(honor == 0 ? _t(hi, 'आवेदन की पात्रता पूरी', 'Eligible to apply') : _t(hi, '$honor और सफल ऑर्डर बाकी', '$honor more successful orders')),
                      ]),
                    )),
                    Text(_t(hi, 'गिनती भारतीय समय के अनुसार हर महीने पहली तारीख से शुरू होती है। केवल भुगतान सत्यापित और पूर्ण ऑर्डर गिने जाते हैं।', 'Counts restart on the first of each month in India. Only completed orders with verified payment count.')),
                    const SizedBox(height: 12),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: firestore.collection('honorApplications').where('uid', isEqualTo: uid).snapshots(),
                      builder: (context, apps) {
                        if (apps.hasError) {
                          return Text(_t(hi, 'सम्मान आवेदन की जानकारी उपलब्ध नहीं है।', 'Honor application information is unavailable.'));
                        }
                        if (!apps.hasData) return const LinearProgressIndicator();
                        final docs = apps.data!.docs.toList();
                        docs.sort((a, b) => (b.data()['month'] ?? '').toString().compareTo((a.data()['month'] ?? '').toString()));
                        final currentMonth = RewardMonthRules.monthKey(_now);
                        final current = docs.where((doc) => doc.data()['month'] == currentMonth);
                        final latest = current.isEmpty ? null : current.first.data();
                        if (latest != null && latest['status'] == 'approved') {
                          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            stream: firestore.doc('rewardSettings/current').snapshots(),
                            builder: (context, settings) {
                              final design = settings.data?.data() ?? {};
                              final showPhoto = design['showPhoto'] != false;
                              return Card(
                                color: const Color(0xFFFFF4D6),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(children: [
                                    if (showPhoto && latest['photoBase64'] is String)
                                      CircleAvatar(radius: 42, backgroundImage: MemoryImage(base64Decode(latest['photoBase64'] as String))),
                                    const SizedBox(height: 8),
                                    Text((design['brandName'] ?? 'SWAD KA JADU').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF245B3D))),
                                    Text((design['cardTitle'] ?? 'विशेष ग्राहक सम्मान').toString(), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF805A16)), textAlign: TextAlign.center),
                                    Text((design['tagline'] ?? 'स्वाद, विश्वास और सम्मान').toString(), textAlign: TextAlign.center),
                                    Text((latest['name'] ?? '').toString(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                                    Text(_t(hi, 'सम्मान माह', 'Honor month') + ': ${latest['month'] ?? '—'}', textAlign: TextAlign.center),
                                    const Divider(),
                                    if (design['showCustomerId'] != false) Text('ग्राहक आईडी: ${latest['customerId'] ?? ''}'),
                                    if (design['showGender'] == true) Text((latest['gender'] ?? '').toString()),
                                    Text('कार्ड क्रमांक: ${latest['cardNumber'] ?? '—'}'),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFB58A32), width: 2), shape: BoxShape.circle),
                                      child: Text((design['sealText'] ?? 'सम्मानित ग्राहक').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF805A16))),
                                    ),
                                  ]),
                                ),
                              );
                            },
                          );
                        }
                        if (latest != null && latest['status'] == 'pending') {
                          return Card(child: ListTile(leading: const Icon(Icons.hourglass_top_rounded), title: Text(_t(hi, 'आवेदन समीक्षा में है', 'Application under review')), subtitle: Text((latest['month'] ?? '').toString())));
                        }
                        if (latest != null && latest['status'] == 'rejected' &&
                            latest['month'] == RewardMonthRules.monthKey(_now)) {
                          return Card(child: ListTile(
                            leading: const Icon(Icons.info_outline),
                            title: Text(_t(hi, 'इस महीने का आवेदन अस्वीकार हुआ', 'Application rejected this month')),
                            subtitle: Text(_t(hi, 'जानकारी के लिए एडमिन से संपर्क करें।', 'Contact the admin for details.')),
                          ));
                        }
                        if (count >= RewardMonthRules.honorPassOrders) {
                          return Card(child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_t(hi, 'विशेष सम्मान के लिए आवेदन', 'Apply for Customer Honor Pass'), style: const TextStyle(fontWeight: FontWeight.w900)),
                              const SizedBox(height: 6),
                              Text(_t(hi, 'आवेदन के लिए कैमरे से अपनी फोटो लें। नाम, ग्राहक आईडी और अन्य विवरण आपके खाते से लिए जाएँगे।', 'Take your photo with the camera. Your name, customer ID and details are taken from your account.')),
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                onPressed: _applying ? null : () => _applyForHonorPass(uid, hi),
                                icon: const Icon(Icons.camera_alt_rounded),
                                label: Text(_applying ? _t(hi, 'आवेदन भेज रहे हैं…', 'Submitting…') : _t(hi, 'फोटो लेकर आवेदन करें', 'Take photo and apply')),
                              ),
                            ]),
                          ));
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: firestore.collection('honorApplications').where('uid', isEqualTo: uid).snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) return Text(_t(hi, 'सम्मान इतिहास उपलब्ध नहीं है।', 'Honor history unavailable.'));
                        if (!snapshot.hasData) return const LinearProgressIndicator();
                        final past = snapshot.data!.docs.where((doc) =>
                            doc.data()['status'] == 'approved' &&
                            doc.data()['month'] != RewardMonthRules.monthKey(_now)).toList()
                          ..sort((a, b) => (b.data()['month'] ?? '').toString().compareTo((a.data()['month'] ?? '').toString()));
                        if (past.isEmpty) return const SizedBox.shrink();
                        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_t(hi, 'पिछले सम्मान पत्र', 'Previous honor passes'), style: Theme.of(context).textTheme.titleMedium),
                          ...past.map((doc) => ListTile(
                            leading: const Icon(Icons.workspace_premium_outlined),
                            title: Text((doc.data()['month'] ?? '—').toString()),
                            subtitle: Text((doc.data()['cardNumber'] ?? '—').toString()),
                          )),
                        ]);
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(_t(hi, 'कैशबैक इतिहास', 'Cashback history'), style: Theme.of(context).textTheme.titleMedium),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: firestore.collection('cashbackRecords').where('uid', isEqualTo: uid).snapshots(),
                      builder: (context, records) {
                        if (records.hasError) return Text(_t(hi, 'इतिहास अभी उपलब्ध नहीं है।', 'History is currently unavailable.'));
                        if (!records.hasData) return const LinearProgressIndicator();
                        final entries = records.data!.docs.toList()
                          ..sort((a, b) => _timestamp(b.data()['createdAt']).compareTo(_timestamp(a.data()['createdAt'])));
                        if (entries.isEmpty) return Text(_t(hi, 'अभी कोई कैशबैक रिकॉर्ड नहीं है।', 'No cashback records yet.'));
                        final visible = entries.where((doc) => _historyFilter == 'all' || doc.data()['status'] == _historyFilter).toList();
                        final paidTotal = entries.where((doc) => doc.data()['status'] == 'paid')
                            .fold<double>(0, (sum, doc) => sum + ((doc.data()['amount'] as num?)?.toDouble() ?? 0));
                        final pendingTotal = entries.where((doc) => doc.data()['status'] == 'pending')
                            .fold<double>(0, (sum, doc) => sum + ((doc.data()['amount'] as num?)?.toDouble() ?? 0));
                        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_t(hi, 'भुगतान दर्ज: ₹${paidTotal.toStringAsFixed(2)}', 'Payment recorded: ₹${paidTotal.toStringAsFixed(2)}')),
                          Text(_t(hi, 'लंबित: ₹${pendingTotal.toStringAsFixed(2)}', 'Pending: ₹${pendingTotal.toStringAsFixed(2)}')),
                          Wrap(spacing: 6, children: [
                            for (final status in const ['all', 'pending', 'paid', 'rejected'])
                              ChoiceChip(
                                label: Text(status == 'all' ? _t(hi, 'सभी', 'All') : _cashbackStatus(hi, status)),
                                selected: _historyFilter == status,
                                onSelected: (_) => setState(() => _historyFilter = status),
                              ),
                          ]),
                          if (visible.isEmpty) Text(_t(hi, 'इस स्थिति का कोई रिकॉर्ड नहीं है।', 'No records for this status.')),
                          ...visible.map((doc) {
                          final data = doc.data();
                          final amount = (data['amount'] as num?)?.toDouble() ?? 0;
                          return Card(child: ListTile(
                            leading: const Icon(Icons.account_balance_wallet_rounded),
                            title: Text('₹${amount.toStringAsFixed(2)}'),
                            subtitle: Text(
                              _cashbackStatus(hi, (data['status'] ?? 'pending').toString()) +
                              ((data['orderId'] ?? '').toString().isNotEmpty ? '\n${_t(hi, 'ऑर्डर', 'Order')}: ${data['orderId']}' : '') +
                              ((data['note'] ?? '').toString().isEmpty ? '' : ' · ${data['note']}') +
                              (data['status'] == 'paid' && data['updatedAt'] is Timestamp ? '\n${_t(hi, 'भुगतान दर्ज', 'Payment recorded')}: ${_indiaDate(data['updatedAt'] as Timestamp)}' : '') +
                              (data['status'] == 'paid' && (data['paymentReference'] ?? '').toString().isNotEmpty ? '\n${_t(hi, 'भुगतान संदर्भ', 'Payment reference')}: ${data['paymentReference']}' : ''),
                            ),
                          ));
                        }),
                        ]);
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(_t(hi, 'पात्रता किसी निश्चित छूट या भुगतान की गारंटी नहीं है। कैशबैक रिकॉर्ड तभी दिखेगा जब एडमिन उसे दर्ज करेगा।', 'Eligibility does not guarantee a specific discount or payment. Cashback appears only after an admin records it.')),
                  ],
                );
              },
            ),
    );
  }

  static String _cashbackStatus(bool hi, String status) {
    switch (status) {
      case 'paid': return _t(hi, 'भुगतान दर्ज', 'Payment recorded');
      case 'rejected': return _t(hi, 'अस्वीकृत', 'Rejected');
      case 'pending': return _t(hi, 'लंबित', 'Pending');
      default: return _t(hi, 'स्थिति उपलब्ध नहीं', 'Status unavailable');
    }
  }

  static String _indiaDate(Timestamp value) {
    final d = RewardMonthRules.inIndia(value.toDate());
    return '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
  }

  static DateTime _timestamp(dynamic value) => value is Timestamp ? value.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
}
