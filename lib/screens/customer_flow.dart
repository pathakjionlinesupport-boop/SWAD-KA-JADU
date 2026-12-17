import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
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


class CustomerPreviewOrder {
  const CustomerPreviewOrder({
    required this.id,
    required this.createdAt,
    required this.address,
    required this.paymentNote,
    required this.total,
    required this.items,
  });

  final String id;
  final DateTime createdAt;
  final String address;
  final String paymentNote;
  final double total;
  final List<Map<String, dynamic>> items;

  factory CustomerPreviewOrder.fromJson(Map<String, dynamic> json) =>
      CustomerPreviewOrder(
        id: json['id'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        address: json['address'] as String? ?? '',
        paymentNote: json['paymentNote'] as String? ?? '',
        total: (json['total'] as num?)?.toDouble() ?? 0,
        items: (json['items'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList(),
      );
}

class CustomerOrderHistoryStore {
  CustomerOrderHistoryStore._();
  static final instance = CustomerOrderHistoryStore._();
  static const _storage = FlutterSecureStorage();
  static const _storageKey = 'swad_customer_preview_orders_v1';

  Future<List<CustomerPreviewOrder>> load() async {
    final raw = await _storage.read(key: _storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final orders = decoded
          .whereType<Map<String, dynamic>>()
          .map(CustomerPreviewOrder.fromJson)
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (_) {
      return [];
    }
  }

  Future<void> savePreviewOrder({
    required String address,
    required String paymentNote,
    required List<CartLine> lines,
    required double total,
  }) async {
    final orders = await load();
    final entry = CustomerPreviewOrder(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      createdAt: DateTime.now(),
      address: address,
      paymentNote: paymentNote,
      total: total,
      items: lines.map((line) => {
        'name': line.item.name,
        'price': line.item.price,
        'quantity': line.quantity,
        'lineTotal': line.total,
      }).toList(),
    );
    orders.insert(0, entry);
    await _storage.write(
      key: _storageKey,
      value: jsonEncode(orders.map((order) => {
        'id': order.id,
        'createdAt': order.createdAt.toIso8601String(),
        'address': order.address,
        'paymentNote': order.paymentNote,
        'total': order.total,
        'items': order.items,
      }).toList()),
    );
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
  void _continue() {
    final customerName = name.text.trim();
    final mobile = phone.text.trim();
    if (customerName.isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('नाम और सही 10 अंकों का भारतीय मोबाइल नंबर भरें।')));
      return;
    }
    Navigator.pushReplacementNamed(context, '/home');
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.forest,
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppTheme.gold.withOpacity(0.42)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.16), blurRadius: 26, offset: const Offset(0, 12))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const HaridwarWelcomePoster(title: 'हरिद्वार की पावन नगरी में स्वागत है', subtitle: 'गंगा नगरी में आपका अपना शुद्ध शाकाहारी भोजन साथी।'),
            const SizedBox(height: 18),
            Container(height: 76, alignment: Alignment.center,
              decoration: BoxDecoration(color: AppTheme.emerald.withOpacity(0.10), shape: BoxShape.circle,
                border: Border.all(color: AppTheme.gold.withOpacity(0.55))),
              child: const Icon(Icons.restaurant_menu_rounded, color: AppTheme.emerald, size: 40)),
            const SizedBox(height: 18),
            const Text('स्वाद का जादू', textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.forest, fontSize: 27, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('प्रीव्यू प्रवेश', textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.emerald, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('यह अभी वास्तविक ग्राहक खाता नहीं है। नाम और मोबाइल नंबर सत्यापित या खाते में सुरक्षित नहीं किए जाते।', textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.muted, fontSize: 13)),
            const SizedBox(height: 24),
            TextField(controller: name, textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'पूरा नाम', prefixIcon: Icon(Icons.person_outline_rounded))),
            const SizedBox(height: 14),
            TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly], textInputAction: TextInputAction.done,
              onSubmitted: (_) => _continue(),
              decoration: const InputDecoration(labelText: '10 अंकों का मोबाइल नंबर',
                prefixIcon: Icon(Icons.phone_iphone_rounded), prefixText: '+91  ', counterText: '')),
            const SizedBox(height: 8),
            const Text('यह केवल प्रीव्यू है: OTP सत्यापन नहीं होता और यहाँ भरा नाम/मोबाइल नंबर खाते में सुरक्षित नहीं किया जाता।', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            const SizedBox(height: 18),
            ElevatedButton.icon(onPressed: _continue, icon: const Icon(Icons.arrow_forward_rounded), label: const Text('प्रीव्यू खोलें')),
            TextButton(onPressed: () => Navigator.pushReplacementNamed(context, '/home'), child: const Text('मेहमान के रूप में देखें')),
          ]),
        ),
      ),
    ))),
  );
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('आपका कार्ट'),
      actions: [
        ValueListenableBuilder<Map<String, CartLine>>(
          valueListenable: PreviewCart.instance.items,
          builder: (context, lines, _) => lines.isEmpty
            ? const SizedBox.shrink()
            : TextButton.icon(onPressed: PreviewCart.instance.clear,
                icon: const Icon(Icons.delete_outline_rounded), label: const Text('खाली करें')),
        ),
      ],
    
      bottom: const HaridwarWelcomePoster(title: 'यात्रा की थकान मिटाएँ', subtitle: 'आपकी पसंद का शुद्ध शाकाहारी भोजन।')),
    body: ValueListenableBuilder<Map<String, CartLine>>(
      valueListenable: PreviewCart.instance.items,
      builder: (context, lines, _) {
        if (lines.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 112, height: 112,
                  decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.16), shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.gold.withOpacity(0.45))),
                  child: const Icon(Icons.shopping_bag_outlined, size: 52, color: AppTheme.emerald)),
                const SizedBox(height: 22),
                const Text('आपका कार्ट अभी खाली है', textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.forest, fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('मेन्यू से अपने पसंदीदा व्यंजन चुनें और यहाँ जोड़ें।',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, height: 1.5)),
                const SizedBox(height: 22),
                ElevatedButton.icon(onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.restaurant_menu_rounded), label: const Text('मेन्यू देखें')),
              ]),
            ),
          );
        }

        final entries = lines.values.toList();
        final total = entries.fold<double>(0, (sum, line) => sum + line.total);
        final itemCount = entries.fold<int>(0, (sum, line) => sum + line.quantity);

        return Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              children: [
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(22)),
                  child: Row(children: [
                    const Icon(Icons.shopping_bag_rounded, color: AppTheme.gold, size: 32),
                    const SizedBox(width: 13),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('आपकी पसंद, एक जगह',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text('$itemCount आइटम · ${entries.length} अलग व्यंजन',
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ])),
                  ]),
                ),
                const SizedBox(height: 16),
                ...entries.map((line) => Container(
                  margin: const EdgeInsets.only(bottom: 11),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.28)),
                    boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.045),
                      blurRadius: 12, offset: const Offset(0, 4))]),
                  child: Row(children: [
                    Container(width: 48, height: 48,
                      decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 25)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(line.item.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 5),
                      Text('₹${line.item.price.toStringAsFixed(2)} प्रति आइटम',
                        style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text('₹${line.total.toStringAsFixed(2)}',
                        style: const TextStyle(color: AppTheme.emerald, fontWeight: FontWeight.w900, fontSize: 15)),
                    ])),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(24)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                          onPressed: () => PreviewCart.instance.remove(line.item),
                          icon: const Icon(Icons.remove_rounded, size: 19, color: AppTheme.forest)),
                        Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.forest)),
                        IconButton(visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                          onPressed: () => PreviewCart.instance.add(line.item),
                          icon: const Icon(Icons.add_rounded, size: 19, color: AppTheme.emerald)),
                      ]),
                    ),
                  ]),
                )),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.38))),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('कुल राशि',
                      style: TextStyle(color: AppTheme.forest, fontSize: 16, fontWeight: FontWeight.w800)),
                    Text('₹${total.toStringAsFixed(2)}',
                      style: const TextStyle(color: AppTheme.emerald, fontSize: 22, fontWeight: FontWeight.w900)),
                  ]),
                ),
              ],
            ),
          ),
          SafeArea(top: false, child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(color: Colors.white,
              boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.08),
                blurRadius: 14, offset: const Offset(0, -4))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const DeliveryAddressScreen())),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('पता और पेमेंट आगे बढ़ाएँ')),
              const SizedBox(height: 7),
              const Text('यह अभी प्रीव्यू कार्ट है; वास्तविक ऑर्डर/भुगतान सेवा जुड़ी नहीं है।',
                textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 11)),
            ]),
          )),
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
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final landmark = TextEditingController();
  final pincode = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    landmark.dispose();
    pincode.dispose();
    super.dispose();
  }

  void _continue() {
    final customerName = name.text.trim();
    final mobile = phone.text.trim();
    final fullAddress = address.text.trim();
    final pin = pincode.text.trim();
    if (customerName.isEmpty) {
      _showError('कृपया अपना नाम लिखें।');
      return;
    }
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile)) {
      _showError('कृपया सही 10 अंकों का मोबाइल नंबर लिखें।');
      return;
    }
    if (fullAddress.length < 8) {
      _showError('कृपया पूरा डिलीवरी पता लिखें।');
      return;
    }
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin)) {
      _showError('कृपया सही 6 अंकों का पिन कोड लिखें।');
      return;
    }
    final completeAddress = [
      customerName,
      '+91 $mobile',
      fullAddress,
      if (landmark.text.trim().isNotEmpty) 'लैंडमार्क: ${landmark.text.trim()}',
      'पिन कोड: $pin',
    ].join(', ');
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => PaymentPreviewScreen(address: completeAddress),
    ));
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _decoration(String label, IconData icon, {String? hint}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppTheme.emerald),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: AppTheme.gold.withOpacity(0.35))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: AppTheme.gold.withOpacity(0.35))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppTheme.emerald, width: 1.6)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('डिलीवरी पता'),
      bottom: const HaridwarWelcomePoster(title: 'आपका भोजन, आपके ठिकाने तक', subtitle: 'डिलीवरी के लिए सही पता भरें।')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.forest, AppTheme.emerald],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(23),
          ),
          child: Row(children: [
            Container(width: 54, height: 54,
              decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.18),
                borderRadius: BorderRadius.circular(17)),
              child: const Icon(Icons.location_on_rounded, color: AppTheme.gold, size: 30)),
            const SizedBox(width: 14),
            const Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('डिलीवरी की जानकारी',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                SizedBox(height: 4),
                Text('जहाँ आपका ऑर्डर पहुँचाना है, वह पता भरें।',
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
              ],
            )),
          ]),
        ),
        const SizedBox(height: 20),
        const Text('ग्राहक की जानकारी',
          style: TextStyle(color: AppTheme.forest, fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        TextField(controller: name, textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: _decoration('पूरा नाम', Icons.person_outline_rounded)),
        const SizedBox(height: 12),
        TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 10,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.next,
          decoration: _decoration('मोबाइल नंबर', Icons.phone_iphone_rounded).copyWith(
            prefixText: '+91  ', counterText: '')),
        const SizedBox(height: 20),
        const Text('डिलीवरी लोकेशन',
          style: TextStyle(color: AppTheme.forest, fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        TextField(controller: address, minLines: 3, maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: _decoration('मकान नंबर, गली, क्षेत्र और शहर',
            Icons.home_outlined, hint: 'अपना पूरा पता लिखें')),
        const SizedBox(height: 12),
        TextField(controller: landmark, textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: _decoration('लैंडमार्क (वैकल्पिक)', Icons.place_outlined)),
        const SizedBox(height: 12),
        TextField(controller: pincode, keyboardType: TextInputType.number, maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: _decoration('6 अंकों का पिन कोड', Icons.markunread_mailbox_outlined)
            .copyWith(counterText: '')),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.13),
            borderRadius: BorderRadius.circular(14)),
          child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline_rounded, color: AppTheme.emerald, size: 19),
            SizedBox(width: 9),
            Expanded(child: Text(
              'यह जानकारी अभी केवल इस प्रीव्यू प्रक्रिया में उपयोग होगी; पता सर्वर पर सेव नहीं होता।',
              style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.45))),
          ]),
        ),
        const SizedBox(height: 18),
        SizedBox(width: double.infinity, child: ElevatedButton.icon(
          onPressed: _continue,
          icon: const Icon(Icons.arrow_forward_rounded),
          label: const Text('पेमेंट पर जाएँ'),
        )),
      ],
    ),
  );
}

