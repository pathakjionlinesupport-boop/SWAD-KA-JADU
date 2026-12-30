import '../widgets/product_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
import '../widgets/brand_identity.dart';
import '../widgets/home_components.dart';
import '../services/menu_item_store.dart';
import '../services/catalogue_defaults.dart';
import '../services/customer_profile_store.dart';
import '../services/auth_link_inbox.dart';
import '../services/customer_order_submission_service.dart';
import '../services/device_location_service.dart';
import '../widgets/payment_details_panel.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/service_brand_poster.dart';
import '../widgets/food_city_access_gate.dart';
import '../utils/service_localization.dart';
import '../utils/email_address.dart';
import 'map_location_picker_screen.dart';

class CartLine {
  CartLine({required this.item, required this.quantity});
  final MenuItem item;
  final int quantity;
  double get total => item.salePrice * quantity;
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
  CustomerPreviewOrder({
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
        items: (json['items'] as List<dynamic>? ?? [])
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
        'price': line.item.salePrice,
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
  static const _secureStorage = FlutterSecureStorage();
  static const _pendingEmailKey = 'swad_customer_pending_email_v1';
  final _auth = FirebaseAuth.instance;
  StreamSubscription<Uri>? _linkSubscription;
  bool _loginMode = false;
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

  Future<void> _sendEmailLink() async {
    final customerName = name.text.trim();
    final mobile = phone.text.trim();
    final customerEmail = EmailAddress.normalize(email.text);
    if (!EmailAddress.isValid(customerEmail) ||
        (!_loginMode &&
            (customerName.isEmpty ||
                !RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile)))) {
      _showMessage(!EmailAddress.isValid(customerEmail)
          ? 'ईमेल पता सही प्रारूप में लिखें, जैसे name@gmail.com।'
          : 'पूरा नाम और सही 10 अंकों का मोबाइल भरें।');
      return;
    }
    if (Firebase.apps.isEmpty) {
      _showMessage('सेवा अभी उपलब्ध नहीं है। कृपया कुछ देर बाद प्रयास करें।');
      return;
    }
    setState(() { _sendingLink = true; _linkSent = false; });
    try {
      await _secureStorage.write(key: _pendingEmailKey, value: customerEmail);
      if (!_loginMode) {
        await _secureStorage.write(key: 'swad_customer_pending_name_v1', value: customerName);
        await _secureStorage.write(key: 'swad_customer_pending_phone_v1', value: mobile);
        await _secureStorage.write(key: 'swad_customer_pending_dob_v1', value: '');
        await _secureStorage.write(key: 'swad_customer_pending_gender_v1', value: '');
      } else {
        await _secureStorage.delete(key: 'swad_customer_pending_name_v1');
        await _secureStorage.delete(key: 'swad_customer_pending_phone_v1');
        await _secureStorage.delete(key: 'swad_customer_pending_dob_v1');
        await _secureStorage.delete(key: 'swad_customer_pending_gender_v1');
      }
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
      _showMessage(_loginMode
        ? 'लॉगिन लिंक आपके Gmail पर भेज दी गई है। उसी ईमेल से लिंक खोलें।'
        : 'सत्यापन लिंक आपके Gmail पर भेज दी गई है। उसी ईमेल से लिंक खोलें।');
    } on FirebaseAuthException catch (error) {
      debugPrint('Customer email-link send failed: ${error.code}: ${error.message}');
      final message = switch (error.code) {
        'invalid-email' => 'Firebase ने ईमेल पते को अमान्य बताया। ईमेल दोबारा जाँचें।',
        'too-many-requests' => 'बहुत अधिक प्रयास हुए हैं। कुछ समय बाद फिर कोशिश करें।',
        'network-request-failed' => 'इंटरनेट कनेक्शन के कारण लिंक नहीं भेजी जा सकी।',
        'operation-not-allowed' => 'Firebase में Email Link लॉगिन बंद है। Auth सेटिंग जाँचनी होगी।',
        'unauthorized-domain' => 'Firebase में यह लिंक डोमेन अधिकृत नहीं है। Auth डोमेन सेटिंग जाँचनी होगी।',
        'quota-exceeded' => 'Firebase की ईमेल भेजने की सीमा पूरी हो गई है। बाद में प्रयास करें।',
        _ => (error.message?.trim().isNotEmpty ?? false)
            ? error.message!.trim()
            : 'Firebase त्रुटि: ${error.code}',
      };
      _showMessage(message);
    } catch (error) {
      debugPrint('Customer email-link send failed: $error');
      _showMessage('लिंक नहीं भेजी जा सकी। असली त्रुटि: $error');
    } finally {
      if (mounted) setState(() => _sendingLink = false);
    }
  }

  Future<void> _restorePendingProfileSaveState() async {
    if (Firebase.apps.isEmpty || _auth.currentUser == null) return;
    final pendingEmail = await _secureStorage.read(key: _pendingEmailKey);
    final pendingName = await _secureStorage.read(key: 'swad_customer_pending_name_v1');
    if (pendingEmail != null && pendingName != null && mounted) {
      setState(() => _profileSavePending = true);
    }
  }

  Future<void> _clearPendingRegistration() async {
    for (final key in [
      _pendingEmailKey,
      'swad_customer_pending_name_v1',
      'swad_customer_pending_phone_v1',
      'swad_customer_pending_dob_v1',
      'swad_customer_pending_gender_v1',
    ]) {
      await _secureStorage.delete(key: key);
    }
  }

  Future<String> _saveVerifiedCustomerProfile(User user) async {
    final customerEmail = await _secureStorage.read(key: _pendingEmailKey) ?? user.email ?? '';
    final customerName = await _secureStorage.read(key: 'swad_customer_pending_name_v1') ?? name.text.trim();
    final savedPhone = await _secureStorage.read(key: 'swad_customer_pending_phone_v1');
    if (customerEmail.isEmpty || customerName.isEmpty || savedPhone == null || savedPhone.isEmpty) {
      throw StateError('पंजीकरण की जानकारी अधूरी है।');
    }
    final customerId = await CustomerProfileStore.instance.createOrGetProfile(
      uid: user.uid,
      email: customerEmail,
      name: customerName,
      phone: savedPhone,
      dateOfBirth: '',
      gender: '',
    );
    await user.updateDisplayName(customerName);
    await _secureStorage.write(key: 'swad_customer_profile_name_v1', value: customerName);
    await _secureStorage.write(key: 'swad_customer_profile_phone_v1', value: savedPhone);
    await _secureStorage.write(key: 'swad_customer_profile_id_v1', value: customerId);
    await _clearPendingRegistration();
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
      await _saveVerifiedCustomerProfile(user);
      if (!mounted) return;
      setState(() => _profileSavePending = false);
      _showMessage('आपका खाता सुरक्षित है। सदस्यता और प्रोफाइल पहले की तरह उपलब्ध हैं।');
      Navigator.pushReplacementNamed(context, '/home');
    } catch (error) {
      debugPrint('Customer profile save retry failed: $error');
      _showMessage('प्रोफाइल सुरक्षित नहीं हुई। इंटरनेट जाँचकर फिर प्रयास करें।');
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
      final customerEmail = EmailAddress.normalize(await _secureStorage.read(key: _pendingEmailKey) ??
        email.text);
      if (customerEmail.isEmpty) {
        _showMessage('सुरक्षा के लिए अपना वही Gmail पता भरें जिस पर लिंक आया है।');
        return;
      }
      final credential = await _auth.signInWithEmailLink(email: customerEmail, emailLink: link);
      final user = credential.user!;
      if (_loginMode || await _secureStorage.read(key: 'swad_customer_pending_name_v1') == null) {
        final profile = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
        if (!profile.exists) {
          await _auth.signOut();
          await _secureStorage.delete(key: _pendingEmailKey);
          _showMessage('इस Gmail से पुराना ग्राहक खाता नहीं मिला। नया खाता बनाने के लिए पंजीकरण चुनें।');
          return;
        }
        final data = profile.data() ?? <String, dynamic>{};
        final existingName = (data['name'] ?? user.displayName ?? '').toString();
        final existingPhone = (data['phone'] ?? '').toString();
        if (existingName.isNotEmpty) {
          await user.updateDisplayName(existingName);
          await _secureStorage.write(key: 'swad_customer_profile_name_v1', value: existingName);
        }
        if (existingPhone.isNotEmpty) {
          await _secureStorage.write(key: 'swad_customer_profile_phone_v1', value: existingPhone);
        }
        final number = data['customerNumber'];
        if (number is int && number > 0) {
          await _secureStorage.write(key: 'swad_customer_profile_id_v1',
            value: 'SSG-CUS-${number.toString().padLeft(6, '0')}');
        }
        await _secureStorage.delete(key: _pendingEmailKey);
        if (!mounted) return;
        _showMessage('लॉगिन सफल हुआ। आपका पुराना खाता और सदस्यता कार्ड खुल गया है।');
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        final customerId = await _saveVerifiedCustomerProfile(user);
        if (!mounted) return;
        setState(() => _profileSavePending = false);
        _showMessage('पंजीकरण पूरा हुआ। आपकी ग्राहक आईडी $customerId है।');
        Navigator.pushReplacementNamed(context, '/home');
      }
    } on FirebaseAuthException catch (error) {
      _showMessage(error.message ?? 'Gmail सत्यापन पूरा नहीं हो सका।');
    } catch (error) {
      debugPrint('Email-link verification failed: $error');
      if (_auth.currentUser != null && mounted) {
        setState(() => _profileSavePending = true);
        _showMessage('ईमेल सत्यापित हुआ, लेकिन प्रोफाइल सुरक्षित नहीं हुई। नीचे फिर प्रयास करें।');
      } else {
        _showMessage('लॉगिन में समस्या आई। लिंक दोबारा खोलें।');
      }
    } finally {
      if (mounted) setState(() => _checkingLink = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF082F24),
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF0D4935), Color(0xFF082F24)]),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppTheme.gold, width: 1.3),
            boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
              decoration: BoxDecoration(
                color: const Color(0xFF0A382A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.gold.withOpacity(.6)),
              ),
              child: Column(children: [
                Container(width: 66, height: 66,
                  decoration: const BoxDecoration(color: Color(0xFFFFD978), shape: BoxShape.circle),
                  child: BrandEmblem(size: 58)),
                const SizedBox(height: 10),
                Text(Localizations.localeOf(context).languageCode == 'en' ? 'SEVA SANGAM' : 'सेवा संगम',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFFFD978), fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: .5)),
                const SizedBox(height: 5),
                Text(_loginMode
                  ? serviceText(context, 'अपने पुराने खाते में सुरक्षित रूप से प्रवेश करें')
                  : serviceText(context, 'नया ग्राहक खाता बनाएँ'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: _sendingLink || _checkingLink ? null : () => setState(() {
                _loginMode = !_loginMode;
                _linkSent = false;
              }),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFFD978),
                side: const BorderSide(color: Color(0xFFFFD978), width: 1.2),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(_loginMode
                ? serviceText(context, 'नया खाता बनाएँ')
                : serviceText(context, 'पहले से खाता है? लॉगिन करें'),
                style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 16),
            if (!_loginMode) ...[
              TextField(controller: name, textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: serviceText(context, 'पूरा नाम'), prefixIcon: const Icon(Icons.person_outline_rounded))),
              const SizedBox(height: 12),
              TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly], textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: serviceText(context, 'मोबाइल नंबर'), prefixIcon: const Icon(Icons.phone_iphone_rounded), prefixText: '+91  ', counterText: '')),
              const SizedBox(height: 12),
            ],
            TextField(controller: email, keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _sendEmailLink(),
              decoration: InputDecoration(labelText: 'Gmail', prefixIcon: const Icon(Icons.email_outlined))),
            if (_linkSent) ...[
              const SizedBox(height: 12),
              Text(_loginMode
                ? serviceText(context, 'Gmail में आई लॉगिन लिंक खोलें। आपका पुराना खाता ही खुलेगा।')
                : serviceText(context, 'Gmail में आई सत्यापन लिंक खोलें।'),
                style: const TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w700)),
            ],
            if (_checkingLink) const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(child: CircularProgressIndicator(color: Color(0xFFFFD978))),
            ),
            if (_profileSavePending) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _checkingLink ? null : _retryCloudProfileSave,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: Text(serviceText(context, 'प्रोफाइल फिर से सुरक्षित करें')),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(height: 56, child: ElevatedButton.icon(
              onPressed: _sendingLink || _checkingLink ? null : _sendEmailLink,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD978),
                foregroundColor: const Color(0xFF082F24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 8,
              ),
              icon: _sendingLink
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.mark_email_read_rounded),
              label: Text(_sendingLink
                ? serviceText(context, 'लिंक भेजी जा रही है…')
                : _loginMode ? serviceText(context, 'लॉगिन लिंक भेजें') : serviceText(context, 'Gmail सत्यापन लिंक भेजें'),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            )),
          ]),
        ),
      ),
    ))),
  );
}

