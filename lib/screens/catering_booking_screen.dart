import 'dart:async';
import '../utils/service_localization.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/device_location_service.dart';
import '../services/app_settings.dart';
import '../services/platform_record_metadata.dart';
import 'map_location_picker_screen.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/service_brand_poster.dart';
import '../widgets/food_city_access_gate.dart';

class CateringBookingScreen extends StatefulWidget {
  final String serviceType;
  final String brand;
  final bool foodOnly;
  CateringBookingScreen({super.key, this.serviceType = 'भंडारा / कार्यक्रम कैटरिंग', this.brand = 'daawat', this.foodOnly = false});
  @override
  State<CateringBookingScreen> createState() => _CateringBookingScreenState();
}

class _CateringBookingScreenState extends State<CateringBookingScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _guests = TextEditingController();
  DeliveryLocation? _eventLocation;
  final _notes = TextEditingController();
  final Map<String, int> _quantities = {};
  String _eventType = 'भंडारा / कार्यक्रम कैटरिंग';
  DateTime? _eventDate;
  bool _needHalwai = true;
  int _step = 0;

  static const _menu = {
    'नाश्ता': ['चाय', 'कॉफी', 'पूरी-सब्जी', 'कचौड़ी', 'जलेबी', 'इडली-सांभर', 'पोहा'],
    'दोपहर का भोजन': ['दाल', 'मटर पनीर', 'शाही पनीर', 'मिक्स वेज', 'आलू दम', 'रायता', 'सलाद', 'रोटी', 'पूरी', 'चावल'],
    'रात्रि भोजन': ['दाल मखनी', 'पनीर की सब्जी', 'मौसमी सब्जी', 'नान', 'रोटी', 'पुलाव', 'रायता'],
    'मिठाई एवं स्नैक्स': ['गुलाब जामुन', 'रसगुल्ला', 'लड्डू', 'बर्फी', 'समोसा', 'पकौड़ी'],
  };

  static const _eventTypes = [
    'टिफिन सर्विस', 'बल्क ऑर्डर', 'कस्टमाइज्ड थाली', 'कस्टमाइज्ड नाश्ता',
    'भंडारा / कार्यक्रम कैटरिंग', 'भंडारा', 'लंगर सेवा', 'प्रसाद वितरण', 'कथा / सत्संग / धार्मिक आयोजन',
    'तीर्थयात्री समूह का भोजन', 'शादी / विवाह', 'जन्मदिन / पार्टी',
    'सगाई / सालगिरह', 'अन्य',
  ];

  @override
  void initState() {
    super.initState();
    _eventType = _eventTypes.contains(widget.serviceType) ? widget.serviceType : 'भंडारा / कार्यक्रम कैटरिंग';
    // Keep signup contact details ready before the final review/save step.
    unawaited(_loadRegisteredCustomerDetails());
  }

  Future<void> _loadRegisteredCustomerDetails() async {
    final user = FirebaseAuth.instance.currentUser;
    String registeredName = '';
    String registeredPhone = '';
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
        final data = doc.data();
        registeredName = (data?['name'] as String? ?? '').trim();
        registeredPhone = (data?['phone'] as String? ?? '').trim();
      } catch (error) {
        debugPrint('Catering cloud profile read failed; using secure local profile: $error');
      }
    }
    const storage = FlutterSecureStorage();
    registeredName = registeredName.isNotEmpty
        ? registeredName
        : (await storage.read(key: 'swad_customer_profile_name_v1') ?? '').trim();
    registeredPhone = registeredPhone.isNotEmpty
        ? registeredPhone
        : (await storage.read(key: 'swad_customer_profile_phone_v1') ?? '').trim();
    if (!mounted) return;
    setState(() {
      _name.text = registeredName;
      _phone.text = registeredPhone;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _guests.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      initialDate: _eventDate ?? now.add(Duration(days: 7)),
    );
    if (picked != null) setState(() => _eventDate = picked);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, message))));
  }

  bool _validateStep() {
    if (_step == 0) {
      if (_eventDate == null || (int.tryParse(_guests.text.trim()) ?? 0) < 1) {
        _showError('कार्यक्रम की तारीख और मेहमानों की संख्या भरें।');
        return false;
      }
    }
    if (_step == 5 && _eventLocation == null) {
      _showError('कृपया GPS या नक्शे से कार्यक्रम का स्थान चुनें।');
      return false;
    }
    return true;
  }

  void _next() {
    if (!_validateStep()) return;
    if (_step == 7) {
      _submit();
      return;
    }
    setState(() => _step++);
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _step--);
  }

  bool _submitting = false;

  Future<void> _submit() async {
    if (widget.foodOnly && !FoodCityAccessGate.isOrderAllowed) {
      _showError('अभी ऑर्डर केवल हरिद्वार में उपलब्ध है।');
      return;
    }
    if (_submitting) return;
    final user = FirebaseAuth.instance.currentUser;
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      await _loadRegisteredCustomerDetails();
    }
    final phone = _phone.text.trim();
    final guests = int.tryParse(_guests.text.trim()) ?? 0;
    if (user == null || !user.emailVerified) {
      _showError('कैटरिंग अनुरोध सेव करने के लिए सत्यापित ग्राहक लॉगिन जरूरी है।');
      return;
    }
    if (_name.text.trim().isEmpty ||
        !RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone) ||
        guests < 1 || _eventLocation == null || _eventDate == null) {
      _showError(serviceText(context, 'कृपया सभी जरूरी जानकारी पूरी करें।'));
      return;
    }
    if (_quantities.values.every((q) => q == 0) && !_needHalwai) {
      _showError(serviceText(context, 'मेन्यू में आइटम चुनें या हलवाई सेवा चुनें।'));
      return;
    }
    setState(() => _submitting = true);
    final selectedMenu = <String, int>{
      for (final entry in _quantities.entries)
        if (entry.value > 0) entry.key: entry.value,
    };
    try {
      final bookingRef = FirebaseFirestore.instance.collection('cateringBookings').doc();
      await bookingRef.set({
        ...PlatformRecordMetadata.current(recordId: bookingRef.id, serviceKey: widget.foodOnly ? 'swad_ka_jadu' : 'daawat'),
        'uid': user.uid,
        'customerEmail': user.email ?? '',
        'customerName': _name.text.trim(),
        'customerPhone': phone,
        'serviceType': widget.serviceType,
        'eventType': _eventType,
        'eventDate': Timestamp.fromDate(DateTime(_eventDate!.year, _eventDate!.month, _eventDate!.day)),
        'guestCount': guests,
        'needHalwai': _needHalwai,
        'menu': selectedMenu,
        'eventAddress': _eventLocation!.address,
        'eventCity': AppSettings.instance.city.value,
        'eventLatitude': _eventLocation!.latitude,
        'eventLongitude': _eventLocation!.longitude,
        'notes': _notes.text.trim(),
        'paymentUtr': '',
        'paymentProofAttached': false,
        'bookingStatus': 'pending',
        'paymentStatus': 'unpaid',
        'createdAt': FieldValue.serverTimestamp(),
      });
      final menuText = selectedMenu.entries.map((e) => '${e.key}: ${e.value}').join(', ');
      final english = Localizations.localeOf(context).languageCode == 'en';
      final message = english
          ? 'Hello, my catering request has been saved in the app. Request ID: ${bookingRef.id} | Name: ${_name.text.trim()} | Mobile: $phone | Event: $_eventType | Date: ${_eventDate!.day}/${_eventDate!.month}/${_eventDate!.year} | Guests: $guests | Cooking team: ${_needHalwai ? 'Yes' : 'No'} | Menu: $menuText | Event location: ${_eventLocation!.address} | Latitude: ${_eventLocation!.latitude} | Longitude: ${_eventLocation!.longitude} | Notes: ${_notes.text.trim()} | Payment: complete in the app after quotation and confirmation.'
          : 'नमस्ते, मेरा कैटरिंग अनुरोध ऐप में सेव हो गया है। अनुरोध आईडी: ${bookingRef.id} | नाम: ${_name.text.trim()} | मोबाइल: $phone | कार्यक्रम: $_eventType | तारीख: ${_eventDate!.day}/${_eventDate!.month}/${_eventDate!.year} | मेहमान: $guests | हलवाई: ${_needHalwai ? 'हाँ' : 'नहीं'} | मेन्यू: $menuText | कार्यक्रम स्थान: ${_eventLocation!.address} | अक्षांश: ${_eventLocation!.latitude} | देशांतर: ${_eventLocation!.longitude} | निर्देश: ${_notes.text.trim()} | भुगतान: कोटेशन और पुष्टि के बाद ऐप में करें।';
      // Clipboard is only a convenience. It must never turn a successful
      // Firestore save into a false "request failed" message.
      try {
        await Clipboard.setData(ClipboardData(text: message));
      } catch (clipboardError) {
        debugPrint('Catering request saved; clipboard copy skipped: $clipboardError');
      }
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(serviceText(context, 'कैटरिंग अनुरोध सेव हो गया')),
          content: Text(serviceText(context, 'आपका अनुरोध सुरक्षित रूप से ऐप में सेव हो गया है। अनुरोध ID: ') + bookingRef.id + serviceText(context, '। एडमिन उपलब्धता और कोटेशन की पुष्टि करेगा। उसके बाद “मेरे ऑर्डर और स्थिति” में जाकर उसी एकीकृत भुगतान स्क्रीन से भुगतान करें। UTR जमा करने के बाद भुगतान सत्यापन बाकी रहेगा।')),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(serviceText(context, 'ठीक है')))],
        ),
      );
    } on FirebaseException catch (error) {
      debugPrint('Catering request Firebase failure: ${error.code}: ${error.message}');
      final message = switch (error.code) {
        'permission-denied' => serviceText(context, 'कैटरिंग अनुरोध सेव करने की Firebase अनुमति में समस्या है। कृपया एडमिन से सेटिंग जाँच करवाएँ।'),
        'unavailable' || 'deadline-exceeded' => serviceText(context, 'Firebase सर्वर से संपर्क नहीं हो पाया। आपकी भरी जानकारी इसी स्क्रीन पर सुरक्षित है; नेटवर्क ठीक होने पर फिर प्रयास करें।'),
        'unauthenticated' => serviceText(context, 'ग्राहक लॉगिन सत्र समाप्त हो गया है। दोबारा लॉगिन करें।'),
        _ => serviceText(context, 'कैटरिंग अनुरोध सेव नहीं हुआ (Firebase: ') + error.code + serviceText(context, ')। जानकारी इसी स्क्रीन पर है; फिर प्रयास करें।'),
      };
      _showError(message);
    } catch (error) {
      debugPrint('Catering request save failed: $error');
      _showError('कैटरिंग अनुरोध सेव नहीं हुआ। जानकारी इसी स्क्रीन पर सुरक्षित है; कृपया फिर प्रयास करें।');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _stepCard({required IconData icon, required String title, required String subtitle, required Widget child}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF14211B) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: dark ? const Color(0xFF526B5A) : const Color(0xFFE2D4B5), width: 1.1),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .16 : .045), blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: dark ? const [Color(0xFF245B42), Color(0xFF173B2B)] : const [Color(0xFFE7F2E9), Color(0xFFFFF3D8)]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: dark ? const Color(0xFFFFD978) : AppTheme.forest, size: 25),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(serviceText(context, title), style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(serviceText(context, subtitle), style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11, height: 1.35)),
            ])),
          ]),
          const SizedBox(height: 17),
          child,
        ],
      ),
    );
  }

  Widget _eventStep() => _stepCard(
    icon: Icons.temple_hindu_rounded,
    title: 'आपका आयोजन',
    subtitle: 'सबसे पहले आयोजन की बुनियादी जानकारी दें।',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<String>(
          value: _eventType,
          isExpanded: true,
          decoration: InputDecoration(labelText: serviceText(context, 'कार्यक्रम का प्रकार'), prefixIcon: Icon(Icons.celebration_outlined)),
          items: _eventTypes.map((v) => DropdownMenuItem(value: v, child: Text(serviceText(context, v), overflow: TextOverflow.ellipsis))).toList(),
          onChanged: (v) { if (v != null) setState(() => _eventType = v); },
        ),
        SizedBox(height: 12),
        TextField(
          controller: _guests,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: serviceText(context, 'कुल मेहमानों की संख्या'), prefixIcon: Icon(Icons.groups_outlined)),
        ),
        SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickDate,
          icon: Icon(Icons.calendar_month_rounded),
          label: Text(_eventDate == null ? serviceText(context, 'कार्यक्रम की तारीख चुनें') : '${serviceText(context, 'तारीख')}: ${_eventDate!.day}/${_eventDate!.month}/${_eventDate!.year}'),
        ),
      ],
    ),
  );

  Widget _menuStep(String section, List<String> items, IconData icon) => _stepCard(
    icon: icon,
    title: section,
    subtitle: 'जरूरत के अनुसार मात्रा चुनें। नहीं चाहिए तो 0 रहने दें।',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: items.map((item) {
        final qty = _quantities[item] ?? 0;
        return Container(
          height: 39,
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(color: AppTheme.adaptiveSurfaceColor, borderRadius: BorderRadius.circular(11)),
          child: Row(
            children: [
              Expanded(child: Text(serviceText(context, item), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.adaptiveTextColor(AppTheme.forest)))),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: qty == 0 ? null : () => setState(() => _quantities[item] = qty - 1),
                icon: Icon(Icons.remove_circle_outline, size: 20),
              ),
              SizedBox(width: 22, child: Text('$qty', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900))),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _quantities[item] = qty + 1),
                icon: Icon(Icons.add_circle_outline, size: 20, color: AppTheme.emerald),
              ),
            ],
          ),
        );
      }).toList(),
    ),
  );

  Future<void> _useCurrentEventLocation() async {
    try {
      final location = await DeviceLocationService.current();
      if (mounted) setState(() => _eventLocation = location);
    } catch (error) {
      _showError(error is StateError ? error.message : 'GPS लोकेशन नहीं मिल सकी।');
    }
  }

  Future<void> _useProfileHomeLocation() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('पहले ग्राहक लॉगिन करें या नक्शे पर कार्यक्रम का स्थान चुनें।');
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
      final data = doc.data() ?? <String, dynamic>{};
      final lat = data['homeLatitude'];
      final lng = data['homeLongitude'];
      final address = data['homeAddress'];
      if (lat is! num || lng is! num) {
        _showError('प्रोफाइल में घर का स्थान अभी सेव नहीं है।');
        return;
      }
      if (mounted) setState(() => _eventLocation = DeliveryLocation(
        latitude: lat.toDouble(),
        longitude: lng.toDouble(),
        address: address is String && address.isNotEmpty ? address : 'प्रोफाइल का घर का स्थान',
      ));
    } catch (_) {
      _showError('प्रोफाइल का स्थान प्राप्त नहीं हुआ। इंटरनेट जाँचें।');
    }
  }

  Future<void> _chooseEventLocationOnMap() async {
    final location = await Navigator.push<DeliveryLocation>(
      context,
      MaterialPageRoute(builder: (_) => MapLocationPickerScreen(
        initialLocation: _eventLocation,
        title: serviceText(context, 'कैटरिंग कार्यक्रम का स्थान'),
      )),
    );
    if (location != null && mounted) setState(() => _eventLocation = location);
  }

  Widget _serviceStep() => _stepCard(
    icon: Icons.location_on_rounded,
    title: 'सेवा और स्थान',
    subtitle: 'आयोजन कहाँ है और आपको किस प्रकार की सहायता चाहिए?',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _needHalwai,
          onChanged: (v) => setState(() => _needHalwai = v),
          title: Text(serviceText(context, 'हलवाई / कुकिंग टीम चाहिए'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          subtitle: Text(serviceText(context, 'रसोई टीम और आयोजन के अनुसार सेवा'), style: TextStyle(fontSize: 11)),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.adaptiveSurfaceColor,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppTheme.gold.withOpacity(.4)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(serviceText(context, 'कार्यक्रम का स्थान'), style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontWeight: FontWeight.w900)),
            SizedBox(height: 6),
            Text(_eventLocation?.address ?? serviceText(context, 'GPS से वर्तमान स्थान लें या नक्शे पर कार्यक्रम की दूसरी जगह चुनें।'),
              style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
            SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _useCurrentEventLocation,
              icon: Icon(Icons.my_location_rounded),
              label: Text(serviceText(context, 'कार्यक्रम यहीं है — GPS लें')),
            ),
            OutlinedButton.icon(
              onPressed: _chooseEventLocationOnMap,
              icon: Icon(Icons.map_outlined),
              label: Text(serviceText(context, 'कार्यक्रम की दूसरी जगह नक्शे पर चुनें')),
            ),
            OutlinedButton.icon(
              onPressed: _useProfileHomeLocation,
              icon: Icon(Icons.home_work_outlined),
              label: Text(serviceText(context, 'प्रोफाइल वाला घर का स्थान चुनें')),
            ),
          ]),
        ),
        SizedBox(height: 12),
        TextField(
          controller: _notes,
          minLines: 2,
          maxLines: 2,
          decoration: InputDecoration(labelText: serviceText(context, 'विशेष निर्देश (वैकल्पिक)'), alignLabelWithHint: true, prefixIcon: Icon(Icons.notes_rounded)),
        ),
      ],
    ),
  );

  Widget _paymentInfoStep() => _stepCard(
    icon: Icons.lock_clock_rounded,
    title: 'कोटेशन के बाद भुगतान',
    subtitle: 'अभी इस चरण पर कोई भुगतान नहीं करना है।',
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.emerald.withOpacity(.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.gold.withOpacity(.65)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(serviceText(context, '1. पहले अपना कैटरिंग अनुरोध भेजें।'), style: const TextStyle(fontWeight: FontWeight.w800)),
        SizedBox(height: 7),
        Text(serviceText(context, '2. एडमिन उपलब्धता, मेन्यू और कुल कीमत की पुष्टि करेगा।')),
        SizedBox(height: 7),
        Text(serviceText(context, '3. बुकिंग कन्फर्म होने पर “मेरे ऑर्डर और स्थिति” में भुगतान बटन मिलेगा।')),
        SizedBox(height: 7),
        Text(serviceText(context, '4. उसी साझा भुगतान स्क्रीन पर UPI और UTR जमा करें। सत्यापन के बाद ही भुगतान सत्यापित दिखेगा।')),
      ]),
    ),
  );

  Widget _reviewStep() {
    final selected = _quantities.entries.where((e) => e.value > 0).toList();
    final date = _eventDate == null ? 'तय नहीं' : '${_eventDate!.day}/${_eventDate!.month}/${_eventDate!.year}';
    return _stepCard(
      icon: Icons.fact_check_rounded,
      title: 'अनुरोध की जाँच',
      subtitle: 'भेजने से पहले अपनी जानकारी देख लें।',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _reviewLine('आयोजन', _eventType),
          _reviewLine('तारीख / मेहमान', '$date · ${_guests.text}'),
          _reviewLine('संपर्क', '${_name.text} · ${_phone.text}'),
          _reviewLine('हलवाई सेवा', _needHalwai ? 'हाँ' : 'नहीं'),
          _reviewLine('चुने गए मेन्यू', selected.isEmpty ? 'अभी कोई आइटम नहीं' : selected.map((e) => '${e.key} × ${e.value}').join(', ')),
          _reviewLine('कार्यक्रम स्थान', _eventLocation == null ? 'अभी नहीं चुना' : '${_eventLocation!.address} ( ${_eventLocation!.latitude.toStringAsFixed(5)}, ${_eventLocation!.longitude.toStringAsFixed(5)} )'),
          SizedBox(height: 8),
          Text(serviceText(context, 'यह केवल अनुरोध तैयार करेगा। कीमत, उपलब्धता और बुकिंग की पुष्टि बातचीत के बाद होगी।'), style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11, height: 1.4)),
        ],
      ),
    );
  }

  Widget _reviewLine(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 112, child: Text(label, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 11, fontWeight: FontWeight.w700))),
      Expanded(child: Text(value.isEmpty ? '—' : value, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.forest), fontSize: 12, fontWeight: FontWeight.w700))),
    ]),
  );

  Widget _currentStep() {
    final sections = _menu.entries.toList();
    switch (_step) {
      case 0: return _eventStep();
      case 1: return _menuStep(sections[0].key, sections[0].value, Icons.free_breakfast_rounded);
      case 2: return _menuStep(sections[1].key, sections[1].value, Icons.lunch_dining_rounded);
      case 3: return _menuStep(sections[2].key, sections[2].value, Icons.dinner_dining_rounded);
      case 4: return _menuStep(sections[3].key, sections[3].value, Icons.icecream_rounded);
      case 5: return _serviceStep();
      case 6: return _paymentInfoStep();
      default: return _reviewStep();
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['आयोजन', 'नाश्ता', 'दोपहर', 'रात्रि', 'मिठाई', 'सेवा', 'भुगतान जानकारी', 'जाँच'];
    return Scaffold(
      appBar: AppBar(
        title: Text(serviceText(context, widget.serviceType)),
        actions: const [CustomerChatAction()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(serviceText(context, 'चरण ') + '${_step + 1} / 8', style: const TextStyle(color: Color(0xFFFFD978), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .4)),
                    Text(titles[_step], style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(8, (index) => Expanded(
                    child: Container(
                      height: 5,
                      margin: EdgeInsets.only(right: index == 7 ? 0 : 5),
                      decoration: BoxDecoration(
                        color: index <= _step ? AppTheme.gold : Colors.white.withOpacity(.22),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  )),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (widget.foodOnly && !FoodCityAccessGate.isOrderAllowed) const FoodServiceAvailabilityNotice(),
            ServiceBrandPoster(brand: widget.brand),
            AnimatedSwitcher(
            duration: Duration(milliseconds: 220),
            child: KeyedSubtree(key: ValueKey<int>(_step), child: _currentStep()),
          ),
          ]),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF14211B) : Colors.white,
          border: Border(top: BorderSide(color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF31463A) : AppTheme.border)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.06), blurRadius: 14, offset: const Offset(0, -4))],
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 11, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _back,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(serviceText(context, _step == 0 ? 'वापस' : 'पिछला')),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54), side: BorderSide(color: AppTheme.emerald.withOpacity(.55))),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _submitting || (widget.foodOnly && !FoodCityAccessGate.isOrderAllowed && _step == 7) ? null : _next,
                  icon: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(_step == 7 ? Icons.send_rounded : Icons.arrow_forward_rounded, size: 18),
                  label: Text(serviceText(context, _submitting ? 'सेव हो रहा है…' : (_step == 7 ? 'अनुरोध भेजें' : 'आगे बढ़ें'))),
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(54), elevation: 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