class PaymentPreviewScreen extends StatefulWidget {
  const PaymentPreviewScreen({super.key, required this.address});
  final String address;
  @override
  State<PaymentPreviewScreen> createState() => _PaymentPreviewScreenState();
}
class _PaymentPreviewScreenState extends State<PaymentPreviewScreen> {
  static const upiId = '9877839519@upi';
  final utr = TextEditingController();
  String? screenshotPath;
  @override
  void dispose() { utr.dispose(); super.dispose(); }
  Future<void> _openUpiApp() async {
    final amount = PreviewCart.instance.total.toStringAsFixed(2);
    final uri = Uri(scheme: 'upi', host: 'pay', queryParameters: {
      'pa': upiId, 'pn': 'ANUPAM KUMAR PATHAK', 'am': amount, 'cu': 'INR',
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UPI ऐप नहीं खुला। QR कोड स्कैन करके भुगतान करें।')),
      );
    }
  }
  Future<void> _chooseScreenshot() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 82);
    if (image != null && mounted) setState(() => screenshotPath = image.path);
  }
  void _continue() {
    if (!RegExp(r'^[0-9]{8,20}$').hasMatch(utr.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया सही UTR / Transaction Number दर्ज करें।')));
      return;
    }
    if (screenshotPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('भुगतान का स्क्रीनशॉट चुनना जरूरी है।')));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) =>
      OrderReviewScreen(address: widget.address, method: 'UPI • UTR: ${utr.text.trim()}', paymentScreenshotPath: screenshotPath)));
  }
  @override
  Widget build(BuildContext context) {
    final amount = PreviewCart.instance.total;
      return Scaffold(
      appBar: AppBar(title: const Text('सुरक्षित UPI भुगतान'),
      bottom: const HaridwarWelcomePoster(title: 'सहज भुगतान का अनुभव', subtitle: 'राशि और भुगतान विवरण ध्यान से जाँचें।')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: AppTheme.forest, borderRadius: BorderRadius.circular(22)),
          child: Column(children: [
            const Text('भुगतान योग्य राशि', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 5),
            Text('₹${amount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Image.asset('assets/images/payment_qr.png', width: 210, height: 210, fit: BoxFit.contain)),
            const SizedBox(height: 12),
            const Text('QR कोड स्कैन करके भुगतान करें', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('QR स्कैन करने के बाद ऊपर दिखाई गई राशि भरें।', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 11)),
            const SizedBox(height: 8),
            const SelectableText(upiId, style: TextStyle(color: AppTheme.gold, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            const Divider(color: Colors.white24),
            const Align(alignment: Alignment.centerLeft, child: Text('खाताधारक: अनुपम कुमार पाठक', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
            const Align(alignment: Alignment.centerLeft, child: Text('बैंक: Airtel Payments Bank Limited', style: TextStyle(color: Colors.white70, fontSize: 12))),
            const Align(alignment: Alignment.centerLeft, child: SelectableText('खाता संख्या: 9877839519', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800))),
            const Align(alignment: Alignment.centerLeft, child: SelectableText('IFSC: AIRP0000001', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w800))),
            Align(alignment: Alignment.centerRight, child: TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(const ClipboardData(text: 'खाताधारक: अनुपम कुमार पाठक\\nबैंक: Airtel Payments Bank Limited\\nखाता संख्या: 9877839519\\nIFSC: AIRP0000001'));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('बैंक विवरण कॉपी हो गए।')));
              },
              icon: const Icon(Icons.copy, color: AppTheme.gold),
              label: const Text('बैंक विवरण कॉपी करें', style: TextStyle(color: AppTheme.gold)),
            )),
            TextButton.icon(onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: upiId));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('UPI ID कॉपी हो गई।')),
              );
            }, icon: const Icon(Icons.copy, color: AppTheme.gold),
              label: const Text('UPI ID कॉपी करें', style: TextStyle(color: AppTheme.gold))),
          ]),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(onPressed: _openUpiApp, icon: const Icon(Icons.account_balance_wallet_outlined),
          label: const Text('UPI ऐप से भुगतान करें')),
        const SizedBox(height: 20),
        TextField(controller: utr, keyboardType: TextInputType.number, maxLength: 20,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'UTR / Transaction Number',
            prefixIcon: Icon(Icons.receipt_long_rounded), helperText: 'भुगतान पूरा होने के बाद UTR दर्ज करें।')),
        OutlinedButton.icon(onPressed: _chooseScreenshot, icon: const Icon(Icons.upload_file_rounded),
          label: Text(screenshotPath == null ? 'पेमेंट स्क्रीनशॉट चुनें' : 'स्क्रीनशॉट चुना गया')),
        if (screenshotPath != null) ...[
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(14),
            child: Image.file(File(screenshotPath!), height: 170, fit: BoxFit.contain)),
        ],
        const SizedBox(height: 12),
        const Text('भुगतान की पुष्टि UTR और बैंक रिकॉर्ड के मिलान के बाद ही होगी। स्क्रीनशॉट या UTR अकेले भुगतान सत्यापित नहीं करते।',
          style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.45)),
        const SizedBox(height: 14),
        ElevatedButton(onPressed: _continue, child: const Text('भुगतान विवरण जमा करें')),
        const SizedBox(height: 12),
        const Text('ग्राहक सहायता: swadkajaaduindia@gmail.com',
          textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
      ]),
    );
  }
}

