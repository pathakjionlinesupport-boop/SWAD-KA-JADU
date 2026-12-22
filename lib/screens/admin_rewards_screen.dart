import 'package:flutter/material.dart';
import '../services/reward_month_rules.dart';
import 'admin_orders_screen.dart';

/// Entry point for reward administration. Payment automation is not connected.
class AdminRewardsScreen extends StatelessWidget {
  const AdminRewardsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ग्राहक लाभ एवं सम्मान')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Card(child: Padding(padding: EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('मासिक पात्रता', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('गिनती हर महीने की पहली तारीख को भारतीय समय के अनुसार नए सिरे से शुरू होती है। केवल सत्यापित भुगतान वाले पूर्ण ऑर्डर गिने जाते हैं।'),
        ],
      ))),
      ListTile(title: const Text('विशेष ऑफर'), subtitle: Text('${RewardMonthRules.specialOfferOrders} सफल मासिक ऑर्डर')),
      ListTile(title: const Text('विशेष सम्मान पत्र'), subtitle: Text('${RewardMonthRules.honorPassOrders} सफल मासिक ऑर्डर')),
      ListTile(title: const Text('कैशबैक समय'), subtitle: Text('${RewardMonthRules.cashbackDelay.inHours} घंटे बाद')),
      Card(child: ListTile(
        leading: const Icon(Icons.receipt_long),
        title: const Text('ऑर्डर नियंत्रण'),
        subtitle: const Text('भुगतान सत्यापन और ऑर्डर पूर्ण होने की स्थिति'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminOrdersScreen())),
      )),
      const Text('अभी कैशबैक ट्रांसफर, सम्मान आवेदन और रिपोर्टिंग चालू नहीं हैं।'),
    ]),
  );
}