class CartScreen extends StatelessWidget {
  CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!FoodCityAccessGate.isOrderAllowed) {
      return Scaffold(
        appBar: AppBar(title: Text(serviceText(context, 'आपका कार्ट'))),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.location_off_rounded, size: 48, color: Colors.orange),
            const SizedBox(height: 14),
            const FoodServiceAvailabilityNotice(),
          ]),
        )),
      );
    }
    return Scaffold(
    appBar: AppBar(
      title: Text(serviceText(context, 'आपका कार्ट')),
      actions: [
        const CustomerChatAction(),
        ValueListenableBuilder<Map<String, CartLine>>(
          valueListenable: PreviewCart.instance.items,
          builder: (context, lines, _) => lines.isEmpty
            ? const SizedBox.shrink()
            : TextButton.icon(onPressed: PreviewCart.instance.clear,
                icon: Icon(Icons.delete_outline_rounded), label: Text(serviceText(context, 'खाली करें'))),
        ),
      ],
    
      bottom: HaridwarWelcomePoster(title: serviceText(context, 'यात्रा की थकान मिटाएँ'), subtitle: serviceText(context, 'आपकी पसंद का शुद्ध शाकाहारी भोजन।'))),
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
                  child: Icon(Icons.shopping_bag_outlined, size: 52, color: AppTheme.emerald)),
                SizedBox(height: 22),
                Text(serviceText(context, 'आपका कार्ट अभी खाली है'), textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 21, fontWeight: FontWeight.w900)),
                SizedBox(height: 8),
                Text(serviceText(context, 'मेन्यू से अपने पसंदीदा व्यंजन चुनें और यहाँ जोड़ें।'),
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.5)),
                SizedBox(height: 22),
                ElevatedButton.icon(onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.restaurant_menu_rounded), label: Text(serviceText(context, 'मेन्यू देखें'))),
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
                const ServiceBrandPoster(brand: 'food', compact: true),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [AppTheme.forest, AppTheme.emerald],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(22)),
                  child: Row(children: [
                    Icon(Icons.shopping_bag_rounded, color: AppTheme.gold, size: 32),
                    SizedBox(width: 13),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(serviceText(context, 'आपकी पसंद, एक जगह'),
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                      SizedBox(height: 4),
                      Text('$itemCount ${serviceText(context, 'आइटम')} · ${entries.length} ${serviceText(context, 'अलग व्यंजन')}',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ])),
                  ]),
                ),
                SizedBox(height: 16),
                ...entries.map((line) => Container(
                  margin: const EdgeInsets.only(bottom: 11),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.28)),
                    boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.045),
                      blurRadius: 12, offset: Offset(0, 4))]),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 72, height: 72, color: Colors.white,
                        child: catalogueDishAsset(line.item.name) != null
                            ? Image.asset(catalogueDishAsset(line.item.name)!, fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27))
                            : line.item.imageUrl.trim().isNotEmpty
                                ? productImage(line.item.imageUrl, fallback: Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27))
                                : Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(line.item.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w800, fontSize: 14)),
                      SizedBox(height: 5),
                      Text('₹${line.item.salePrice.toStringAsFixed(2)} ${serviceText(context, 'प्रति आइटम')}',
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
                      SizedBox(height: 4),
                      Text('₹${line.total.toStringAsFixed(2)}',
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald), fontWeight: FontWeight.w900, fontSize: 15)),
                    ])),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(24)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(visualDensity: VisualDensity.compact,
                          constraints: BoxConstraints(minWidth: 34, minHeight: 34),
                          onPressed: () => PreviewCart.instance.remove(line.item),
                          icon: Icon(Icons.remove_rounded, size: 19, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
                        Text('${line.quantity}', style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
                        IconButton(visualDensity: VisualDensity.compact,
                          constraints: BoxConstraints(minWidth: 34, minHeight: 34),
                          onPressed: () => PreviewCart.instance.add(line.item),
                          icon: Icon(Icons.add_rounded, size: 19, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
                      ]),
                    ),
                  ]),
                )),
                SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.38))),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(serviceText(context, 'कुल राशि'),
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 16, fontWeight: FontWeight.w800)),
                    Text('₹${total.toStringAsFixed(2)}',
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald), fontSize: 22, fontWeight: FontWeight.w900)),
                  ]),
                ),
              ],
            ),
          ),
          SafeArea(top: false, child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor,
              boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.08),
                blurRadius: 14, offset: Offset(0, -4))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => DeliveryAddressScreen())),
                icon: Icon(Icons.arrow_forward_rounded),
                label: Text(serviceText(context, 'GPS लोकेशन और पेमेंट आगे बढ़ाएँ'))),
            ]),
          )),
        ]);
      },
    ),
  );
  }
}