class OrderReviewScreen extends StatelessWidget {
  const OrderReviewScreen({super.key, required this.address, required this.method, this.paymentScreenshotPath});
  final String address;
  final String method;
  final String? paymentScreenshotPath;

  @override
  Widget build(BuildContext context) {
    final items = PreviewCart.instance.items.value.values.toList();
    final total = PreviewCart.instance.total;
    final itemCount = items.fold<int>(0, (sum, line) => sum + line.quantity);

    Widget sectionTitle(String title, IconData icon) => Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(children: [
        Icon(icon, color: AppTheme.emerald, size: 20),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(
          color: AppTheme.forest, fontSize: 15, fontWeight: FontWeight.w900)),
      ]),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('ऑर्डर की समीक्षा'),
      bottom: const HaridwarWelcomePoster(title: 'आपकी पसंद का अंतिम पड़ाव', subtitle: 'ऑर्डर विवरण एक बार ध्यान से देख लें।')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 15, 17, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.forest, AppTheme.emerald],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(23)),
            child: Column(children: [
              Container(width: 58, height: 58,
                decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(19)),
                child: const Icon(Icons.receipt_long_rounded,
                  color: AppTheme.gold, size: 31)),
              const SizedBox(height: 11),
              const Text('आपकी पसंद, एक नज़र में',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text('$itemCount आइटम • कुल ₹${total.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 12),
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppTheme.gold.withOpacity(0.55))),
                child: const Text('PREVIEW ONLY',
                  style: TextStyle(color: AppTheme.gold, fontSize: 10,
                    fontWeight: FontWeight.w900, letterSpacing: 1.1))),
            ]),
          ),
          const SizedBox(height: 18),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19),
              side: BorderSide(color: AppTheme.gold.withOpacity(0.28))),
            child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                sectionTitle('डिलीवरी की जानकारी', Icons.location_on_outlined),
                Text(address, style: const TextStyle(color: AppTheme.muted,
                  fontSize: 13, height: 1.55)),
              ])),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19),
              side: BorderSide(color: AppTheme.gold.withOpacity(0.28))),
            child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                sectionTitle('भुगतान विवरण', Icons.account_balance_wallet_outlined),
                Text(method, style: const TextStyle(color: AppTheme.muted,
                  fontSize: 13, height: 1.5)),
                if (paymentScreenshotPath != null) ...[
                  const SizedBox(height: 12),
                  const Text('चुना गया भुगतान स्क्रीनशॉट', style: TextStyle(
                    color: AppTheme.forest, fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  ClipRRect(borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(paymentScreenshotPath!), height: 190,
                      width: double.infinity, fit: BoxFit.contain)),
                ],
              ])),
          ),
          const SizedBox(height: 18),
          sectionTitle('आपका ऑर्डर', Icons.shopping_bag_outlined),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19),
              side: BorderSide(color: AppTheme.gold.withOpacity(0.28))),
            child: Padding(padding: const EdgeInsets.all(15), child: Column(
              children: [
                ...items.map((line) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 34, height: 34,
                      decoration: BoxDecoration(color: AppTheme.emerald.withOpacity(0.09),
                        borderRadius: BorderRadius.circular(11)),
                      child: const Icon(Icons.restaurant_rounded,
                        color: AppTheme.emerald, size: 18)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.item.name, style: const TextStyle(
                          color: AppTheme.forest, fontWeight: FontWeight.w800, fontSize: 13)),
                        const SizedBox(height: 3),
                        Text('₹${line.item.price.toStringAsFixed(2)} × ${line.quantity}',
                          style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
                      ])),
                    Text('₹${line.total.toStringAsFixed(2)}',
                      style: const TextStyle(color: AppTheme.forest,
                        fontWeight: FontWeight.w900, fontSize: 13)),
                  ]),
                )),
                const Divider(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('कुल राशि', style: TextStyle(
                    color: AppTheme.forest, fontSize: 16, fontWeight: FontWeight.w900)),
                  Text('₹${total.toStringAsFixed(2)}', style: const TextStyle(
                    color: AppTheme.emerald, fontSize: 20, fontWeight: FontWeight.w900)),
                ]),
              ],
            )),
          ),
          const SizedBox(height: 14),
          Container(padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.13),
              borderRadius: BorderRadius.circular(15)),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.info_outline_rounded, color: AppTheme.emerald, size: 20),
              SizedBox(width: 9),
              Expanded(child: Text(
                'यह केवल स्क्रीन फ्लो का परीक्षण है। कोई वास्तविक ऑर्डर दुकान तक नहीं भेजा जाएगा और भुगतान सत्यापित नहीं होगा।',
                style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5))),
            ]),
          ),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, child: ElevatedButton.icon(
            onPressed: () async {
              await CustomerOrderHistoryStore.instance.savePreviewOrder(
                address: address,
                paymentNote: method,
                lines: items,
                total: total,
              );
              if (!context.mounted) return;
              PreviewCart.instance.clear();
              Navigator.pushAndRemoveUntil(context,
                MaterialPageRoute(builder: (_) => const PreviewFinishedScreen()),
                (route) => route.isFirst);
            },
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: const Text('प्रीव्यू पूरा करें'),
          )),
        ],
      ),
    );
  }
}

class PreviewFinishedScreen extends StatelessWidget {
  const PreviewFinishedScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('प्रीव्यू पूरा'),
      bottom: const HaridwarWelcomePoster(title: 'हरिद्वार में आपका स्वागत बना रहे', subtitle: 'स्वाद, सेवा और स्नेह के लिए धन्यवाद।')),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.check_circle, size: 78, color: AppTheme.emerald),
      const Text('स्क्रीन फ्लो पूरा हुआ!', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: AppTheme.forest)),
      const Text('यह टेस्ट था। कोई वास्तविक ऑर्डर या भुगतान नहीं हुआ।', textAlign: TextAlign.center),
      ElevatedButton(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), child: const Text('मुख्य मेनू पर जाएँ')),
    ]))),
  );
}
