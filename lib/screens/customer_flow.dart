import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import '../services/menu_item_store.dart';
import '../services/catalogue_defaults.dart';
import '../services/customer_profile_store.dart';
import '../services/auth_link_inbox.dart';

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
  static const _legacyStorageKey = 'swad_customer_preview_orders_v1';
  static const _userStorageKeyPrefix = 'swad_customer_preview_orders_user_v1';

  // Keep signed-out preview data separate from every authenticated customer.
  // Existing legacy preview records remain untouched and are never copied into
  // a customer's private storage namespace.
  String get _activeStorageKey {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return _legacyStorageKey;
    return '${_userStorageKeyPrefix}_$uid';
  }

  Future<List<CustomerPreviewOrder>> _loadFromKey(String key) async {
    final raw = await _storage.read(key: key);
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

  Future<List<CustomerPreviewOrder>> load() =>
      _loadFromKey(_activeStorageKey);

  Future<void> savePreviewOrder({
    required String address,
    required String paymentNote,
    required List<CartLine> lines,
    required double total,
  }) async {
    final key = _activeStorageKey;
    final orders = await _loadFromKey(key);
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
      key: key,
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
  final email = TextEditingController();
  DateTime? _dateOfBirth;
  String? _gender;
  static const _secureStorage = FlutterSecureStorage();
  static const _pendingEmailKey = 'swad_customer_pending_email_v1';
  final _auth = FirebaseAuth.instance;
  StreamSubscription<Uri>? _linkSubscription;
  bool _sendingLink = false;
  bool _checkingLink = false;
  bool _linkSent = false;
  bool _profileSavePending = false;

  @override
  void initState() {
    super.initState();
    _linkSubscription = AuthLinkInbox.instance.links.listen(
      _handleIncomingLink,
      onError: (Object error) => debugPrint('Customer sign-in link error: $error'),
    );
    final pendingLink = AuthLinkInbox.instance.takePending();
    if (pendingLink != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleIncomingLink(pendingLink);
      });
    }
    unawaited(_restorePendingProfileSaveState());
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    name.dispose();
    phone.dispose();
    email.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickDateOfBirth() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(today.year - 18, today.month, today.day),
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: 'जन्मतिथि चुनें',
    );
    if (picked != null && mounted) setState(() => _dateOfBirth = picked);
  }

  Future<void> _sendEmailLink() async {
    final customerName = name.text.trim();
    final mobile = phone.text.trim();
    final customerEmail = email.text.trim().toLowerCase();
    if (customerName.isEmpty ||
        !RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile) ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(customerEmail) ||
        _dateOfBirth == null || _gender == null) {
      _showMessage('नाम, सही मोबाइल, ईमेल, जन्मतिथि और जेंडर सभी भरें।');
      return;
    }
    if (Firebase.apps.isEmpty) {
      _showMessage('Firebase अभी उपलब्ध नहीं है। कृपया कुछ देर बाद पुनः प्रयास करें।');
      return;
    }
    setState(() {
      _sendingLink = true;
      _linkSent = false;
    });
    try {
      await _secureStorage.write(key: _pendingEmailKey, value: customerEmail);
      await _secureStorage.write(key: 'swad_customer_pending_name_v1', value: customerName);
      await _secureStorage.write(key: 'swad_customer_pending_phone_v1', value: mobile);
      await _secureStorage.write(key: 'swad_customer_pending_dob_v1', value: _dateOfBirth!.toIso8601String());
      await _secureStorage.write(key: 'swad_customer_pending_gender_v1', value: _gender!);
      await _auth.sendSignInLinkToEmail(
        email: customerEmail,
        actionCodeSettings: ActionCodeSettings(
          url: 'https://swad-ka-jadu.firebaseapp.com',
          handleCodeInApp: true,
          androidPackageName: 'com.swadkajadu.swad_ka_jadu',
          androidInstallApp: true,
          androidMinimumVersion: '23',
        ),
      );
      if (!mounted) return;
      setState(() => _linkSent = true);
      _showMessage('सत्यापन लिंक आपके ईमेल पर भेज दी गई है। उसी ईमेल में लिंक खोलें।');
    } on FirebaseAuthException catch (error) {
      _showMessage(error.message ?? 'ईमेल लिंक नहीं भेजी जा सकी। Firebase सेटिंग जाँचें।');
    } catch (error) {
      debugPrint('Email-link send failed: $error');
      _showMessage('ईमेल लिंक भेजने में समस्या आई। इंटरनेट और Firebase सेटिंग जाँचें।');
    } finally {
      if (mounted) setState(() => _sendingLink = false);
    }
  }

  Future<void> _restorePendingProfileSaveState() async {
    if (Firebase.apps.isEmpty || _auth.currentUser == null) return;
    final pendingEmail = await _secureStorage.read(key: _pendingEmailKey);
    if (pendingEmail != null && mounted) {
      setState(() => _profileSavePending = true);
    }
  }

  Future<String> _saveVerifiedCustomerProfile(User user) async {
    final customerEmail = await _secureStorage.read(key: _pendingEmailKey) ?? user.email ?? '';
    final customerName = await _secureStorage.read(key: 'swad_customer_pending_name_v1') ?? name.text.trim();
    final savedPhone = await _secureStorage.read(key: 'swad_customer_pending_phone_v1');
    final savedDob = await _secureStorage.read(key: 'swad_customer_pending_dob_v1');
    final savedGender = await _secureStorage.read(key: 'swad_customer_pending_gender_v1');
    if (customerEmail.isEmpty || customerName.isEmpty || savedPhone == null ||
        savedDob == null || savedGender == null) {
      throw StateError('पंजीकरण की जानकारी अधूरी है।');
    }

    final customerId = await CustomerProfileStore.instance.createOrGetProfile(
      uid: user.uid,
      email: customerEmail,
      name: customerName,
      phone: savedPhone,
      dateOfBirth: savedDob,
      gender: savedGender,
    );

    await user.updateDisplayName(customerName);
    await _secureStorage.write(key: 'swad_customer_profile_name_v1', value: customerName);
    await _secureStorage.write(key: 'swad_customer_profile_phone_v1', value: savedPhone);
    await _secureStorage.write(key: 'swad_customer_profile_dob_v1', value: savedDob);
    await _secureStorage.write(key: 'swad_customer_profile_gender_v1', value: savedGender);
    await _secureStorage.write(key: 'swad_customer_profile_id_v1', value: customerId);
    await _secureStorage.delete(key: _pendingEmailKey);
    await _secureStorage.delete(key: 'swad_customer_pending_name_v1');
    await _secureStorage.delete(key: 'swad_customer_pending_phone_v1');
    await _secureStorage.delete(key: 'swad_customer_pending_dob_v1');
    await _secureStorage.delete(key: 'swad_customer_pending_gender_v1');
    return customerId;
  }

  Future<void> _retryCloudProfileSave() async {
    final user = _auth.currentUser;
    if (user == null) {
      _showMessage('पहले Gmail सत्यापन पूरा करें।');
      return;
    }
    setState(() => _checkingLink = true);
    try {
      final customerId = await _saveVerifiedCustomerProfile(user);
      if (!mounted) return;
      setState(() => _profileSavePending = false);
      _showMessage('ग्राहक प्रोफ़ाइल सुरक्षित हुई। आपकी ग्राहक आईडी $customerId है।');
      Navigator.pushReplacementNamed(context, '/home');
    } catch (error) {
      debugPrint('Customer cloud profile retry failed: $error');
      _showMessage('प्रोफ़ाइल अभी सुरक्षित नहीं हुई। इंटरनेट और Firestore सेटिंग जाँचकर फिर प्रयास करें।');
    } finally {
      if (mounted) setState(() => _checkingLink = false);
    }
  }

  Future<void> _handleIncomingLink(Uri uri) async {
    if (!mounted || _checkingLink || Firebase.apps.isEmpty) return;
    final link = uri.toString();
    if (!_auth.isSignInWithEmailLink(link)) return;
    setState(() => _checkingLink = true);
    try {
      final savedEmail = await _secureStorage.read(key: _pendingEmailKey);
      final customerEmail = savedEmail ?? email.text.trim().toLowerCase();
      if (customerEmail.isEmpty) {
        _showMessage('सुरक्षा के लिए उसी डिवाइस पर पंजीकृत ईमेल पता दर्ज करें।');
        return;
      }
      final credential = await _auth.signInWithEmailLink(
        email: customerEmail,
        emailLink: link,
      );
      final customerId = await _saveVerifiedCustomerProfile(credential.user!);
      if (!mounted) return;
      setState(() => _profileSavePending = false);
      _showMessage('ईमेल सत्यापन सफल हुआ। आपकी ग्राहक आईडी $customerId है।');
      Navigator.pushReplacementNamed(context, '/home');
    } on FirebaseAuthException catch (error) {
      _showMessage(error.message ?? 'ईमेल सत्यापन पूरा नहीं हो सका।');
    } catch (error) {
      debugPrint('Email-link verification/profile save failed: $error');
      if (_auth.currentUser != null && mounted) {
        setState(() => _profileSavePending = true);
        _showMessage('ईमेल सत्यापित हो गया, लेकिन प्रोफ़ाइल Firestore में सुरक्षित नहीं हुई। सेटिंग जाँचकर नीचे पुनः प्रयास करें।');
      } else {
        _showMessage('ईमेल सत्यापन में समस्या आई। लिंक दोबारा खोलें।');
      }
    } finally {
      if (mounted) setState(() => _checkingLink = false);
    }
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
            const Text('ग्राहक पंजीकरण और Gmail सत्यापन', textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.emerald, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('अपना नाम, मोबाइल, जन्मतिथि, जेंडर और ईमेल भरें। सत्यापन लिंक केवल ईमेल पर आएगी; मोबाइल OTP नहीं आएगा।', textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.muted, fontSize: 13)),
            const SizedBox(height: 24),
            TextField(controller: name, textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'पूरा नाम', prefixIcon: Icon(Icons.person_outline_rounded))),
            const SizedBox(height: 14),
            TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly], textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: '10 अंकों का मोबाइल नंबर',
                prefixIcon: Icon(Icons.phone_iphone_rounded), prefixText: '+91  ', counterText: '')),
            const SizedBox(height: 14),
            InkWell(
              onTap: _pickDateOfBirth,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'जन्मतिथि', prefixIcon: Icon(Icons.calendar_month_outlined)),
                child: Text(_dateOfBirth == null ? 'जन्मतिथि चुनें' : _formatDate(_dateOfBirth!)),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _gender,
              decoration: const InputDecoration(labelText: 'जेंडर', prefixIcon: Icon(Icons.person_outline_rounded)),
              items: const [
                DropdownMenuItem(value: 'महिला', child: Text('महिला')),
                DropdownMenuItem(value: 'पुरुष', child: Text('पुरुष')),
                DropdownMenuItem(value: 'अन्य', child: Text('अन्य')),
                DropdownMenuItem(value: 'बताना नहीं चाहते', child: Text('बताना नहीं चाहते')),
              ],
              onChanged: (value) => setState(() => _gender = value),
            ),
            const SizedBox(height: 14),
            TextField(controller: email, keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _sendEmailLink(),
              decoration: const InputDecoration(labelText: 'Gmail / ईमेल पता', prefixIcon: Icon(Icons.email_outlined))),
            const SizedBox(height: 8),
            if (_linkSent)
              const Text('लिंक भेज दी गई है। अपने ईमेल ऐप में वही लिंक खोलें; सत्यापन इसी डिवाइस पर पूरा होगा।',
                style: TextStyle(fontSize: 12, color: AppTheme.emerald, fontWeight: FontWeight.w700)),
            if (_checkingLink)
              const Padding(padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(child: CircularProgressIndicator())),
            if (_profileSavePending) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _checkingLink ? null : _retryCloudProfileSave,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: const Text('ग्राहक प्रोफ़ाइल फिर से सुरक्षित करें'),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _sendingLink || _checkingLink ? null : _sendEmailLink,
              icon: _sendingLink ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.mark_email_read_outlined),
              label: Text(_sendingLink ? 'लिंक भेजी जा रही है…' : 'Gmail सत्यापन लिंक भेजें')),
            const SizedBox(height: 8),
            const Text('अभी असली ग्राहक खाता बनाने के लिए Firebase Console में Email Link sign-in चालू होना आवश्यक है।',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 72, height: 72, color: Colors.white,
                        child: catalogueDishAsset(line.item.name) != null
                            ? Image.asset(catalogueDishAsset(line.item.name)!, fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27))
                            : line.item.imageUrl.trim().isNotEmpty
                                ? Image.network(line.item.imageUrl, fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27))
                                : const Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27),
                      ),
                    ),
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
  int _step = 0;

  @override
  void dispose() {
    name.dispose(); phone.dispose(); address.dispose(); landmark.dispose(); pincode.dispose();
    super.dispose();
  }

  void _error(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label, prefixIcon: Icon(icon, color: AppTheme.emerald),
    isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    filled: true, fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
  );

  void _next() {
    if (_step == 0) {
      if (name.text.trim().isEmpty) return _error('कृपया अपना नाम लिखें।');
      if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone.text.trim())) return _error('कृपया सही 10 अंकों का मोबाइल नंबर लिखें।');
      setState(() => _step = 1);
      return;
    }
    final fullAddress = address.text.trim();
    final pin = pincode.text.trim();
    if (fullAddress.length < 8) return _error('कृपया पूरा डिलीवरी पता लिखें।');
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin)) return _error('कृपया सही 6 अंकों का पिन कोड लिखें।');
    final completeAddress = [
      name.text.trim(), '+91 ${phone.text.trim()}', fullAddress,
      if (landmark.text.trim().isNotEmpty) 'लैंडमार्क: ${landmark.text.trim()}',
      'पिन कोड: $pin',
    ].join(', ');
    Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentPreviewScreen(address: completeAddress)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('डिलीवरी पता'),
      bottom: const HaridwarWelcomePoster(title: 'आपका भोजन, आपके ठिकाने तक', subtitle: 'डिलीवरी की जानकारी दो छोटे चरणों में भरें।'),
    ),
    resizeToAvoidBottomInset: true,
    body: SafeArea(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
          child: Row(children: [
            Expanded(child: LinearProgressIndicator(value: _step == 0 ? .5 : 1, minHeight: 5, borderRadius: BorderRadius.circular(8))),
            const SizedBox(width: 10),
            Text('${_step + 1}/2', style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w800)),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            child: _step == 0
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.person_pin_circle_rounded, color: AppTheme.emerald, size: 44),
                    const SizedBox(height: 6),
                    const Text('ग्राहक की जानकारी', textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.forest, fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 18),
                    TextField(controller: name, textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration('पूरा नाम', Icons.person_outline_rounded)),
                    const SizedBox(height: 14),
                    TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly], textInputAction: TextInputAction.done,
                      decoration: _decoration('मोबाइल नंबर', Icons.phone_iphone_rounded).copyWith(prefixText: '+91  ', counterText: '')),
                    const SizedBox(height: 12),
                    const Text('आपकी जानकारी इस प्रीव्यू प्रक्रिया में ही उपयोग होगी।',
                      textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 11)),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.location_on_rounded, color: AppTheme.emerald, size: 44),
                    const SizedBox(height: 6),
                    const Text('डिलीवरी लोकेशन', textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.forest, fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 16),
                    TextField(controller: address, minLines: 2, maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: _decoration('मकान नंबर, गली, क्षेत्र और शहर', Icons.home_outlined).copyWith(alignLabelWithHint: true)),
                    const SizedBox(height: 12),
                    TextField(controller: landmark, textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration('लैंडमार्क (वैकल्पिक)', Icons.place_outlined)),
                    const SizedBox(height: 12),
                    TextField(controller: pincode, keyboardType: TextInputType.number, maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _decoration('6 अंकों का पिन कोड', Icons.markunread_mailbox_outlined).copyWith(counterText: '')),
                    const SizedBox(height: 12),
                    const Text('पता सर्वर पर सेव नहीं होता; यह केवल प्रीव्यू के लिए है।',
                      textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 11)),
                  ],
                ),
          ),
        ),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: Row(children: [
            if (_step == 1) Expanded(child: OutlinedButton.icon(
              onPressed: () => setState(() => _step = 0),
              icon: const Icon(Icons.arrow_back_rounded), label: const Text('पिछला चरण'))),
            if (_step == 1) const SizedBox(width: 10),
            Expanded(child: ElevatedButton.icon(
              onPressed: _next,
              icon: Icon(_step == 0 ? Icons.arrow_forward_rounded : Icons.account_balance_wallet_rounded),
              label: Text(_step == 0 ? 'आगे बढ़ें' : 'पेमेंट पर जाएँ'))),
          ]),
        )),
      ]),
    )
  );
}