class DeliveryAddressScreen extends StatefulWidget {
  DeliveryAddressScreen({super.key});
  @override
  State<DeliveryAddressScreen> createState() => _DeliveryAddressScreenState();
}

class _DeliveryAddressScreenState extends State<DeliveryAddressScreen> {
  String _customerName = '';
  String _customerPhone = '';
  DeliveryLocation? _location;
  bool _locating = false;
  bool _profileLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRegisteredCustomerDetails());
    WidgetsBinding.instance.addPostFrameCallback((_) => _getGpsLocation());
  }

  Future<void> _loadRegisteredCustomerDetails() async {
    final user = FirebaseAuth.instance.currentUser;
    String registeredName = '';
    String registeredPhone = '';
    if (user != null && Firebase.apps.isNotEmpty) {
      try {
        final profile = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
        final data = profile.data();
        registeredName = (data?['name'] as String? ?? '').trim();
        registeredPhone = (data?['phone'] as String? ?? '').trim();
      } catch (error) {
        debugPrint('Customer profile cloud read failed; using secure local profile: $error');
      }
    }
    // Keep the existing encrypted signup-profile fallback for offline or
    // temporarily unavailable Firestore. Never replace a valid cloud value.
    const storage = FlutterSecureStorage();
    registeredName = registeredName.isNotEmpty
        ? registeredName
        : (await storage.read(key: 'swad_customer_profile_name_v1') ?? '').trim();
    registeredPhone = registeredPhone.isNotEmpty
        ? registeredPhone
        : (await storage.read(key: 'swad_customer_profile_phone_v1') ?? '').trim();
    if (!mounted) return;
    setState(() {
      _customerName = registeredName;
      _customerPhone = registeredPhone;
      _profileLoading = false;
    });
  }

  void _error(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _getGpsLocation() async {
    if (mounted) setState(() => _locating = true);
    try {
      final point = await DeviceLocationService.current();
      if (mounted) setState(() => _location = point);
    } catch (error) {
      if (mounted) _error(error is StateError ? error.message : 'GPS लोकेशन नहीं मिल सकी।');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _chooseOnMap() async {
    final point = await Navigator.push<DeliveryLocation>(
      context,
      MaterialPageRoute(builder: (_) => MapLocationPickerScreen(
        initialLocation: _location,
        allowSelection: true,
        title: serviceText(context, 'डिलीवरी की GPS लोकेशन'),
      )),
    );
    if (point != null && mounted) setState(() => _location = point);
  }

  Future<void> _next() async {
    if (_profileLoading) return _error('आपकी प्रोफाइल लोड हो रही है। एक क्षण रुकें।');
    if (_customerName.isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_customerPhone)) {
      await _loadRegisteredCustomerDetails();
    }
    if (_customerName.isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_customerPhone)) {
      return _error('आपके साइन-अप अकाउंट में नाम या मोबाइल नंबर उपलब्ध नहीं है। प्रोफाइल अपडेट करें।');
    }
    if (_location == null) {
      return _error('डिलीवरी के लिए GPS लोकेशन जरूरी है। लोकेशन प्राप्त करें।');
    }
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentPreviewScreen(
      address: _location!.address,
      latitude: _location!.latitude,
      longitude: _location!.longitude,
      customerName: _customerName,
      customerPhone: _customerPhone,
    )));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(serviceText(context, 'डिलीवरी लोकेशन')),
      actions: const [CustomerChatAction()],
      bottom: HaridwarWelcomePoster(
        title: serviceText(context, 'आपका भोजन, आपके वास्तविक ठिकाने तक'),
        subtitle: serviceText(context, 'डिलीवरी का स्थान मोबाइल GPS से लिया जाएगा।'),
      ),
    ),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
      children: [
        Icon(Icons.my_location_rounded, color: AppTheme.emerald, size: 44),
        SizedBox(height: 8),
        Text(serviceText(context, 'डिलीवरी की लोकेशन'), textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 18, fontWeight: FontWeight.w900)),
        SizedBox(height: 14),
        if (_profileLoading) LinearProgressIndicator(),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withOpacity(.45))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.my_location_rounded, color: AppTheme.emerald),
              SizedBox(width: 8),
              Expanded(child: Text(serviceText(context, 'आपकी डिलीवरी लोकेशन'), style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900))),
            ]),
            SizedBox(height: 8),
            if (_locating) LinearProgressIndicator(),
            Text(_location?.address ?? serviceText(context, 'GPS लोकेशन प्राप्त की जा रही है। मोबाइल की Location चालू रखें।'),
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
            SizedBox(height: 10),
            OutlinedButton.icon(onPressed: _locating ? null : _getGpsLocation,
              icon: Icon(Icons.refresh_rounded), label: Text(serviceText(context, 'GPS दोबारा प्राप्त करें'))),
            OutlinedButton.icon(onPressed: _chooseOnMap,
              icon: Icon(Icons.map_outlined), label: Text(serviceText(context, 'GPS लोकेशन नक्शे पर देखें'))),
            Text(serviceText(context, 'नाम और मोबाइल नंबर आपके साइन-अप अकाउंट से अपने-आप लिए जाएँगे। पता लिखने की जरूरत नहीं है.'),
              textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
          ]),
        ),
        SizedBox(height: 18),
        ElevatedButton.icon(onPressed: _next,
          icon: Icon(Icons.account_balance_wallet_rounded),
          label: Text(serviceText(context, 'पेमेंट पर जाएँ')),
          style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50))),
      ],
    )),
  );
}

class PaymentPreviewScreen extends StatefulWidget {
  PaymentPreviewScreen({super.key, required this.address, required this.latitude, required this.longitude, required this.customerName, required this.customerPhone});
  final String address;
  final double latitude;
  final double longitude;
  final String customerName;
  final String customerPhone;
  @override
  State<PaymentPreviewScreen> createState() => _PaymentPreviewScreenState();
}

class _PaymentPreviewScreenState extends State<PaymentPreviewScreen> {
  String upiId = '';
  String payeeName = 'ANUPAM KUMAR PATHAK';
  final utr = TextEditingController();
  String? screenshotPath;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _paymentSubscription;

  @override
  void initState() {
    super.initState();
    _watchPaymentSettings();
  }

  void _watchPaymentSettings() {
    _paymentSubscription = FirebaseFirestore.instance.doc('paymentSettings/current').snapshots().listen(
      (doc) {
        final data = doc.data();
        if (!mounted) return;
        final id = data?['upiId'];
        final name = data?['payeeName'];
        setState(() {
          upiId = id is String ? id.trim() : '';
          payeeName = name is String && name.trim().isNotEmpty ? name.trim() : 'ANUPAM KUMAR PATHAK';
        });
      },
      onError: (Object error) {
        if (mounted) setState(() {
          upiId = '';
        });
      },
    );
  }

  @override
  void dispose() { _paymentSubscription?.cancel(); utr.dispose(); super.dispose(); }

