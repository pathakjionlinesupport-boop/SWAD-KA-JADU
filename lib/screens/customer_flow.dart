import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../theme/app_theme.dart';
import '../services/menu_item_store.dart';

class CartLine {
  const CartLine({required this.item, required this.quantity});
  final MenuItem item;
  final int quantity;
  double get total => item.price * quantity;
}

class PreviewCart {
  static final instance = PreviewCart._();
  PreviewCart._();
  static const _storage = FlutterSecureStorage();
  static const _storageKey = 'swad_customer_cart_v1';
  final items = ValueNotifier<Map<String, CartLine>>({});
  final count = ValueNotifier<int>(0);
  bool _loaded = false;
  double get total => items.value.values.fold(0, (sum, line) => sum + line.total);

  Future<void> load() async {
    if (_loaded) return;
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw != null && raw.isNotEmpty) {
        final saved = jsonDecode(raw) as List<dynamic>;
        final restored = <String, CartLine>{};
        for (final entry in saved) {
          final data = entry as Map<String, dynamic>;
          final item = MenuItem.fromJson(data['item'] as Map<String, dynamic>);
          final quantity = data['quantity'] as int? ?? 0;
          if (quantity > 0) {
            restored[item.id] = CartLine(item: item, quantity: quantity);
          }
        }
        items.value = restored;
        _updateCount();
      }
    } catch (_) {
      items.value = {};
      count.value = 0;
    }
    _loaded = true;
  }

  void _persist() {
    final saved = items.value.values.map((line) => {
      'item': line.item.toJson(),
      'quantity': line.quantity,
    }).toList();
    unawaited(_storage.write(key: _storageKey, value: jsonEncode(saved)).catchError((_) {}));
  }

  void add(MenuItem item) {
    final next = Map<String, CartLine>.from(items.value);
    final current = next[item.id];
    next[item.id] = CartLine(item: item, quantity: (current?.quantity ?? 0) + 1);
    items.value = next;
    _updateCount();
    _persist();
  }

  void remove(MenuItem item) {
    final next = Map<String, CartLine>.from(items.value);
    final current = next[item.id];
    if (current == null) return;
    if (current.quantity <= 1) { next.remove(item.id); }
    else { next[item.id] = CartLine(item: item, quantity: current.quantity - 1); }
    items.value = next;
    _updateCount();
    _persist();
  }

  void clear() {
    items.value = {};
    count.value = 0;
    _persist();
  }

  void _updateCount() {
    count.value = items.value.values.fold(0, (sum, line) => sum + line.quantity);
  }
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
        TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 10, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: '10 अंकों का मोबाइल नंबर', prefixIcon: Icon(Icons.phone))),
        const Text('प्रीव्यू लॉगिन: OTP सत्यापन अभी जुड़ा नहीं है।', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 18),
        ElevatedButton(onPressed: () {
          if (name.text.trim().isEmpty || !RegExp(r'^[6-9][0-9]{9}
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('नाम और सही 10 अंकों का भारतीय मोबाइल नंबर भरें।')));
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('आपका कार्ट')),
    body: ValueListenableBuilder<Map<String, CartLine>>(
      valueListenable: PreviewCart.instance.items,
      builder: (context, lines, _) {
        if (lines.isEmpty) return const Center(child: Text('कार्ट खाली है। मेन्यू से आइटम जोड़ें।', textAlign: TextAlign.center));
        final entries = lines.values.toList();
        final total = entries.fold<double>(0, (sum, line) => sum + line.total);
        return ListView(padding: const EdgeInsets.all(16), children: [
          ...entries.map((line) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(line.item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('₹${line.item.price.toStringAsFixed(2)} × ${line.quantity} = ₹${line.total.toStringAsFixed(2)}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: () => PreviewCart.instance.remove(line.item), icon: const Icon(Icons.remove_circle_outline)),
                Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(onPressed: () => PreviewCart.instance.add(line.item), icon: const Icon(Icons.add_circle_outline)),
              ]),
            ),
          )),
          const Divider(height: 26),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('कुल राशि', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('₹${total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, color: AppTheme.emerald, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 18),
          ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeliveryAddressScreen())), child: const Text('पता और पेमेंट आगे बढ़ाएँ')),
          const SizedBox(height: 8),
          const Text('यह अभी प्रीव्यू कार्ट है; वास्तविक ऑर्डर/भुगतान सेवा जुड़ी नहीं है।', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
        ]);
      },
    ),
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
        const Divider(),
        ...PreviewCart.instance.items.value.values.map((line) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text('${line.item.name} × ${line.quantity}')),
            Text('₹${line.total.toStringAsFixed(2)}'),
          ]),
        )),
        const Divider(),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('कुल राशि', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('₹${PreviewCart.instance.total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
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
).hasMatch(phone.text.trim())) {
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('आपका कार्ट')),
    body: ValueListenableBuilder<Map<String, CartLine>>(
      valueListenable: PreviewCart.instance.items,
      builder: (context, lines, _) {
        if (lines.isEmpty) return const Center(child: Text('कार्ट खाली है। मेन्यू से आइटम जोड़ें।', textAlign: TextAlign.center));
        final entries = lines.values.toList();
        final total = entries.fold<double>(0, (sum, line) => sum + line.total);
        return ListView(padding: const EdgeInsets.all(16), children: [
          ...entries.map((line) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(line.item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('₹${line.item.price.toStringAsFixed(2)} × ${line.quantity} = ₹${line.total.toStringAsFixed(2)}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: () => PreviewCart.instance.remove(line.item), icon: const Icon(Icons.remove_circle_outline)),
                Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(onPressed: () => PreviewCart.instance.add(line.item), icon: const Icon(Icons.add_circle_outline)),
              ]),
            ),
          )),
          const Divider(height: 26),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('कुल राशि', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('₹${total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, color: AppTheme.emerald, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 18),
          ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeliveryAddressScreen())), child: const Text('पता और पेमेंट आगे बढ़ाएँ')),
          const SizedBox(height: 8),
          const Text('यह अभी प्रीव्यू कार्ट है; वास्तविक ऑर्डर/भुगतान सेवा जुड़ी नहीं है।', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
        ]);
      },
    ),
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
        const Divider(),
        ...PreviewCart.instance.items.value.values.map((line) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text('${line.item.name} × ${line.quantity}')),
            Text('₹${line.total.toStringAsFixed(2)}'),
          ]),
        )),
        const Divider(),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('कुल राशि', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('₹${PreviewCart.instance.total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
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