class PaymentPreviewScreen extends StatefulWidget {
  const PaymentPreviewScreen({super.key, required this.address});
  final String address;
  @override
  State<PaymentPreviewScreen> createState() => _PaymentPreviewScreenState();
}

class _PaymentPreviewScreenState extends State<PaymentPreviewScreen> {
  static const _defaultUpiId = '9877839519@upi';
  static const _upiKey = 'swad_payment_upi_id_v1';
  String upiId = _defaultUpiId;
  final utr = TextEditingController();
  String? screenshotPath;
  int _step = 0;
  Uint8List? _qrBytes;
  static const _qrKey = 'swad_payment_qr_image_v1';
  static const _qrStorage = FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _loadQr();
    _loadUpiId();
  }

  Future<void> _loadUpiId() async {
    try {
      final value = await _qrStorage.read(key: _upiKey);
      if (value != null && mounted) setState(() => upiId = value);
    } catch (_) {}
  }

  Future<void> _editUpiId() async {
    final controller = TextEditingController(text: upiId);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('UPI ID बदलें'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'UPI ID'),
          autocorrect: false,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द करें')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('सेव करें')),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    if (!RegExp(r'^[A-Za-z0-9._-]+@[A-Za-z0-9.-]+
    try {
      final value = await _qrStorage.read(key: _qrKey);
      if (value != null && mounted) {
        setState(() => _qrBytes = base64Decode(value));
      }
    } catch (_) {
      // Do not show a possibly invalid bundled payment code.
    }
  }

  Future<void> _chooseQr() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.length > 2000000) throw const FormatException('Image too large');
      await _qrStorage.write(key: _qrKey, value: base64Encode(bytes));
      if (!mounted) return;
      setState(() => _qrBytes = bytes);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR फोटो इस डिवाइस पर सेव हो गई। स्कैन करके प्राप्तकर्ता जाँचें।')),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR फोटो सेव नहीं हुई। छोटी फोटो से दोबारा प्रयास करें।')),
      );
    }
  }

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

  void _submit() {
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
      appBar: AppBar(title: const Text('UPI भुगतान'),
        bottom: const HaridwarWelcomePoster(title: 'सहज भुगतान का अनुभव', subtitle: 'भुगतान के चरण पूरे करें।')),
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Icon(Icons.verified_user_outlined, color: AppTheme.gold, size: 26),
              const SizedBox(width: 10),
              Expanded(child: Text(_step == 0 ? '1 • UPI भुगतान' : '2 • भुगतान का प्रमाण',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17))),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
          child: Row(children: [
            Expanded(child: LinearProgressIndicator(value: _step == 0 ? .5 : 1, minHeight: 5, borderRadius: BorderRadius.circular(8))),
            const SizedBox(width: 10),
            Text('${_step + 1}/2', style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w800)),
          ]),
        ),
        Expanded(child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: _step == 0
            ? Column(children: [
                const Text('भुगतान योग्य राशि', style: TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800)),
                Text('₹${amount.toStringAsFixed(2)}', style: const TextStyle(color: AppTheme.emerald, fontSize: 28, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Expanded(child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border)),
                  child: _qrBytes == null
                    ? const Center(child: Text('अपना असली UPI QR फोटो जोड़ें',
                        textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted)))
                    : Image.memory(_qrBytes!, fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(child: Text('QR फोटो दोबारा चुनें'))),
                )),
                const SizedBox(height: 7),
                TextButton.icon(onPressed: _chooseQr,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(_qrBytes == null ? 'अपना QR फोटो लगाएँ' : 'QR फोटो बदलें')),
                const Text('QR स्कैन करें या UPI ऐप से भुगतान करें',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                SelectableText(upiId, style: const TextStyle(color: AppTheme.emerald, fontSize: 15, fontWeight: FontWeight.w900)),
                TextButton.icon(onPressed: _editUpiId, icon: const Icon(Icons.edit_outlined), label: const Text('UPI ID बदलें')),
                TextButton.icon(onPressed: _openUpiApp,
                  icon: const Icon(Icons.account_balance_wallet_outlined), label: const Text('UPI ऐप से भुगतान करें')),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Icon(Icons.receipt_long_rounded, color: AppTheme.emerald, size: 45),
                const SizedBox(height: 8),
                const Text('भुगतान का प्रमाण', textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.forest, fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),
                TextField(controller: utr, keyboardType: TextInputType.number, maxLength: 20,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'UTR / Transaction Number',
                    prefixIcon: Icon(Icons.receipt_long_rounded), helperText: 'भुगतान पूरा होने के बाद UTR दर्ज करें।', counterText: '')),
                const SizedBox(height: 10),
                OutlinedButton.icon(onPressed: _chooseScreenshot, icon: const Icon(Icons.upload_file_rounded),
                  label: Text(screenshotPath == null ? 'पेमेंट स्क्रीनशॉट चुनें' : 'स्क्रीनशॉट चुना गया')),
                if (screenshotPath != null) ...[
                  const SizedBox(height: 8),
                  Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(screenshotPath!), fit: BoxFit.contain))),
                ] else const Spacer(),
                const Text('भुगतान की पुष्टि UTR और बैंक रिकॉर्ड के मिलान के बाद ही होगी।',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 11)),
              ]),
        )),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: Row(children: [
            if (_step == 1) Expanded(child: OutlinedButton.icon(
              onPressed: () => setState(() => _step = 0),
              icon: const Icon(Icons.arrow_back_rounded), label: const Text('पिछला चरण'))),
            if (_step == 1) const SizedBox(width: 10),
            Expanded(child: ElevatedButton.icon(
              onPressed: () {
                if (_step == 0) {
                  setState(() => _step = 1);
                } else {
                  _submit();
                }
              },
              icon: Icon(_step == 0 ? Icons.arrow_forward_rounded : Icons.check_circle_outline_rounded),
              label: Text(_step == 0 ? 'आगे बढ़ें' : 'भुगतान विवरण जमा करें'))),
          ]),
        )),
      ])),
    );
  }
}

).hasMatch(value)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया सही UPI ID दर्ज करें।')));
      return;
    }
    try {
      await _qrStorage.write(key: _upiKey, value: value);
      if (!mounted) return;
      setState(() => upiId = value);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('UPI ID इस डिवाइस पर सेव हो गई। प्राप्तकर्ता जाँचें।')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('UPI ID सेव नहीं हुई।')));
    }
  }

  Future<void> _loadQr() async {
    try {
      final value = await _qrStorage.read(key: _qrKey);
      if (value != null && mounted) {
        setState(() => _qrBytes = base64Decode(value));
      }
    } catch (_) {
      // Do not show a possibly invalid bundled payment code.
    }
  }

  Future<void> _chooseQr() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.length > 2000000) throw const FormatException('Image too large');
      await _qrStorage.write(key: _qrKey, value: base64Encode(bytes));
      if (!mounted) return;
      setState(() => _qrBytes = bytes);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR फोटो इस डिवाइस पर सेव हो गई। स्कैन करके प्राप्तकर्ता जाँचें।')),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR फोटो सेव नहीं हुई। छोटी फोटो से दोबारा प्रयास करें।')),
      );
    }
  }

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

  void _submit() {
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
      appBar: AppBar(title: const Text('UPI भुगतान'),
        bottom: const HaridwarWelcomePoster(title: 'सहज भुगतान का अनुभव', subtitle: 'भुगतान के चरण पूरे करें।')),
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Icon(Icons.verified_user_outlined, color: AppTheme.gold, size: 26),
              const SizedBox(width: 10),
              Expanded(child: Text(_step == 0 ? '1 • UPI भुगतान' : '2 • भुगतान का प्रमाण',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17))),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
          child: Row(children: [
            Expanded(child: LinearProgressIndicator(value: _step == 0 ? .5 : 1, minHeight: 5, borderRadius: BorderRadius.circular(8))),
            const SizedBox(width: 10),
            Text('${_step + 1}/2', style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w800)),
          ]),
        ),
        Expanded(child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: _step == 0
            ? Column(children: [
                const Text('भुगतान योग्य राशि', style: TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800)),
                Text('₹${amount.toStringAsFixed(2)}', style: const TextStyle(color: AppTheme.emerald, fontSize: 28, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Expanded(child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.border)),
                  child: _qrBytes == null
                    ? const Center(child: Text('अपना असली UPI QR फोटो जोड़ें',
                        textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted)))
                    : Image.memory(_qrBytes!, fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(child: Text('QR फोटो दोबारा चुनें'))),
                )),
                const SizedBox(height: 7),
                TextButton.icon(onPressed: _chooseQr,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(_qrBytes == null ? 'अपना QR फोटो लगाएँ' : 'QR फोटो बदलें')),
                const Text('QR स्कैन करें या UPI ऐप से भुगतान करें',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const SelectableText(upiId, style: TextStyle(color: AppTheme.emerald, fontSize: 15, fontWeight: FontWeight.w900)),
                TextButton.icon(onPressed: _openUpiApp,
                  icon: const Icon(Icons.account_balance_wallet_outlined), label: const Text('UPI ऐप से भुगतान करें')),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Icon(Icons.receipt_long_rounded, color: AppTheme.emerald, size: 45),
                const SizedBox(height: 8),
                const Text('भुगतान का प्रमाण', textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.forest, fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),
                TextField(controller: utr, keyboardType: TextInputType.number, maxLength: 20,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'UTR / Transaction Number',
                    prefixIcon: Icon(Icons.receipt_long_rounded), helperText: 'भुगतान पूरा होने के बाद UTR दर्ज करें।', counterText: '')),
                const SizedBox(height: 10),
                OutlinedButton.icon(onPressed: _chooseScreenshot, icon: const Icon(Icons.upload_file_rounded),
                  label: Text(screenshotPath == null ? 'पेमेंट स्क्रीनशॉट चुनें' : 'स्क्रीनशॉट चुना गया')),
                if (screenshotPath != null) ...[
                  const SizedBox(height: 8),
                  Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(screenshotPath!), fit: BoxFit.contain))),
                ] else const Spacer(),
                const Text('भुगतान की पुष्टि UTR और बैंक रिकॉर्ड के मिलान के बाद ही होगी।',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 11)),
              ]),
        )),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: Row(children: [
            if (_step == 1) Expanded(child: OutlinedButton.icon(
              onPressed: () => setState(() => _step = 0),
              icon: const Icon(Icons.arrow_back_rounded), label: const Text('पिछला चरण'))),
            if (_step == 1) const SizedBox(width: 10),
            Expanded(child: ElevatedButton.icon(
              onPressed: () {
                if (_step == 0) {
                  setState(() => _step = 1);
                } else {
                  _submit();
                }
              },
              icon: Icon(_step == 0 ? Icons.arrow_forward_rounded : Icons.check_circle_outline_rounded),
              label: Text(_step == 0 ? 'आगे बढ़ें' : 'भुगतान विवरण जमा करें'))),
          ]),
        )),
      ])),
    );
  }
}