  Future<void> _openUpiApp() async {
    if (upiId.isEmpty) return;
    final amount = PreviewCart.instance.total.toStringAsFixed(2);
    final uri = Uri(scheme: 'upi', host: 'pay', queryParameters: {
      'pa': upiId, 'pn': payeeName, 'am': amount, 'cu': 'INR',
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(serviceText(context, 'UPI ऐप नहीं खुला। QR कोड स्कैन करके भुगतान करें।'))),
      );
    }
  }

  Future<void> _chooseScreenshot() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 1280, maxHeight: 1280);
    if (image != null && mounted) setState(() => screenshotPath = image.path);
  }

  void _submit() {
    if (!RegExp(r'^[A-Za-z0-9-]{8,40}$').hasMatch(utr.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'कृपया सही UPI UTR / PayPal Transaction Reference दर्ज करें।'))));
      return;
    }
    if (screenshotPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'भुगतान का स्क्रीनशॉट चुनना जरूरी है।'))));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) =>
      OrderReviewScreen(address: widget.address, latitude: widget.latitude, longitude: widget.longitude, customerName: widget.customerName, customerPhone: widget.customerPhone, utr: utr.text.trim(), method: 'UPI / PayPal • Transaction Ref: ${utr.text.trim()}', paymentScreenshotPath: screenshotPath)));
  }

  @override
  Widget build(BuildContext context) {
    final amount = PreviewCart.instance.total;
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'UPI भुगतान')), actions: const [CustomerChatAction()],
        bottom: HaridwarWelcomePoster(title: serviceText(context, 'सहज भुगतान का अनुभव'), subtitle: serviceText(context, 'भुगतान के चरण पूरे करें।'))),
      body: SafeArea(child: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const ServiceBrandPoster(brand: 'food', compact: true),
            // Show the actual catalogue discount before payment. The UPI amount
            // remains the same cart total used by the order review.
            Card(child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(Localizations.localeOf(context).languageCode == 'en'
                    ? 'Order savings' : 'ऑर्डर की बचत',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                for (final line in PreviewCart.instance.items.value.values)
                  if (line.item.discountPercent > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text('${line.item.name} × ${line.quantity}: '
                        '₹${(line.item.price * line.quantity).toStringAsFixed(2)} → '
                        '₹${line.total.toStringAsFixed(2)} '
                        '(${line.item.discountPercent}% off)'),
                    ),
                Text(Localizations.localeOf(context).languageCode == 'en'
                    ? 'Total saved: ₹${PreviewCart.instance.items.value.values.fold<double>(0, (sum, line) => sum + (line.item.price * line.quantity - line.total)).toStringAsFixed(2)}'
                    : 'कुल बचत: ₹${PreviewCart.instance.items.value.values.fold<double>(0, (sum, line) => sum + (line.item.price * line.quantity - line.total)).toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(Localizations.localeOf(context).languageCode == 'en'
                    ? 'Total payable: ₹${amount.toStringAsFixed(2)}'
                    : 'कुल भुगतान: ₹${amount.toStringAsFixed(2)}'),
              ]),
            )),
            const SizedBox(height: 8),
            PaymentDetailsPanel(amount: amount,
              onPayWithUpi: upiId.isEmpty ? null : _openUpiApp),
            const SizedBox(height: 16),
            TextField(controller: utr, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.characters, maxLength: 40,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]'))],
              decoration: InputDecoration(labelText: 'UPI UTR / PayPal Transaction Reference',
                prefixIcon: Icon(Icons.receipt_long_rounded),
                helperText: serviceText(context, 'भुगतान पूरा होने के बाद UTR दर्ज करें।'), counterText: '')),
            const SizedBox(height: 10),
            OutlinedButton.icon(onPressed: _chooseScreenshot, icon: const Icon(Icons.upload_file_rounded),
              label: Text(serviceText(context, screenshotPath == null ? 'पेमेंट स्क्रीनशॉट चुनें' : 'स्क्रीनशॉट चुना गया'))),
            if (screenshotPath != null) ...[
              const SizedBox(height: 8),
              SizedBox(height: 150, child: ClipRRect(borderRadius: BorderRadius.circular(12),
                child: Image.file(File(screenshotPath!), fit: BoxFit.contain))),
            ],
            const SizedBox(height: 8),
            Text(serviceText(context, 'भुगतान की पुष्टि UTR और बैंक रिकॉर्ड के मिलान के बाद ही होगी।'),
              textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
          ]),
        )),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: SizedBox(width: double.infinity, child: ElevatedButton.icon(
            onPressed: () { FocusScope.of(context).unfocus(); _submit(); },
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: Text(serviceText(context, 'भुगतान विवरण जमा करें')))),
        )),
      ])),
    );
  }
}

class OrderReviewScreen extends StatefulWidget {
  OrderReviewScreen({super.key, required this.address, required this.latitude, required this.longitude, required this.customerName, required this.customerPhone, required this.utr, required this.method, this.paymentScreenshotPath});
  final String address;
  final double latitude;
  final double longitude;
  final String customerName;
  final String customerPhone;
  final String utr;
  final String method;
  final String? paymentScreenshotPath;

  @override
  State<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends State<OrderReviewScreen> {
  bool _submitting = false;
  late final String _submissionOrderId = FirebaseFirestore.instance.collection('orders').doc().id;
  @override
  Widget build(BuildContext context) {
    final items = PreviewCart.instance.items.value.values.toList();
    final total = PreviewCart.instance.total;
    final itemCount = items.fold<int>(0, (sum, line) => sum + line.quantity);
    Widget section(String title, Widget child) => Card(
      child: Padding(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8), child,
        ],
      )),
    );
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'ऑर्डर की समीक्षा')), actions: const [CustomerChatAction()]),
      body: SafeArea(child: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(12), children: [
          const ServiceBrandPoster(brand: 'food', compact: true),
          section(serviceText(context, 'डिलीवरी की जानकारी'), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.customerName), Text(widget.customerPhone), Text(widget.address),
          ])),
          section(serviceText(context, 'भुगतान विवरण'), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.method),
            if (widget.paymentScreenshotPath != null) ...[
              const SizedBox(height: 8),
              Text(serviceText(context, 'भुगतान स्क्रीनशॉट संलग्न है')),
              Image.file(File(widget.paymentScreenshotPath!), height: 120,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Text(serviceText(context, 'स्क्रीनशॉट नहीं खुला। कृपया भुगतान स्क्रीन पर वापस जाकर फिर चुनें।'))),
            ],
          ])),
          section(serviceText(context, 'आपका ऑर्डर') + ' • $itemCount ' + serviceText(context, 'आइटम'), Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in items)
                Padding(padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text('${line.item.name} × ${line.quantity}  •  ₹${line.total.toStringAsFixed(2)}')),
              const Divider(),
              Text(serviceText(context, 'कुल राशि') + ' ₹${total.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          )),
          Text(serviceText(context, 'भुगतान की पुष्टि एडमिन द्वारा होगी।'), textAlign: TextAlign.center),
        ])),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: ElevatedButton.icon(
              onPressed: _submitting ? null : () async {
                if (_submitting) return;
                setState(() => _submitting = true);
                try {
                  final orderId = await CustomerOrderSubmissionService.submit(
                    customerName: widget.customerName,
                    customerPhone: widget.customerPhone,
                    deliveryAddress: widget.address,
                    deliveryLatitude: widget.latitude,
                    deliveryLongitude: widget.longitude,
                    utr: widget.utr,
                    items: items.map((line) => {
                      'name': line.item.name,
                      'price': line.item.salePrice,
                      'quantity': line.quantity,
                      'lineTotal': line.total,
                    }).toList(),
                    total: total,
                    screenshotPath: widget.paymentScreenshotPath!,
                    orderId: _submissionOrderId,
                  );
                  if (!context.mounted) return;
                  PreviewCart.instance.clear();
                  Navigator.pushAndRemoveUntil(context,
                    MaterialPageRoute(builder: (_) => OrderSubmittedScreen(orderId: orderId)),
                    (route) => route.isFirst);
                } on FirebaseException catch (error) {
                  debugPrint('Order submission Firebase failure: ${error.code}: ${error.message}');
                  if (context.mounted) {
                    final message = switch (error.code) {
                      'permission-denied' => 'ऑर्डर सेव करने की Firebase अनुमति में समस्या है। कृपया एडमिन से सेटिंग जाँच करवाएँ।',
                      'unavailable' || 'deadline-exceeded' => 'Firebase सर्वर से संपर्क नहीं हो पाया। आपका कार्ट सुरक्षित है; नेटवर्क ठीक होने पर फिर प्रयास करें।',
                      'resource-exhausted' => 'भुगतान स्क्रीनशॉट या ऑर्डर डेटा सीमा से बड़ा है। छोटा स्क्रीनशॉट चुनकर फिर प्रयास करें।',
                      'unauthenticated' => 'आपका लॉगिन सत्र समाप्त हो गया है। दोबारा लॉगिन करें।',
                      _ => 'ऑर्डर सेव नहीं हुआ (Firebase: ${error.code})। आपका कार्ट सुरक्षित है; फिर प्रयास करें।',
                    };
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                  }
                } catch (error) {
                  debugPrint('Order submission failed: $error');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error is StateError ? error.message : serviceText(context, 'ऑर्डर जमा नहीं हुआ। आपका कार्ट सुरक्षित है; कृपया फिर प्रयास करें।'))),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _submitting = false);
                }
              },
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(serviceText(context, _submitting ? 'ऑर्डर जमा हो रहा है…' : 'वास्तविक ऑर्डर जमा करें')),
            )),
          ]),
        )),
      ])),
    );
  }
}

class OrderSubmittedScreen extends StatelessWidget {
  OrderSubmittedScreen({super.key, required this.orderId});
  final String orderId;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'ऑर्डर जमा हुआ')), actions: const [CustomerChatAction()]),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.check_circle, size: 78, color: AppTheme.emerald),
      Text(serviceText(context, 'आपका ऑर्डर सफलतापूर्वक जमा हो गया है'), textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
      SizedBox(height: 10),
      SelectableText(serviceText(context, 'ऑर्डर आईडी: ') + orderId),
      SizedBox(height: 8),
      Text(serviceText(context, 'आपका UTR और भुगतान स्क्रीनशॉट सुरक्षित रूप से जमा हुआ है। भुगतान की पुष्टि एडमिन द्वारा की जाएगी।'), textAlign: TextAlign.center),
      SizedBox(height: 18),
      ElevatedButton(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), child: Text(serviceText(context, 'मुख्य मेनू पर जाएँ'))),
    ]))),
  );
}

