import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PreviewCart {
  static final instance = PreviewCart._();
  PreviewCart._();
  final count = ValueNotifier<int>(0);
  void add() => count.value++;
  void remove() { if (count.value > 0) count.value--; }
  void clear() => count.value = 0;
}

class CustomerLoginScreen extends StatefulWidget {
  const CustomerLoginScreen({super.key});
  @override
  State<CustomerLoginScreen> createState() => _CustomerLoginScreenState();
}
class _CustomerLoginScreenState extends State<CustomerLoginScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  @override
  void dispose() { name.dispose(); phone.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.forest,
    body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: Container(
      padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.account_circle, color: AppTheme.emerald, size: 66),
        const Text('लॉगिन / साइन अप', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.forest, fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        TextField(controller: name, decoration: const InputDecoration(labelText: 'पूरा नाम', prefixIcon: Icon(Icons.person))),
        const SizedBox(height: 12),
        TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 10, decoration: const InputDecoration(labelText: 'मोबाइल नंबर', prefixIcon: Icon(Icons.phone))),
        const Text('प्रीव्यू लॉगिन: OTP सत्यापन अभी जुड़ा नहीं है।', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 18),
        ElevatedButton(onPressed: () {
          if (name.text.trim().isEmpty || phone.text.trim().length != 10) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('नाम और 10 अंकों का मोबाइल नंबर भरें।')));
            return;
          }
          Navigator.pushReplacementNamed(context, '/home');
        }, child: const Text('आगे बढ़ें')),
        TextButton(onPressed: () => Navigator.pushReplacementNamed(context, '/home'), child: const Text('मेहमान के रूप में देखें')),
      ]),
    )))),
  );
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('आपका कार्ट')),
    body: ValueListenableBuilder<int>(valueListenable: PreviewCart.instance.count, builder: (context, count, _) {
      if (count == 0) return const Center(child: Text('कार्ट खाली है। कैटेगरी में जाकर डेमो आइटम जोड़ें।', textAlign: TextAlign.center));
      return ListView(padding: const EdgeInsets.all(20), children: [
        Card(child: ListTile(title: const Text('डेमो मेन्यू आइटम'), subtitle: const Text('कीमत तय नहीं · ₹0'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(onPressed: PreviewCart.instance.remove, icon: const Icon(Icons.remove_circle_outline)),
          Text(count.toString()),
          IconButton(onPressed: PreviewCart.instance.add, icon: const Icon(Icons.add_circle_outline)),
        ]))),
        const Text('यह केवल स्क्रीन टेस्ट का आइटम है, असली बिक्री का मेन्यू नहीं।'),
        const SizedBox(height: 18),
        ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeliveryAddressScreen())), child: const Text('पता और पेमेंट आगे बढ़ाएँ')),
      ]);
    }),
  );
}

class DeliveryAddressScreen extends StatefulWidget {
  const DeliveryAddressScreen({super.key});
  @override
  State<DeliveryAddressScreen> createState() => _DeliveryAddressScreenState();
}
class _DeliveryAddressScreenState extends State<DeliveryAddressScreen> {
  final address = TextEditingController();
  @override
  void dispose() { address.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('डिलीवरी पता')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.location_on, color: AppTheme.gold, size: 54),
      const Text('ऑर्डर कहाँ पहुँचाना है?', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.forest, fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 20),
      TextField(controller: address, minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'पूरा पता, क्षेत्र, शहर और पिन कोड', border: OutlineInputBorder())),
      const SizedBox(height: 18),
      ElevatedButton(onPressed: () {
        if (address.text.trim().length < 8) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया पूरा पता लिखें।')));
          return;
        }
        Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentPreviewScreen(address: address.text.trim())));
      }, child: const Text('पेमेंट पर जाएँ')),
    ]),
  );
}

class PaymentPreviewScreen extends StatefulWidget {
  const PaymentPreviewScreen({super.key, required this.address});
  final String address;
  @override
  State<PaymentPreviewScreen> createState() => _PaymentPreviewScreenState();
}
class _PaymentPreviewScreenState extends State<PaymentPreviewScreen> {
  String method = 'cod';
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('पेमेंट')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('पेमेंट का तरीका चुनें', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: AppTheme.forest)),
      RadioListTile<String>(value: 'cod', groupValue: method, onChanged: (v) => setState(() => method = v!), title: const Text('कैश ऑन डिलीवरी')),
      RadioListTile<String>(value: 'upi', groupValue: method, onChanged: (v) => setState(() => method = v!), title: const Text('UPI / ऑनलाइन (प्रीव्यू)')),
      const Text('अभी कोई वास्तविक भुगतान नहीं होगा। पेमेंट गेटवे नहीं जुड़ा है।'),
      const SizedBox(height: 18),
      ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderReviewScreen(address: widget.address, method: method))), child: const Text('ऑर्डर की समीक्षा करें')),
    ]),
  );
}

class OrderReviewScreen extends StatelessWidget {
  const OrderReviewScreen({super.key, required this.address, required this.method});
  final String address;
  final String method;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('ऑर्डर कन्फर्मेशन')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.receipt_long, size: 58, color: AppTheme.gold),
      const Text('ऑर्डर की समीक्षा', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.forest, fontSize: 23, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('डिलीवरी पता'), Text(address),
        const SizedBox(height: 12), Text(method == 'cod' ? 'कैश ऑन डिलीवरी' : 'UPI (प्रीव्यू)'),
        const Divider(), Text('डेमो आइटम × ' + PreviewCart.instance.count.value.toString()),
        const Text('कुल: ₹0.00', style: TextStyle(fontWeight: FontWeight.bold)),
      ]))),
      const Text('यह केवल प्रीव्यू है। ऑर्डर दुकान तक नहीं जाएगा और भुगतान नहीं होगा।'),
      const SizedBox(height: 18),
      ElevatedButton(onPressed: () {
        PreviewCart.instance.clear();
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const PreviewFinishedScreen()), (route) => route.isFirst);
      }, child: const Text('प्रीव्यू पूरा करें')),
    ]),
  );
}

class PreviewFinishedScreen extends StatelessWidget {
  const PreviewFinishedScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('प्रीव्यू पूरा')),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.check_circle, size: 78, color: AppTheme.emerald),
      const Text('स्क्रीन फ्लो पूरा हुआ!', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: AppTheme.forest)),
      const Text('यह टेस्ट था। कोई वास्तविक ऑर्डर या भुगतान नहीं हुआ।', textAlign: TextAlign.center),
      ElevatedButton(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), child: const Text('मुख्य मेनू पर जाएँ')),
    ]))),
  );
}