class OrderReviewScreen extends StatefulWidget {
  const OrderReviewScreen({super.key, required this.address, required this.method, this.paymentScreenshotPath});
  final String address;
  final String method;
  final String? paymentScreenshotPath;

  @override
  State<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends State<OrderReviewScreen> {
  int _step = 0;
  static const int _itemsPerPage = 4;
  int _itemPage = 0;

  @override
  Widget build(BuildContext context) {
    final items = PreviewCart.instance.items.value.values.toList();
    final total = PreviewCart.instance.total;
    final itemCount = items.fold<int>(0, (sum, line) => sum + line.quantity);
    final itemPageCount = (items.length / _itemsPerPage).ceil().clamp(1, 999).toInt();
    if (_itemPage >= itemPageCount) _itemPage = itemPageCount - 1;
    final pageItems = items.skip(_itemPage * _itemsPerPage).take(_itemsPerPage).toList();

    Widget heading(String title, IconData icon) => Row(children: [
      Icon(icon, color: AppTheme.emerald, size: 20),
      const SizedBox(width: 8),
      Expanded(child: Text(title, style: const TextStyle(
        color: AppTheme.forest, fontSize: 15, fontWeight: FontWeight.w900))),
    ]);

    Widget infoCard(String title, IconData icon, String value) => Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppTheme.gold.withOpacity(.28))),
      child: Padding(padding: const EdgeInsets.all(13), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(title, icon),
          const SizedBox(height: 8),
          Expanded(child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Text(value, maxLines: 5, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.4)),
          )),
        ],
      )),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('ऑर्डर की समीक्षा'),
        bottom: const HaridwarWelcomePoster(
          title: 'आपकी पसंद का अंतिम पड़ाव',
          subtitle: 'विवरण जाँचने के लिए छोटे पेजों में आगे बढ़ें।',
        ),
      ),
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(children: [
            Expanded(child: LinearProgressIndicator(
              value: _step == 0 ? .5 : 1,
              minHeight: 5,
              borderRadius: BorderRadius.circular(8),
            )),
            const SizedBox(width: 10),
            Text(_step == 0 ? '1/2' : '2/2',
              style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w800)),
          ]),
        ),
        Expanded(child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 6, 15, 8),
          child: _step == 0
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(children: [
                    const Icon(Icons.receipt_long_rounded, color: AppTheme.gold, size: 30),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('आपकी पसंद, एक नज़र में',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                      Text('$itemCount आइटम • कुल ₹${total.toStringAsFixed(2)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ])),
                    const Text('PREVIEW', style: TextStyle(color: AppTheme.gold,
                      fontSize: 9, fontWeight: FontWeight.w900)),
                  ]),
                ),
                const SizedBox(height: 10),
                Expanded(child: infoCard('डिलीवरी की जानकारी',
                  Icons.location_on_outlined, widget.address)),
                const SizedBox(height: 10),
                Expanded(child: infoCard('भुगतान विवरण',
                  Icons.account_balance_wallet_outlined, widget.method)),
                if (widget.paymentScreenshotPath != null) ...[
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.image_outlined, color: AppTheme.emerald, size: 18),
                    const SizedBox(width: 7),
                    const Expanded(child: Text('भुगतान स्क्रीनशॉट संलग्न है',
                      style: TextStyle(color: AppTheme.muted, fontSize: 11))),
                    ClipRRect(borderRadius: BorderRadius.circular(7),
                      child: Image.file(File(widget.paymentScreenshotPath!), width: 42, height: 42, fit: BoxFit.cover)),
                  ]),
                ],
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                heading('आपका ऑर्डर', Icons.shopping_bag_outlined),
                const SizedBox(height: 5),
                Text('आइटम पेज ${_itemPage + 1}/$itemPageCount',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
                const SizedBox(height: 7),
                Expanded(child: pageItems.isEmpty
                  ? const Center(child: Text('कार्ट में कोई आइटम नहीं है।'))
                  : Column(children: pageItems.map((line) => Expanded(
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13),
                          side: BorderSide(color: AppTheme.gold.withOpacity(.25))),
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                          child: Row(children: [
                            const Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 21),
                            const SizedBox(width: 9),
                            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(line.item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w800, fontSize: 12)),
                                Text('₹${line.item.price.toStringAsFixed(2)} × ${line.quantity}',
                                  style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
                              ])),
                            Text('₹${line.total.toStringAsFixed(2)}',
                              style: const TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w900, fontSize: 12)),
                          ]),
                        ),
                      ),
                    )).toList()),
                ),
                if (itemPageCount > 1) Row(children: [
                  Expanded(child: OutlinedButton(
                    onPressed: _itemPage == 0 ? null : () => setState(() => _itemPage--),
                    child: const Text('पिछले आइटम'),
                  )),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text('${_itemPage + 1}/$itemPageCount',
                      style: const TextStyle(color: AppTheme.muted, fontSize: 11))),
                  Expanded(child: OutlinedButton(
                    onPressed: _itemPage + 1 >= itemPageCount ? null : () => setState(() => _itemPage++),
                    child: const Text('अगले आइटम'),
                  )),
                ]),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppTheme.cream, borderRadius: BorderRadius.circular(14)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('कुल राशि', style: TextStyle(color: AppTheme.forest, fontWeight: FontWeight.w900)),
                    Text('₹${total.toStringAsFixed(2)}',
                      style: const TextStyle(color: AppTheme.emerald, fontSize: 19, fontWeight: FontWeight.w900)),
                  ]),
                ),
                const SizedBox(height: 7),
                const Text('यह अभी स्क्रीन-फ्लो प्रीव्यू है; वास्तविक ऑर्डर या भुगतान पुष्टि नहीं होती।',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 10)),
              ]),
        )),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 5, 15, 10),
          child: Row(children: [
            if (_step == 1) Expanded(child: OutlinedButton.icon(
              onPressed: () => setState(() => _step = 0),
              icon: const Icon(Icons.arrow_back_rounded), label: const Text('पिछला पेज'))),
            if (_step == 1) const SizedBox(width: 9),
            Expanded(child: ElevatedButton.icon(
              onPressed: () async {
                if (_step == 0) {
                  setState(() { _step = 1; _itemPage = 0; });
                  return;
                }
                await CustomerOrderHistoryStore.instance.savePreviewOrder(
                  address: widget.address,
                  paymentNote: widget.method,
                  lines: items,
                  total: total,
                );
                if (!context.mounted) return;
                PreviewCart.instance.clear();
                Navigator.pushAndRemoveUntil(context,
                  MaterialPageRoute(builder: (_) => const PreviewFinishedScreen()),
                  (route) => route.isFirst);
              },
              icon: Icon(_step == 0 ? Icons.arrow_forward_rounded : Icons.check_circle_outline_rounded),
              label: Text(_step == 0 ? 'ऑर्डर देखें' : 'प्रीव्यू पूरा करें'),
            )),
          ]),
        )),
      ])),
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