class PreviewFinishedScreen extends StatelessWidget {
  PreviewFinishedScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(serviceText(context, 'प्रीव्यू पूरा')),
      bottom: HaridwarWelcomePoster(title: serviceText(context, 'हरिद्वार में आपका स्वागत बना रहे'), subtitle: serviceText(context, 'स्वाद, सेवा और स्नेह के लिए धन्यवाद।'))),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.check_circle, size: 78, color: AppTheme.emerald),
      Text(serviceText(context, 'स्क्रीन फ्लो पूरा हुआ!'), style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
      Text(serviceText(context, 'यह टेस्ट था। कोई वास्तविक ऑर्डर या भुगतान नहीं हुआ।'), textAlign: TextAlign.center),
      ElevatedButton(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), child: Text(serviceText(context, 'मुख्य मेनू पर जाएँ'))),
    ]))),
  );
}).hasMatch(mobile)))) {
      _showMessage(!EmailAddress.isValid(customerEmail)
        ? 'ईमेल पता सही प्रारूप में लिखें, जैसे name@gmail.com।'
        : 'पूरा नाम और सही 10 अंकों का मोबाइल भरें।');
      return;
    }
    if (Firebase.apps.isEmpty) {
      _showMessage('सेवा अभी उपलब्ध नहीं है। कृपया कुछ देर बाद प्रयास करें।');
      return;
    }
    setState(() { _sendingLink = true; _linkSent = false; });
    try {
      await _secureStorage.write(key: _pendingEmailKey, value: customerEmail);
      if (!_loginMode) {
        await _secureStorage.write(key: 'swad_customer_pending_name_v1', value: customerName);
        await _secureStorage.write(key: 'swad_customer_pending_phone_v1', value: mobile);
        await _secureStorage.write(key: 'swad_customer_pending_dob_v1', value: '');
        await _secureStorage.write(key: 'swad_customer_pending_gender_v1', value: '');
      } else {
        await _secureStorage.delete(key: 'swad_customer_pending_name_v1');
        await _secureStorage.delete(key: 'swad_customer_pending_phone_v1');
        await _secureStorage.delete(key: 'swad_customer_pending_dob_v1');
        await _secureStorage.delete(key: 'swad_customer_pending_gender_v1');
      }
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
      _showMessage(_loginMode
        ? 'लॉगिन लिंक आपके Gmail पर भेज दी गई है। उसी ईमेल से लिंक खोलें।'
        : 'सत्यापन लिंक आपके Gmail पर भेज दी गई है। उसी ईमेल से लिंक खोलें।');
    } on FirebaseAuthException catch (error) {
      _showMessage(error.message ?? 'Gmail लिंक नहीं भेजी जा सकी।');
    } catch (error) {
      debugPrint('Customer email-link send failed: $error');
      _showMessage('लिंक भेजने में समस्या आई। इंटरनेट जाँचकर फिर प्रयास करें।');
    } finally {
      if (mounted) setState(() => _sendingLink = false);
    }
  }

  Future<void> _restorePendingProfileSaveState() async {
    if (Firebase.apps.isEmpty || _auth.currentUser == null) return;
    final pendingEmail = await _secureStorage.read(key: _pendingEmailKey);
    final pendingName = await _secureStorage.read(key: 'swad_customer_pending_name_v1');
    if (pendingEmail != null && pendingName != null && mounted) {
      setState(() => _profileSavePending = true);
    }
  }

  Future<void> _clearPendingRegistration() async {
    for (final key in [
      _pendingEmailKey,
      'swad_customer_pending_name_v1',
      'swad_customer_pending_phone_v1',
      'swad_customer_pending_dob_v1',
      'swad_customer_pending_gender_v1',
    ]) {
      await _secureStorage.delete(key: key);
    }
  }

  Future<String> _saveVerifiedCustomerProfile(User user) async {
    final customerEmail = await _secureStorage.read(key: _pendingEmailKey) ?? user.email ?? '';
    final customerName = await _secureStorage.read(key: 'swad_customer_pending_name_v1') ?? name.text.trim();
    final savedPhone = await _secureStorage.read(key: 'swad_customer_pending_phone_v1');
    if (customerEmail.isEmpty || customerName.isEmpty || savedPhone == null || savedPhone.isEmpty) {
      throw StateError('पंजीकरण की जानकारी अधूरी है।');
    }
    final customerId = await CustomerProfileStore.instance.createOrGetProfile(
      uid: user.uid,
      email: customerEmail,
      name: customerName,
      phone: savedPhone,
      dateOfBirth: '',
      gender: '',
    );
    await user.updateDisplayName(customerName);
    await _secureStorage.write(key: 'swad_customer_profile_name_v1', value: customerName);
    await _secureStorage.write(key: 'swad_customer_profile_phone_v1', value: savedPhone);
    await _secureStorage.write(key: 'swad_customer_profile_id_v1', value: customerId);
    await _clearPendingRegistration();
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
      await _saveVerifiedCustomerProfile(user);
      if (!mounted) return;
      setState(() => _profileSavePending = false);
      _showMessage('आपका खाता सुरक्षित है। सदस्यता और प्रोफाइल पहले की तरह उपलब्ध हैं।');
      Navigator.pushReplacementNamed(context, '/home');
    } catch (error) {
      debugPrint('Customer profile save retry failed: $error');
      _showMessage('प्रोफाइल सुरक्षित नहीं हुई। इंटरनेट जाँचकर फिर प्रयास करें।');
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
      final customerEmail = (await _secureStorage.read(key: _pendingEmailKey) ??
        email.text.trim()).toLowerCase();
      if (customerEmail.isEmpty) {
        _showMessage('सुरक्षा के लिए अपना वही Gmail पता भरें जिस पर लिंक आया है।');
        return;
      }
      final credential = await _auth.signInWithEmailLink(email: customerEmail, emailLink: link);
      final user = credential.user!;
      if (_loginMode || await _secureStorage.read(key: 'swad_customer_pending_name_v1') == null) {
        final profile = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
        if (!profile.exists) {
          await _auth.signOut();
          await _secureStorage.delete(key: _pendingEmailKey);
          _showMessage('इस Gmail से पुराना ग्राहक खाता नहीं मिला। नया खाता बनाने के लिए पंजीकरण चुनें।');
          return;
        }
        final data = profile.data() ?? <String, dynamic>{};
        final existingName = (data['name'] ?? user.displayName ?? '').toString();
        final existingPhone = (data['phone'] ?? '').toString();
        if (existingName.isNotEmpty) {
          await user.updateDisplayName(existingName);
          await _secureStorage.write(key: 'swad_customer_profile_name_v1', value: existingName);
        }
        if (existingPhone.isNotEmpty) {
          await _secureStorage.write(key: 'swad_customer_profile_phone_v1', value: existingPhone);
        }
        final number = data['customerNumber'];
        if (number is int && number > 0) {
          await _secureStorage.write(key: 'swad_customer_profile_id_v1',
            value: 'SSG-CUS-${number.toString().padLeft(6, '0')}');
        }
        await _secureStorage.delete(key: _pendingEmailKey);
        if (!mounted) return;
        _showMessage('लॉगिन सफल हुआ। आपका पुराना खाता और सदस्यता कार्ड खुल गया है।');
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        final customerId = await _saveVerifiedCustomerProfile(user);
        if (!mounted) return;
        setState(() => _profileSavePending = false);
        _showMessage('पंजीकरण पूरा हुआ। आपकी ग्राहक आईडी $customerId है।');
        Navigator.pushReplacementNamed(context, '/home');
      }
    } on FirebaseAuthException catch (error) {
      _showMessage(error.message ?? 'Gmail सत्यापन पूरा नहीं हो सका।');
    } catch (error) {
      debugPrint('Email-link verification failed: $error');
      if (_auth.currentUser != null && mounted) {
        setState(() => _profileSavePending = true);
        _showMessage('ईमेल सत्यापित हुआ, लेकिन प्रोफाइल सुरक्षित नहीं हुई। नीचे फिर प्रयास करें।');
      } else {
        _showMessage('लॉगिन में समस्या आई। लिंक दोबारा खोलें।');
      }
    } finally {
      if (mounted) setState(() => _checkingLink = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF082F24),
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF0D4935), Color(0xFF082F24)]),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppTheme.gold, width: 1.3),
            boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
              decoration: BoxDecoration(
                color: const Color(0xFF0A382A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.gold.withOpacity(.6)),
              ),
              child: Column(children: [
                Container(width: 66, height: 66,
                  decoration: const BoxDecoration(color: Color(0xFFFFD978), shape: BoxShape.circle),
                  child: BrandEmblem(size: 58)),
                const SizedBox(height: 10),
                Text(Localizations.localeOf(context).languageCode == 'en' ? 'SEVA SANGAM' : 'सेवा संगम',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFFFD978), fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: .5)),
                const SizedBox(height: 5),
                Text(_loginMode
                  ? serviceText(context, 'अपने पुराने खाते में सुरक्षित रूप से प्रवेश करें')
                  : serviceText(context, 'नया ग्राहक खाता बनाएँ'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: _sendingLink || _checkingLink ? null : () => setState(() {
                _loginMode = !_loginMode;
                _linkSent = false;
              }),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFFD978),
                side: const BorderSide(color: Color(0xFFFFD978), width: 1.2),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(_loginMode
                ? serviceText(context, 'नया खाता बनाएँ')
                : serviceText(context, 'पहले से खाता है? लॉगिन करें'),
                style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 16),
            if (!_loginMode) ...[
              TextField(controller: name, textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: serviceText(context, 'पूरा नाम'), prefixIcon: const Icon(Icons.person_outline_rounded))),
              const SizedBox(height: 12),
              TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly], textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: serviceText(context, 'मोबाइल नंबर'), prefixIcon: const Icon(Icons.phone_iphone_rounded), prefixText: '+91  ', counterText: '')),
              const SizedBox(height: 12),
            ],
            TextField(controller: email, keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _sendEmailLink(),
              decoration: InputDecoration(labelText: 'Gmail', prefixIcon: const Icon(Icons.email_outlined))),
            if (_linkSent) ...[
              const SizedBox(height: 12),
              Text(_loginMode
                ? serviceText(context, 'Gmail में आई लॉगिन लिंक खोलें। आपका पुराना खाता ही खुलेगा।')
                : serviceText(context, 'Gmail में आई सत्यापन लिंक खोलें।'),
                style: const TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w700)),
            ],
            if (_checkingLink) const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(child: CircularProgressIndicator(color: Color(0xFFFFD978))),
            ),
            if (_profileSavePending) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _checkingLink ? null : _retryCloudProfileSave,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: Text(serviceText(context, 'प्रोफाइल फिर से सुरक्षित करें')),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(height: 56, child: ElevatedButton.icon(
              onPressed: _sendingLink || _checkingLink ? null : _sendEmailLink,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFD978),
                foregroundColor: const Color(0xFF082F24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 8,
              ),
              icon: _sendingLink
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.mark_email_read_rounded),
              label: Text(_sendingLink
                ? serviceText(context, 'लिंक भेजी जा रही है…')
                : _loginMode ? serviceText(context, 'लॉगिन लिंक भेजें') : serviceText(context, 'Gmail सत्यापन लिंक भेजें'),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            )),
          ]),
        ),
      ),
    ))),
  );
}

