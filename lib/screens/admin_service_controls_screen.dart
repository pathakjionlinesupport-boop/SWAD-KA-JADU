import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../services/intelligent_diary_service.dart';

class AdminServiceControlsScreen extends StatelessWidget {
  const AdminServiceControlsScreen({super.key});
  static const controls = <String, String>{
    'food': 'खाना / रेस्टोरेंट',
    'work': 'घर और दुकान के काम',
    'pandit': 'पंडित एवं धार्मिक सेवाएँ',
    'marriage': 'विवाह परिचय',
    'catering': 'Catering और टिफिन',
    'vehicle': 'गाड़ी / वाहन',
    'room': 'कमरा / ठहराव',
    'workerRegistration': 'Worker पंजीकरण',
    'restaurantMarketplace': 'Restaurant Marketplace',
    'shop': 'My Shop',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('सभी सेवाएँ चालू / बंद', maxLines: 1, overflow: TextOverflow.ellipsis))])),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.doc('serviceControls/current').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('सेवा नियंत्रण नहीं खुला। इंटरनेट जाँचें।'));
        final data = snapshot.data?.data() ?? <String, dynamic>{};
        return ListView(padding: const EdgeInsets.all(14), children: [
          Card(child: SwitchListTile(
            secondary: const Icon(Icons.psychology_alt_rounded),
            title: const Text('Intelligent ON / OFF', style: TextStyle(fontWeight: FontWeight.w900)),
            subtitle: Text(data['intelligentEnabled'] == false
                ? 'OFF • matching अपने-आप नहीं चलेगी; Admin manual matching कर सकता है। ग्राहक चैट और payment settings नहीं बदलेंगी।'
                : 'ON • नई बुकिंग और मंजूर विवाह प्रोफाइल पर matching अपने-आप शुरू होगी; अंतिम मंजूरी Admin की रहेगी।'),
            value: data['intelligentEnabled'] != false,
            onChanged: (enabled) async {
              try {
                await FirebaseFirestore.instance.doc('serviceControls/current').set({
                  'intelligentEnabled': enabled,
                  'updatedAt': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));
                await IntelligentDiaryService.instance.record(
                  action: 'Intelligent ON/OFF changed', how: 'Manual Setting → Firestore serviceControls',
                  why: 'Owner ने automation चालू/बंद किया', result: enabled ? 'Intelligent ON' : 'Intelligent OFF',
                  status: 'success', safeDetails: {'enabled': enabled});
              } catch (e) {
                try { await IntelligentDiaryService.instance.record(
                  action: 'Intelligent switch change failed', how: 'Manual Setting → serviceControls',
                  why: 'Owner automation mode change', result: e.toString(), status: 'failed',
                  workDone: 0, workRemaining: 1); } catch (_) {}
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Intelligent setting सेव नहीं हुई: $e')),
                );
              }
            },
          )),
          const SizedBox(height: 8),
          const Text('ये सेवा नियंत्रण सीधे Firestore से चलते हैं; बंद सेवा ग्राहक के लिए अनुरोध स्वीकार नहीं करेगी।'),
          const SizedBox(height: 12),
          for (final entry in controls.entries)
            Card(child: SwitchListTile(
              title: Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(data[entry.key] == false ? 'बंद' : 'चालू'),
              value: data[entry.key] != false,
              onChanged: (enabled) async {
                try {
                  await FirebaseFirestore.instance.doc('serviceControls/current').set({
                    entry.key: enabled, 'updatedAt': FieldValue.serverTimestamp(),
                  }, SetOptions(merge: true));
                  await IntelligentDiaryService.instance.record(
                    action: 'Service switch changed', how: 'Manual Setting → Firestore serviceControls',
                    why: 'Owner ने सेवा चालू/बंद की', result: '${entry.value}: ${enabled ? 'चालू' : 'बंद'}',
                    status: 'success', safeDetails: {'service': entry.key, 'enabled': enabled});
                } catch (e) {
                  try { await IntelligentDiaryService.instance.record(
                    action: 'Service switch change failed', how: 'Manual Setting → serviceControls',
                    why: 'Owner service availability change', result: e.toString(), status: 'failed',
                    workDone: 0, workRemaining: 1, safeDetails: {'service': entry.key}); } catch (_) {}
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('सेटिंग सेव नहीं हुई: ' + e.toString())));
                }
              },
            )),
        ]);
      },
    ),
  );
}
