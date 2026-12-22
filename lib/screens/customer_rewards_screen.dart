import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/reward_month_rules.dart';

/// Read-only progress from the customer's own completed food orders.
/// No payment is initiated by this screen.
class CustomerRewardsScreen extends StatefulWidget {
  const CustomerRewardsScreen({super.key});
  @override
  State<CustomerRewardsScreen> createState() => _CustomerRewardsScreenState();
}

class _CustomerRewardsScreenState extends State<CustomerRewardsScreen> {
  Timer? _timer;
  late DateTime _now;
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

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    String t(String h, String e) => hi ? h : e;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: Text(t('मेरे लाभ एवं सम्मान', 'My Rewards & Recognition'))),
      body: uid == null
          ? Center(child: Text(t('कृपया लॉगिन करें।', 'Please sign in.')))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('orders')
                  .where('uid', isEqualTo: uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text(t('ऑर्डर की जानकारी अभी उपलब्ध नहीं है।', 'Order information is currently unavailable.')));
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
                return ListView(padding: const EdgeInsets.all(16), children: [
                  Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('इस महीने के सफल ऑर्डर', 'Successful orders this month'), style: Theme.of(context).textTheme.titleMedium),
                      Text(RewardMonthRules.monthKey(_now), style: Theme.of(context).textTheme.bodySmall),
                      Text('$count', style: Theme.of(context).textTheme.headlineLarge),
                      const SizedBox(height: 12),
                      Text(t('विशेष ऑफर की पात्रता', 'Special offer eligibility')),
                      LinearProgressIndicator(value: (count / RewardMonthRules.specialOfferOrders).clamp(0.0, 1.0).toDouble()),
                      Text(special == 0 ? t('पात्रता पूरी', 'Eligible') : t('$special और सफल ऑर्डर बाकी', '$special more successful orders')),
                      const SizedBox(height: 16),
                      Text(t('विशेष सम्मान पत्र', 'Customer Honor Pass')),
                      LinearProgressIndicator(value: (count / RewardMonthRules.honorPassOrders).clamp(0.0, 1.0).toDouble()),
                      Text(honor == 0 ? t('आवेदन की पात्रता पूरी', 'Eligible to apply') : t('$honor और सफल ऑर्डर बाकी', '$honor more successful orders')),
                    ],
                  ))),
                  Text(t('गिनती भारतीय समय के अनुसार हर महीने पहली तारीख से शुरू होती है। केवल भुगतान सत्यापित और पूर्ण ऑर्डर गिने जाते हैं।', 'Counts restart on the first of each month in India. Only completed orders with verified payment count.')),
                  const SizedBox(height: 12),
                  Text(t('ऑफर की पात्रता किसी निश्चित राशि की गारंटी नहीं है।', 'Eligibility does not guarantee a specific reward amount.')),
                  const SizedBox(height: 12),
                  Text(t('सम्मान आवेदन और कैशबैक भुगतान अभी उपलब्ध नहीं हैं।', 'Honor applications and cashback payments are not available yet.')),
                ]);
              },
            ),
    );
  }
}