class CartScreen extends StatelessWidget {
  CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!FoodCityAccessGate.isOrderAllowed) {
      return Scaffold(
        appBar: AppBar(title: Text(serviceText(context, 'आपका कार्ट'))),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.location_off_rounded, size: 48, color: Colors.orange),
            const SizedBox(height: 14),
            const FoodServiceAvailabilityNotice(),
          ]),
        )),
      );
    }
    return Scaffold(
    appBar: AppBar(
      title: Text(serviceText(context, 'आपका कार्ट')),
      actions: [
        const CustomerChatAction(),
        ValueListenableBuilder<Map<String, CartLine>>(
          valueListenable: PreviewCart.instance.items,
          builder: (context, lines, _) => lines.isEmpty
            ? const SizedBox.shrink()
            : TextButton.icon(onPressed: PreviewCart.instance.clear,
                icon: Icon(Icons.delete_outline_rounded), label: Text(serviceText(context, 'खाली करें'))),
        ),
      ],
    
      bottom: HaridwarWelcomePoster(title: serviceText(context, 'यात्रा की थकान मिटाएँ'), subtitle: serviceText(context, 'आपकी पसंद का शुद्ध शाकाहारी भोजन।'))),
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
                  child: Icon(Icons.shopping_bag_outlined, size: 52, color: AppTheme.emerald)),
                SizedBox(height: 22),
                Text(serviceText(context, 'आपका कार्ट अभी खाली है'), textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 21, fontWeight: FontWeight.w900)),
                SizedBox(height: 8),
                Text(serviceText(context, 'मेन्यू से अपने पसंदीदा व्यंजन चुनें और यहाँ जोड़ें।'),
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), height: 1.5)),
                SizedBox(height: 22),
                ElevatedButton.icon(onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.restaurant_menu_rounded), label: Text(serviceText(context, 'मेन्यू देखें'))),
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
                const ServiceBrandPoster(brand: 'food', compact: true),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [AppTheme.forest, AppTheme.emerald],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(22)),
                  child: Row(children: [
                    Icon(Icons.shopping_bag_rounded, color: AppTheme.gold, size: 32),
                    SizedBox(width: 13),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(serviceText(context, 'आपकी पसंद, एक जगह'),
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                      SizedBox(height: 4),
                      Text('$itemCount ${serviceText(context, 'आइटम')} · ${entries.length} ${serviceText(context, 'अलग व्यंजन')}',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ])),
                  ]),
                ),
                SizedBox(height: 16),
                ...entries.map((line) => Container(
                  margin: const EdgeInsets.only(bottom: 11),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.28)),
                    boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.045),
                      blurRadius: 12, offset: Offset(0, 4))]),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 72, height: 72, color: Colors.white,
                        child: catalogueDishAsset(line.item.name) != null
                            ? Image.asset(catalogueDishAsset(line.item.name)!, fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27))
                            : line.item.imageUrl.trim().isNotEmpty
                                ? productImage(line.item.imageUrl, fallback: Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27))
                                : Icon(Icons.restaurant_rounded, color: AppTheme.emerald, size: 27),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(line.item.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w800, fontSize: 14)),
                      SizedBox(height: 5),
                      Text('₹${line.item.salePrice.toStringAsFixed(2)} ${serviceText(context, 'प्रति आइटम')}',
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
                      SizedBox(height: 4),
                      Text('₹${line.total.toStringAsFixed(2)}',
                        style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald), fontWeight: FontWeight.w900, fontSize: 15)),
                    ])),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(24)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(visualDensity: VisualDensity.compact,
                          constraints: BoxConstraints(minWidth: 34, minHeight: 34),
                          onPressed: () => PreviewCart.instance.remove(line.item),
                          icon: Icon(Icons.remove_rounded, size: 19, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
                        Text('${line.quantity}', style: TextStyle(fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
                        IconButton(visualDensity: VisualDensity.compact,
                          constraints: BoxConstraints(minWidth: 34, minHeight: 34),
                          onPressed: () => PreviewCart.instance.add(line.item),
                          icon: Icon(Icons.add_rounded, size: 19, color: AppTheme.adaptiveTextColor(AppTheme.emerald))),
                      ]),
                    ),
                  ]),
                )),
                SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.gold.withOpacity(0.38))),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(serviceText(context, 'कुल राशि'),
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 16, fontWeight: FontWeight.w800)),
                    Text('₹${total.toStringAsFixed(2)}',
                      style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.emerald), fontSize: 22, fontWeight: FontWeight.w900)),
                  ]),
                ),
              ],
            ),
          ),
          SafeArea(top: false, child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor,
              boxShadow: [BoxShadow(color: AppTheme.forest.withOpacity(0.08),
                blurRadius: 14, offset: Offset(0, -4))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => DeliveryAddressScreen())),
                icon: Icon(Icons.arrow_forward_rounded),
                label: Text(serviceText(context, 'GPS लोकेशन और पेमेंट आगे बढ़ाएँ'))),
            ]),
          )),
        ]);
      },
    ),
  );
  }
}

class DeliveryAddressScreen extends StatefulWidget {
  DeliveryAddressScreen({super.key});
  @override
  State<DeliveryAddressScreen> createState() => _DeliveryAddressScreenState();
}

class _DeliveryAddressScreenState extends State<DeliveryAddressScreen> {
  String _customerName = '';
  String _customerPhone = '';
  DeliveryLocation? _location;
  bool _locating = false;
  bool _profileLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRegisteredCustomerDetails());
    WidgetsBinding.instance.addPostFrameCallback((_) => _getGpsLocation());
  }

  Future<void> _loadRegisteredCustomerDetails() async {
    final user = FirebaseAuth.instance.currentUser;
    String registeredName = '';
    String registeredPhone = '';
    if (user != null && Firebase.apps.isNotEmpty) {
      try {
        final profile = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
        final data = profile.data();
        registeredName = (data?['name'] as String? ?? '').trim();
        registeredPhone = (data?['phone'] as String? ?? '').trim();
      } catch (error) {
        debugPrint('Customer profile cloud read failed; using secure local profile: $error');
      }
    }
    // Keep the existing encrypted signup-profile fallback for offline or
    // temporarily unavailable Firestore. Never replace a valid cloud value.
    const storage = FlutterSecureStorage();
    registeredName = registeredName.isNotEmpty
        ? registeredName
        : (await storage.read(key: 'swad_customer_profile_name_v1') ?? '').trim();
    registeredPhone = registeredPhone.isNotEmpty
        ? registeredPhone
        : (await storage.read(key: 'swad_customer_profile_phone_v1') ?? '').trim();
    if (!mounted) return;
    setState(() {
      _customerName = registeredName;
      _customerPhone = registeredPhone;
      _profileLoading = false;
    });
  }

  void _error(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _getGpsLocation() async {
    if (mounted) setState(() => _locating = true);
    try {
      final point = await DeviceLocationService.current();
      if (mounted) setState(() => _location = point);
    } catch (error) {
      if (mounted) _error(error is StateError ? error.message : 'GPS लोकेशन नहीं मिल सकी।');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _chooseOnMap() async {
    final point = await Navigator.push<DeliveryLocation>(
      context,
      MaterialPageRoute(builder: (_) => MapLocationPickerScreen(
        initialLocation: _location,
        allowSelection: true,
        title: serviceText(context, 'डिलीवरी की GPS लोकेशन'),
      )),
    );
    if (point != null && mounted) setState(() => _location = point);
  }

  Future<void> _next() async {
    if (_profileLoading) return _error('आपकी प्रोफाइल लोड हो रही है। एक क्षण रुकें।');
    if (_customerName.isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_customerPhone)) {
      await _loadRegisteredCustomerDetails();
    }
    if (_customerName.isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_customerPhone)) {
      return _error('आपके साइन-अप अकाउंट में नाम या मोबाइल नंबर उपलब्ध नहीं है। प्रोफाइल अपडेट करें।');
    }
    if (_location == null) {
      return _error('डिलीवरी के लिए GPS लोकेशन जरूरी है। लोकेशन प्राप्त करें।');
    }
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentPreviewScreen(
      address: _location!.address,
      latitude: _location!.latitude,
      longitude: _location!.longitude,
      customerName: _customerName,
      customerPhone: _customerPhone,
    )));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(serviceText(context, 'डिलीवरी लोकेशन')),
      actions: const [CustomerChatAction()],
      bottom: HaridwarWelcomePoster(
        title: serviceText(context, 'आपका भोजन, आपके वास्तविक ठिकाने तक'),
        subtitle: serviceText(context, 'डिलीवरी का स्थान मोबाइल GPS से लिया जाएगा।'),
      ),
    ),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
      children: [
        Icon(Icons.my_location_rounded, color: AppTheme.emerald, size: 44),
        SizedBox(height: 8),
        Text(serviceText(context, 'डिलीवरी की लोकेशन'), textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 18, fontWeight: FontWeight.w900)),
        SizedBox(height: 14),
        if (_profileLoading) LinearProgressIndicator(),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withOpacity(.45))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.my_location_rounded, color: AppTheme.emerald),
              SizedBox(width: 8),
              Expanded(child: Text(serviceText(context, 'आपकी डिलीवरी लोकेशन'), style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900))),
            ]),
            SizedBox(height: 8),
            if (_locating) LinearProgressIndicator(),
            Text(_location?.address ?? serviceText(context, 'GPS लोकेशन प्राप्त की जा रही है। मोबाइल की Location चालू रखें।'),
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
            SizedBox(height: 10),
            OutlinedButton.icon(onPressed: _locating ? null : _getGpsLocation,
              icon: Icon(Icons.refresh_rounded), label: Text(serviceText(context, 'GPS दोबारा प्राप्त करें'))),
            OutlinedButton.icon(onPressed: _chooseOnMap,
              icon: Icon(Icons.map_outlined), label: Text(serviceText(context, 'GPS लोकेशन नक्शे पर देखें'))),
            Text(serviceText(context, 'नाम और मोबाइल नंबर आपके साइन-अप अकाउंट से अपने-आप लिए जाएँगे। पता लिखने की जरूरत नहीं है.'),
              textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
          ]),
        ),
        SizedBox(height: 18),
        ElevatedButton.icon(onPressed: _next,
          icon: Icon(Icons.account_balance_wallet_rounded),
          label: Text(serviceText(context, 'पेमेंट पर जाएँ')),
          style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50))),
      ],
    )),
  );
}

class PaymentPreviewScreen extends StatefulWidget {
  PaymentPreviewScreen({super.key, required this.address, required this.latitude, required this.longitude, required this.customerName, required this.customerPhone});
  final String address;
  final double latitude;
  final double longitude;
  final String customerName;
  final String customerPhone;
  @override
  State<PaymentPreviewScreen> createState() => _PaymentPreviewScreenState();
}

class _PaymentPreviewScreenState extends State<PaymentPreviewScreen> {
  String upiId = '';
  String payeeName = 'ANUPAM KUMAR PATHAK';
  final utr = TextEditingController();
  String? screenshotPath;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _paymentSubscription;

  @override
  void initState() {
    super.initState();
    _watchPaymentSettings();
  }

  void _watchPaymentSettings() {
    _paymentSubscription = FirebaseFirestore.instance.doc('paymentSettings/current').snapshots().listen(
      (doc) {
        final data = doc.data();
        if (!mounted) return;
        final id = data?['upiId'];
        final name = data?['payeeName'];
        setState(() {
          upiId = id is String ? id.trim() : '';
          payeeName = name is String && name.trim().isNotEmpty ? name.trim() : 'ANUPAM KUMAR PATHAK';
        });
      },
      onError: (Object error) {
        if (mounted) setState(() {
          upiId = '';
        });
      },
    );
  }

  @override
  void dispose() { _paymentSubscription?.cancel(); utr.dispose(); super.dispose(); }

  Future<void> _openUpiApp() async {
    if (upiId.isEmpty) return;
    final amount = PreviewCart.instance.total.toStringAsFixed(2);
    final uri = Uri(scheme: 'upi', host: 'pay', queryParameters: {
      'pa': upiId, 'pn': payeeName, 'am': amount, 'cu': 'INR',
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(serviceText(context, 'UPI ऐप नहीं खुला। QR कोड स्कैन करके भुगतान करें।'))),
      );
    }
  }

  Future<void> _chooseScreenshot() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 55, maxWidth: 1280, maxHeight: 1280);
    if (image != null && mounted) setState(() => screenshotPath = image.path);
  }

  void _submit() {
    if (!RegExp(r'^[A-Za-z0-9-]{8,40}$').hasMatch(utr.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'कृपया सही UPI UTR / PayPal Transaction Reference दर्ज करें।'))));
      return;
    }
    if (screenshotPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'भुगतान का स्क्रीनशॉट चुनना जरूरी है।'))));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) =>
      OrderReviewScreen(address: widget.address, latitude: widget.latitude, longitude: widget.longitude, customerName: widget.customerName, customerPhone: widget.customerPhone, utr: utr.text.trim(), method: 'UPI / PayPal • Transaction Ref: ${utr.text.trim()}', paymentScreenshotPath: screenshotPath)));
  }

  @override
  Widget build(BuildContext context) {
    final amount = PreviewCart.instance.total;
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'UPI भुगतान')), actions: const [CustomerChatAction()],
        bottom: HaridwarWelcomePoster(title: serviceText(context, 'सहज भुगतान का अनुभव'), subtitle: serviceText(context, 'भुगतान के चरण पूरे करें।'))),
      body: SafeArea(child: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const ServiceBrandPoster(brand: 'food', compact: true),
            // Show the actual catalogue discount before payment. The UPI amount
            // remains the same cart total used by the order review.
            Card(child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(Localizations.localeOf(context).languageCode == 'en'
                    ? 'Order savings' : 'ऑर्डर की बचत',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                for (final line in PreviewCart.instance.items.value.values)
                  if (line.item.discountPercent > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text('${line.item.name} × ${line.quantity}: '
                        '₹${(line.item.price * line.quantity).toStringAsFixed(2)} → '
                        '₹${line.total.toStringAsFixed(2)} '
                        '(${line.item.discountPercent}% off)'),
                    ),
                Text(Localizations.localeOf(context).languageCode == 'en'
                    ? 'Total saved: ₹${PreviewCart.instance.items.value.values.fold<double>(0, (sum, line) => sum + (line.item.price * line.quantity - line.total)).toStringAsFixed(2)}'
                    : 'कुल बचत: ₹${PreviewCart.instance.items.value.values.fold<double>(0, (sum, line) => sum + (line.item.price * line.quantity - line.total)).toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(Localizations.localeOf(context).languageCode == 'en'
                    ? 'Total payable: ₹${amount.toStringAsFixed(2)}'
                    : 'कुल भुगतान: ₹${amount.toStringAsFixed(2)}'),
              ]),
            )),
            const SizedBox(height: 8),
            PaymentDetailsPanel(amount: amount,
              onPayWithUpi: upiId.isEmpty ? null : _openUpiApp),
            const SizedBox(height: 16),
            TextField(controller: utr, keyboardType: TextInputType.text, textCapitalization: TextCapitalization.characters, maxLength: 40,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]'))],
              decoration: InputDecoration(labelText: 'UPI UTR / PayPal Transaction Reference',
                prefixIcon: Icon(Icons.receipt_long_rounded),
                helperText: serviceText(context, 'भुगतान पूरा होने के बाद UTR दर्ज करें।'), counterText: '')),
            const SizedBox(height: 10),
            OutlinedButton.icon(onPressed: _chooseScreenshot, icon: const Icon(Icons.upload_file_rounded),
              label: Text(serviceText(context, screenshotPath == null ? 'पेमेंट स्क्रीनशॉट चुनें' : 'स्क्रीनशॉट चुना गया'))),
            if (screenshotPath != null) ...[
              const SizedBox(height: 8),
              SizedBox(height: 150, child: ClipRRect(borderRadius: BorderRadius.circular(12),
                child: Image.file(File(screenshotPath!), fit: BoxFit.contain))),
            ],
            const SizedBox(height: 8),
            Text(serviceText(context, 'भुगतान की पुष्टि UTR और बैंक रिकॉर्ड के मिलान के बाद ही होगी।'),
              textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11)),
          ]),
        )),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: SizedBox(width: double.infinity, child: ElevatedButton.icon(
            onPressed: () { FocusScope.of(context).unfocus(); _submit(); },
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: Text(serviceText(context, 'भुगतान विवरण जमा करें')))),
        )),
      ])),
    );
  }
}

class OrderReviewScreen extends StatefulWidget {
  OrderReviewScreen({super.key, required this.address, required this.latitude, required this.longitude, required this.customerName, required this.customerPhone, required this.utr, required this.method, this.paymentScreenshotPath});
  final String address;
  final double latitude;
  final double longitude;
  final String customerName;
  final String customerPhone;
  final String utr;
  final String method;
  final String? paymentScreenshotPath;

  @override
  State<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends State<OrderReviewScreen> {
  bool _submitting = false;
  late final String _submissionOrderId = FirebaseFirestore.instance.collection('orders').doc().id;
  @override
  Widget build(BuildContext context) {
    final items = PreviewCart.instance.items.value.values.toList();
    final total = PreviewCart.instance.total;
    final itemCount = items.fold<int>(0, (sum, line) => sum + line.quantity);
    Widget section(String title, Widget child) => Card(
      child: Padding(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8), child,
        ],
      )),
    );
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'ऑर्डर की समीक्षा')), actions: const [CustomerChatAction()]),
      body: SafeArea(child: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(12), children: [
          const ServiceBrandPoster(brand: 'food', compact: true),
          section(serviceText(context, 'डिलीवरी की जानकारी'), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.customerName), Text(widget.customerPhone), Text(widget.address),
          ])),
          section(serviceText(context, 'भुगतान विवरण'), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.method),
            if (widget.paymentScreenshotPath != null) ...[
              const SizedBox(height: 8),
              Text(serviceText(context, 'भुगतान स्क्रीनशॉट संलग्न है')),
              Image.file(File(widget.paymentScreenshotPath!), height: 120,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Text(serviceText(context, 'स्क्रीनशॉट नहीं खुला। कृपया भुगतान स्क्रीन पर वापस जाकर फिर चुनें।'))),
            ],
          ])),
          section(serviceText(context, 'आपका ऑर्डर') + ' • $itemCount ' + serviceText(context, 'आइटम'), Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in items)
                Padding(padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text('${line.item.name} × ${line.quantity}  •  ₹${line.total.toStringAsFixed(2)}')),
              const Divider(),
              Text(serviceText(context, 'कुल राशि') + ' ₹${total.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          )),
          Text(serviceText(context, 'भुगतान की पुष्टि एडमिन द्वारा होगी।'), textAlign: TextAlign.center),
        ])),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: ElevatedButton.icon(
              onPressed: _submitting ? null : () async {
                if (_submitting) return;
                setState(() => _submitting = true);
                try {
                  final orderId = await CustomerOrderSubmissionService.submit(
                    customerName: widget.customerName,
                    customerPhone: widget.customerPhone,
                    deliveryAddress: widget.address,
                    deliveryLatitude: widget.latitude,
                    deliveryLongitude: widget.longitude,
                    utr: widget.utr,
                    items: items.map((line) => {
                      'name': line.item.name,
                      'price': line.item.salePrice,
                      'quantity': line.quantity,
                      'lineTotal': line.total,
                    }).toList(),
                    total: total,
                    screenshotPath: widget.paymentScreenshotPath!,
                    orderId: _submissionOrderId,
                  );
                  if (!context.mounted) return;
                  PreviewCart.instance.clear();
                  Navigator.pushAndRemoveUntil(context,
                    MaterialPageRoute(builder: (_) => OrderSubmittedScreen(orderId: orderId)),
                    (route) => route.isFirst);
                } on FirebaseException catch (error) {
                  debugPrint('Order submission Firebase failure: ${error.code}: ${error.message}');
                  if (context.mounted) {
                    final message = switch (error.code) {
                      'permission-denied' => 'ऑर्डर सेव करने की Firebase अनुमति में समस्या है। कृपया एडमिन से सेटिंग जाँच करवाएँ।',
                      'unavailable' || 'deadline-exceeded' => 'Firebase सर्वर से संपर्क नहीं हो पाया। आपका कार्ट सुरक्षित है; नेटवर्क ठीक होने पर फिर प्रयास करें।',
                      'resource-exhausted' => 'भुगतान स्क्रीनशॉट या ऑर्डर डेटा सीमा से बड़ा है। छोटा स्क्रीनशॉट चुनकर फिर प्रयास करें।',
                      'unauthenticated' => 'आपका लॉगिन सत्र समाप्त हो गया है। दोबारा लॉगिन करें।',
                      _ => 'ऑर्डर सेव नहीं हुआ (Firebase: ${error.code})। आपका कार्ट सुरक्षित है; फिर प्रयास करें।',
                    };
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
                  }
                } catch (error) {
                  debugPrint('Order submission failed: $error');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error is StateError ? error.message : serviceText(context, 'ऑर्डर जमा नहीं हुआ। आपका कार्ट सुरक्षित है; कृपया फिर प्रयास करें।'))),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _submitting = false);
                }
              },
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(serviceText(context, _submitting ? 'ऑर्डर जमा हो रहा है…' : 'वास्तविक ऑर्डर जमा करें')),
            )),
          ]),
        )),
      ])),
    );
  }
}

class OrderSubmittedScreen extends StatelessWidget {
  OrderSubmittedScreen({super.key, required this.orderId});
  final String orderId;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'ऑर्डर जमा हुआ')), actions: const [CustomerChatAction()]),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.check_circle, size: 78, color: AppTheme.emerald),
      Text(serviceText(context, 'आपका ऑर्डर सफलतापूर्वक जमा हो गया है'), textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
      SizedBox(height: 10),
      SelectableText(serviceText(context, 'ऑर्डर आईडी: ') + orderId),
      SizedBox(height: 8),
      Text(serviceText(context, 'आपका UTR और भुगतान स्क्रीनशॉट सुरक्षित रूप से जमा हुआ है। भुगतान की पुष्टि एडमिन द्वारा की जाएगी।'), textAlign: TextAlign.center),
      SizedBox(height: 18),
      ElevatedButton(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), child: Text(serviceText(context, 'मुख्य मेनू पर जाएँ'))),
    ]))),
  );
}

class PreviewFinishedScreen extends StatelessWidget {
  PreviewFinishedScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(serviceText(context, 'प्रीव्यू पूरा')),
      bottom: HaridwarWelcomePoster(title: serviceText(context, 'हरिद्वार में आपका स्वागत बना रहे'), subtitle: serviceText(context, 'स्वाद, सेवा और स्नेह के लिए धन्यवाद।'))),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.check_circle, size: 78, color: AppTheme.emerald),
      Text(serviceText(context, 'स्क्रीन फ्लो पूरा हुआ!'), style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
      Text(serviceText(context, 'यह टेस्ट था। कोई वास्तविक ऑर्डर या भुगतान नहीं हुआ।'), textAlign: TextAlign.center),
      ElevatedButton(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), child: Text(serviceText(context, 'मुख्य मेनू पर जाएँ'))),
    ]))),
  );
}