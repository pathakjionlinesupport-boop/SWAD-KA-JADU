import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/service_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/device_location_service.dart';
import '../theme/app_theme.dart';
import 'map_location_picker_screen.dart';
import 'service_provider_jobs_screen.dart';

const _workTypes = <String>[
  'बढ़ई / फर्नीचर निर्माता', 'राजमिस्त्री', 'मजदूर / हेल्पर', 'पेंटर / पुताई',
  'इलेक्ट्रिशियन', 'प्लंबर', 'वेल्डर / लोहे का काम', 'टाइल्स / मार्बल मिस्त्री',
  'AC / फ्रिज मैकेनिक', 'RO / वाटर प्यूरिफायर मैकेनिक', 'सिक्योरिटी गार्ड',
  'गेटमैन / चौकीदार', 'ड्राइवर (कार)', 'ड्राइवर (कमर्शियल)', 'डिलीवरी ड्राइवर',
  'माली / गार्डनर', 'घर की सफाई कर्मचारी', 'ऑफिस / दुकान सफाई कर्मचारी',
  'घर में खाना बनाने वाला / कुक', 'हलवाई / कैटरिंग कुक', 'बर्तन साफ करने वाला',
  'कपड़े धोने / प्रेस करने वाला', 'घरेलू सहायक', 'बच्चों की देखभाल सहायक',
  'बुजुर्ग देखभाल सहायक', 'दर्जी / कपड़ा सिलाई', 'नाई / हेयर कटिंग',
  'ब्यूटी / मेकअप सेवा', 'मोची / जूता मरम्मत', 'कार / बाइक मैकेनिक',
  'पैकिंग / शिफ्टिंग मजदूर', 'लोडिंग / अनलोडिंग मजदूर', 'फर्नीचर पॉलिश',
  'कांच / एल्युमिनियम काम', 'छत / वॉटरप्रूफिंग', 'कीट नियंत्रण सेवा',
  'लिफ्ट / जनरेटर तकनीशियन', 'नेटवर्क / CCTV तकनीशियन', 'इवेंट / शादी स्टाफ',
  'पंडित / पुरोहित', 'अन्य कारीगर / सेवा प्रदाता',
];
const _panditWork = <String>[
  'शादी / विवाह संस्कार', 'सगाई / तिलक', 'मुंडन संस्कार', 'नामकरण संस्कार',
  'गृह प्रवेश / वास्तु पूजा', 'पूजा / हवन', 'सत्यनारायण कथा', 'भागवत कथा',
  'श्राद्ध / पितृ कर्म', 'जनेऊ / उपनयन संस्कार', 'दैनिक पूजा', 'अन्य धार्मिक कार्यक्रम',
];

class SpecialServicesScreen extends StatelessWidget {
  const SpecialServicesScreen({super.key});

  static const _homeServices = <({String title, String category, IconData icon, Color color})>[
    (title: 'इलेक्ट्रिशियन', category: 'इलेक्ट्रिशियन', icon: Icons.electrical_services_rounded, color: Color(0xFFD99A18)),
    (title: 'प्लंबर', category: 'प्लंबर', icon: Icons.plumbing_rounded, color: Color(0xFF2876A5)),
    (title: 'बढ़ई और फर्नीचर', category: 'बढ़ई / फर्नीचर निर्माता', icon: Icons.chair_alt_rounded, color: Color(0xFF8A5A35)),
    (title: 'पेंटर और पुताई', category: 'पेंटर / पुताई', icon: Icons.format_paint_rounded, color: Color(0xFFB64A61)),
    (title: 'राजमिस्त्री', category: 'राजमिस्त्री', icon: Icons.foundation_rounded, color: Color(0xFF6B7280)),
    (title: 'AC और फ्रिज रिपेयर', category: 'AC / फ्रिज मैकेनिक', icon: Icons.ac_unit_rounded, color: Color(0xFF2876A5)),
    (title: 'RO और वाटर प्यूरिफायर', category: 'RO / वाटर प्यूरिफायर मैकेनिक', icon: Icons.water_drop_rounded, color: Color(0xFF16845B)),
    (title: 'घर की सफाई', category: 'घर की सफाई कर्मचारी', icon: Icons.cleaning_services_rounded, color: Color(0xFF16845B)),
    (title: 'घर के लिए कुक', category: 'घर में खाना बनाने वाला / कुक', icon: Icons.soup_kitchen_rounded, color: Color(0xFFB77919)),
    (title: 'कपड़े धुलाई / प्रेस', category: 'कपड़े धोने / प्रेस करने वाला', icon: Icons.local_laundry_service_rounded, color: Color(0xFF2876A5)),
    (title: 'माली और गार्डन', category: 'माली / गार्डनर', icon: Icons.yard_rounded, color: Color(0xFF16845B)),
    (title: 'कीट नियंत्रण', category: 'कीट नियंत्रण सेवा', icon: Icons.pest_control_rounded, color: Color(0xFFB64A61)),
    (title: 'शिफ्टिंग और पैकिंग', category: 'पैकिंग / शिफ्टिंग मजदूर', icon: Icons.inventory_2_rounded, color: Color(0xFF8A5A35)),
    (title: 'सिक्योरिटी गार्ड', category: 'सिक्योरिटी गार्ड', icon: Icons.security_rounded, color: Color(0xFF53657A)),
    (title: 'कार / बाइक मैकेनिक', category: 'कार / बाइक मैकेनिक', icon: Icons.car_repair_rounded, color: Color(0xFF53657A)),
    (title: 'दर्जी और सिलाई', category: 'दर्जी / कपड़ा सिलाई', icon: Icons.design_services_rounded, color: Color(0xFFB64A61)),
    (title: 'ब्यूटी और मेकअप', category: 'ब्यूटी / मेकअप सेवा', icon: Icons.face_retouching_natural_rounded, color: Color(0xFFB64A61)),
    (title: 'ड्राइवर सेवा', category: 'ड्राइवर (कार)', icon: Icons.directions_car_filled_rounded, color: Color(0xFF2876A5)),
    (title: 'ऑफिस / दुकान सफाई', category: 'ऑफिस / दुकान सफाई कर्मचारी', icon: Icons.store_mall_directory_rounded, color: Color(0xFF16845B)),
    (title: 'CCTV और नेटवर्क', category: 'नेटवर्क / CCTV तकनीशियन', icon: Icons.cable_rounded, color: Color(0xFF53657A)),
  ];

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'घर और दुकान की सेवाएँ'))),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [AppTheme.forest, AppTheme.emerald, Color(0xFF123D31)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.gold, width: 1.5),
                ),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.home_repair_service_rounded, color: AppTheme.gold, size: 38),
                  SizedBox(height: 10),
                  Text(serviceText(context, 'घर और दुकान के लिए भरोसेमंद सेवाएँ'),
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, height: 1.2)),
                  SizedBox(height: 7),
                  Text(serviceText(context, 'जिस काम की जरूरत है, उसी सेवा का कार्ड चुनें। अपनी लोकेशन और काम की जानकारी देकर अनुरोध भेजें।'),
                    style: TextStyle(color: Colors.white, fontSize: 15, height: 1.5)),
                ]),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(serviceText(context, 'घर की जरूरी सेवाएँ'), style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900,
                color: dark ? Colors.white : AppTheme.forest)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, crossAxisSpacing: 11, mainAxisSpacing: 11, childAspectRatio: 1.23,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final service = _homeServices[index];
                  return Material(
                    color: dark ? const Color(0xFF17211B) : const Color(0xFFFFFEFA),
                    borderRadius: BorderRadius.circular(17),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(17),
                      onTap: () => _open(context, _WorkBookingForm(initialCategory: service.category)),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(color: AppTheme.gold.withOpacity(dark ? .85 : .75), width: 1.2),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                          Container(width: 45, height: 45,
                            decoration: BoxDecoration(color: service.color.withOpacity(dark ? .25 : .13), borderRadius: BorderRadius.circular(13)),
                            child: Icon(service.icon, color: dark ? Colors.white : service.color, size: 26)),
                          const SizedBox(height: 9),
                          Text(serviceText(context, service.title), maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: dark ? Colors.white : AppTheme.forest)),
                          const SizedBox(height: 3),
                          Text(serviceText(context, 'बुकिंग करें  ›'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                            color: dark ? AppTheme.gold : AppTheme.emerald)),
                        ]),
                      ),
                    ),
                  );
                },
                childCount: _homeServices.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 24),
              child: Column(children: [
                _actionCard(context, Icons.engineering_rounded, 'काम पाने के लिए पंजीकरण',
                  'कारीगर और सेवा प्रदाता अपना हुनर, अनुभव और कार्यक्षेत्र दर्ज करें।',
                  () => _open(context, const _WorkerRegistrationForm())),
                const SizedBox(height: 10),
                _actionCard(context, Icons.assignment_turned_in_rounded, 'मेरे असाइन किए गए काम',
                  'एडमिन द्वारा दिए गए काम और उनकी स्थिति देखें।',
                  () => _open(context, const ServiceProviderJobsScreen())),
                const SizedBox(height: 12),
                Text(serviceText(context, 'सुरक्षा: आपकी निजी जानकारी सार्वजनिक सूची में नहीं दिखाई जाती। अनुरोध की जाँच के बाद ही संपर्क कराया जाएगा।'),
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 13, height: 1.5,
                    color: dark ? Colors.white70 : AppTheme.muted)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard(BuildContext context, IconData icon, String title, String detail, VoidCallback onTap) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF17211B) : const Color(0xFFFFFEFA),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold, width: 1.2)),
          child: Row(children: [
            Icon(icon, color: dark ? AppTheme.gold : AppTheme.emerald, size: 32),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(serviceText(context, title), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900,
                color: dark ? Colors.white : AppTheme.forest)),
              const SizedBox(height: 4),
              Text(serviceText(context, detail), style: TextStyle(fontSize: 14, height: 1.4,
                color: dark ? Colors.white70 : AppTheme.muted)),
            ])),
            const Icon(Icons.arrow_forward_ios_rounded, size: 17),
          ]),
        ),
      ),
    );
  }
}

class PanditBookingScreen extends StatelessWidget {
  const PanditBookingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'पंडित / पुरोहित बुकिंग'))),
    body: const _WorkBookingForm(panditOnly: true),
  );
}

class MarriageIntroductionScreen extends StatelessWidget {
  const MarriageIntroductionScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'विवाह परिचय • वर-वधू पंजीकरण'))),
    body: const _MarriageProfileForm(),
  );
}

class _WorkBookingForm extends StatefulWidget {
  const _WorkBookingForm({this.panditOnly = false, this.initialCategory});
  final bool panditOnly;
  final String? initialCategory;
  @override State<_WorkBookingForm> createState() => _WorkBookingFormState();
}
class _WorkBookingFormState extends State<_WorkBookingForm> {
  final _name = TextEditingController(), _phone = TextEditingController(), _details = TextEditingController();
  String _category = _workTypes.first, _work = _panditWork.first;
  DeliveryLocation? _location;
  DateTime? _date;
  bool _saving = false;
  bool _termsAccepted = false;
  double _customerFeePercent = 0.0;
  double _workerFeePercent = 20.0;

  @override void initState() { super.initState(); _category = widget.initialCategory ?? _workTypes.first; _loadProfile(); _loadFeeSettings(); }
  Future<void> _loadFeeSettings() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('specialServiceSettings').doc('current').get();
      final data = doc.data() ?? {};
      if (mounted) setState(() {
        _customerFeePercent = (data['customerFeePercent'] as num?)?.toDouble() ?? 0.0;
        _workerFeePercent = (data['workerFeePercent'] as num?)?.toDouble() ?? 20.0;
      });
    } catch (_) {}
  }
  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    String name = '', phone = '';
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
        name = (doc.data()?['name'] as String? ?? '').trim();
        phone = (doc.data()?['phone'] as String? ?? '').trim();
      } catch (_) {}
    }
    const storage = FlutterSecureStorage();
    if (name.isEmpty) name = (await storage.read(key: 'swad_customer_profile_name_v1') ?? '').trim();
    if (phone.isEmpty) phone = (await storage.read(key: 'swad_customer_profile_phone_v1') ?? '').trim();
    if (mounted) setState(() { _name.text = name; _phone.text = phone; });
  }
  @override void dispose() { _name.dispose(); _phone.dispose(); _details.dispose(); super.dispose(); }

  Future<void> _chooseMap() async {
    final picked = await Navigator.push<DeliveryLocation>(context, MaterialPageRoute(
      builder: (_) => MapLocationPickerScreen(initialLocation: _location, title: serviceText(context, 'काम की जगह चुनें')));
    if (picked != null && mounted) setState(() => _location = picked);
  }
  Future<void> _gps() async {
    try { final p = await DeviceLocationService.current(); if (mounted) setState(() => _location = p); }
    catch (e) { if (mounted) _message(e is StateError ? e.message : 'GPS स्थान नहीं मिला।'); }
  }
  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, value))));
  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) { _message('सत्यापित ग्राहक लॉगिन जरूरी है।'); return; }
    if (_name.text.trim().isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_phone.text.trim()) ||
        _location == null || _date == null || _details.text.trim().length < 5 || !_termsAccepted) {
      _message('नाम, सही मोबाइल, तारीख, काम का स्थान और काम का विवरण भरें।'); return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('specialServiceBookings').add({
        'uid': user.uid, 'customerEmail': user.email ?? '', 'customerName': _name.text.trim(),
        'customerPhone': _phone.text.trim(), 'serviceCategory': widget.panditOnly ? 'पंडित / पुरोहित' : _category,
        'workType': widget.panditOnly ? _work : _category, 'description': _details.text.trim(),
        'serviceAddress': _location!.address, 'serviceLatitude': _location!.latitude,
        'serviceLongitude': _location!.longitude, 'preferredDate': Timestamp.fromDate(_date!),
        'bookingStatus': 'pending', 'adminNotes': '', 'platformRole': 'facilitator_only', 'customerFeePercent': _customerFeePercent, 'workerFeePercent': _workerFeePercent, 'jobAmount': 0, 'customerConfirmed': false, 'workerConfirmed': false, 'feeStatus': 'not_due', 'termsAccepted': true, 'termsVersion': 'service-facilitation-v1', 'termsAcceptedAt': FieldValue.serverTimestamp(), 'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) { _message('आपकी बुकिंग रिक्वेस्ट एडमिन के पास पहुँच गई है। पुष्टि के लिए आपसे संपर्क किया जाएगा।'); Navigator.pop(context); }
    } catch (e) { if (mounted) _message('बुकिंग सेव नहीं हुई। इंटरनेट जाँचकर दोबारा प्रयास करें।'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, widget.panditOnly ? 'पंडित बुकिंग' : (widget.initialCategory ?? 'सेवा बुकिंग')))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      if (!widget.panditOnly) DropdownButtonFormField<String>(value: _category, isExpanded: true,
        decoration: InputDecoration(labelText: serviceText(context, 'किस प्रकार का काम चाहिए?')),
        items: _workTypes.map((v) => DropdownMenuItem(value: v, child: Text(serviceText(context, v)))).toList(),
        onChanged: (v) { if (v != null) setState(() => _category = v); }),
      if (widget.panditOnly) DropdownButtonFormField<String>(value: _work, isExpanded: true,
        decoration: InputDecoration(labelText: serviceText(context, 'कौन-सा संस्कार / कार्यक्रम?')),
        items: _panditWork.map((v) => DropdownMenuItem(value: v, child: Text(serviceText(context, v)))).toList(),
        onChanged: (v) { if (v != null) setState(() => _work = v); }),
      const SizedBox(height: 10),
      TextField(controller: _name, decoration: InputDecoration(labelText: serviceText(context, 'आपका नाम'))),
      const SizedBox(height: 10),
      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: serviceText(context, 'मोबाइल नंबर'))),
      const SizedBox(height: 10),
      TextField(controller: _details, minLines: 3, maxLines: 5, decoration: InputDecoration(labelText: serviceText(context, 'काम का पूरा विवरण / जरूरत'))),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: () async {
        final now = DateTime.now();
        final d = await showDatePicker(context: context, firstDate: DateTime(now.year, now.month, now.day),
          lastDate: DateTime(now.year + 2), initialDate: _date ?? now.add(const Duration(days: 2)));
        if (d != null) setState(() => _date = d);
      }, icon: const Icon(Icons.calendar_month), label: Text(_date == null ? serviceText(context, 'काम की तारीख चुनें') : '${serviceText(context, 'तारीख')}: ${_date!.day}/${_date!.month}/${_date!.year}')),
      const SizedBox(height: 8),
      Text(_location?.address ?? serviceText(context, 'काम की जगह अभी नहीं चुनी गई।'), style: const TextStyle(fontSize: 12)),
      OutlinedButton.icon(onPressed: _gps, icon: const Icon(Icons.my_location), label: Text(serviceText(context, 'GPS से जगह लें'))),
      OutlinedButton.icon(onPressed: _chooseMap, icon: const Icon(Icons.map_outlined), label: Text(serviceText(context, 'नक्शे पर जगह चुनें'))),
      const SizedBox(height: 12),
      Text(Localizations.localeOf(context).languageCode == 'en' ? 'Important: SWAD KA JADU only facilitates contact and booking between customers and independent service providers. Service providers are not our employees or agents. Both parties must agree on work quality, timing, wages, conduct and safety. We do not guarantee the work or its outcome. These terms do not remove any mandatory rights or responsibilities under applicable law.' : 'महत्वपूर्ण शर्त: SWAD KA JADU केवल ग्राहक और स्वतंत्र सेवा प्रदाता के बीच संपर्क/बुकिंग का माध्यम है। सेवा प्रदाता हमारा कर्मचारी या एजेंट नहीं है। काम की गुणवत्ता, समय, मजदूरी, व्यवहार और सुरक्षा की शर्तें दोनों पक्ष आपस में तय करेंगे। हम काम या परिणाम की गारंटी नहीं देते। यह शर्त कानून के तहत लागू अनिवार्य अधिकारों/जिम्मेदारियों को समाप्त नहीं करती।'), style: TextStyle(fontSize: 12, height: 1.45)),
      Text(Localizations.localeOf(context).languageCode == 'en' ? 'Platform commission on successfully completed work will be at least 20% in total • Customer: ${_customerFeePercent.toStringAsFixed(1)}% • Service Provider: ${_workerFeePercent.toStringAsFixed(1)}%. Initially, the commission is collected from the service provider and becomes due only after both parties confirm completion.' : 'सफल काम पर प्लेटफॉर्म कमीशन कुल 20% से कम नहीं होगा • ग्राहक ${_customerFeePercent.toStringAsFixed(1)}% • सेवा प्रदाता ${_workerFeePercent.toStringAsFixed(1)}%। शुरुआती व्यवस्था में कमीशन सेवा प्रदाता से लिया जाएगा; दोनों पक्षों की पुष्टि के बाद ही देय होगा।'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      CheckboxListTile(value: _termsAccepted, onChanged: (v) => setState(() => _termsAccepted = v ?? false), contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, title: Text(serviceText(context, 'मैंने शर्तें पढ़ ली हैं और स्वीकार करता/करती हूँ।'))),
      FilledButton.icon(onPressed: _saving ? null : _submit, icon: const Icon(Icons.send_rounded),
        label: Text(_saving ? serviceText(context, 'भेज रहे हैं…') : serviceText(context, 'बुकिंग रिक्वेस्ट भेजें'))),
    ]),
  );
}

class _WorkerRegistrationForm extends StatefulWidget {
  const _WorkerRegistrationForm();
  @override State<_WorkerRegistrationForm> createState() => _WorkerRegistrationFormState();
}
class _WorkerRegistrationFormState extends State<_WorkerRegistrationForm> {
  double _workerFeePercent = 20.0;
  final _name = TextEditingController(), _phone = TextEditingController(), _area = TextEditingController(),
    _experience = TextEditingController(), _skills = TextEditingController(), _rate = TextEditingController();
  String _category = _workTypes.first;
  bool _saving = false;
  bool _termsAccepted = false;
  @override void initState() { super.initState(); _loadProfile(); _loadWorkerFee(); }
  Future<void> _loadWorkerFee() async {
    try {
      final d = (await FirebaseFirestore.instance.collection('specialServiceSettings').doc('current').get()).data() ?? {};
      if (mounted) setState(() => _workerFeePercent = (d['workerFeePercent'] as num?)?.toDouble() ?? 20.0);
    } catch (_) {}
  }
  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
      final d = doc.data() ?? {};
      if (mounted) setState(() { _name.text = (d['name'] ?? '').toString(); _phone.text = (d['phone'] ?? '').toString(); });
    } catch (_) {}
  }
  @override void dispose() { for (final c in [_name,_phone,_area,_experience,_skills,_rate]) { c.dispose(); } super.dispose(); }
  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    final years = int.tryParse(_experience.text.trim());
    if (user == null || user.emailVerified != true) { _msg('सत्यापित ग्राहक लॉगिन जरूरी है।'); return; }
    if (_name.text.trim().isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_phone.text.trim()) ||
      _area.text.trim().length < 2 || years == null || years < 0 || years > 60 || _skills.text.trim().length < 3 || !_termsAccepted) {
      _msg('नाम, मोबाइल, कार्यक्षेत्र, अनुभव और हुनर की जानकारी भरें।'); return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('serviceWorkers').add({
        'uid': user.uid, 'customerName': _name.text.trim(), 'phone': _phone.text.trim(),
        'email': user.email ?? '', 'category': _category, 'skills': _skills.text.trim(),
        'experienceYears': years, 'serviceArea': _area.text.trim(), 'expectedRate': _rate.text.trim(),
        'status': 'pending', 'adminNotes': '', 'termsAccepted': true, 'termsVersion': 'service-facilitation-v1', 'termsAcceptedAt': FieldValue.serverTimestamp(), 'platformRole': 'independent_provider', 'performanceRecord': 'new', 'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) { _msg('पंजीकरण एडमिन जाँच के लिए भेज दिया गया है। मंजूरी के बाद ही प्रोफाइल सक्रिय होगी।'); Navigator.pop(context); }
    } catch (_) { if (mounted) _msg('पंजीकरण सेव नहीं हुआ। कृपया दोबारा प्रयास करें।'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  void _msg(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, s))));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'कारीगर रजिस्ट्रेशन'))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      DropdownButtonFormField<String>(value: _category, isExpanded: true, decoration: InputDecoration(labelText: serviceText(context, 'आपका काम')),
        items: _workTypes.map((v) => DropdownMenuItem(value: v, child: Text(serviceText(context, v)))).toList(),
        onChanged: (v) { if (v != null) setState(() => _category = v); }),
      const SizedBox(height: 10),
      TextField(controller: _name, decoration: InputDecoration(labelText: serviceText(context, 'पूरा नाम'))),
      const SizedBox(height: 10),
      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: serviceText(context, 'मोबाइल नंबर'))),
      const SizedBox(height: 10),
      TextField(controller: _skills, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: serviceText(context, 'कौन-कौन सा काम आता है?'))),
      const SizedBox(height: 10),
      TextField(controller: _experience, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: serviceText(context, 'अनुभव (वर्ष)'))),
      const SizedBox(height: 10),
      TextField(controller: _area, decoration: InputDecoration(labelText: serviceText(context, 'किस इलाके में काम करेंगे?'))),
      const SizedBox(height: 10),
      TextField(controller: _rate, decoration: InputDecoration(labelText: serviceText(context, 'मजदूरी / फीस (वैकल्पिक)'))),
      const SizedBox(height: 14),
      Text(Localizations.localeOf(context).languageCode == 'en' ? 'Work and conduct record: Approved profiles may have records of work opportunities, punctuality, customer feedback and complaints. A good record may help with future opportunities, but work or earnings are not guaranteed. SWAD KA JADU only facilitates contact; it is not the employer. The platform commission on successfully completed work is at least 20% (current provider rate: ${_workerFeePercent.toStringAsFixed(1)}%). Agree wages and work conditions directly with the customer. These terms do not remove mandatory rights or responsibilities under applicable law.' : 'काम और व्यवहार रिकॉर्ड: स्वीकृत प्रोफाइल पर काम के अवसर, समयपालन, ग्राहक प्रतिक्रिया और शिकायतों का रिकॉर्ड रखा जा सकता है। अच्छा रिकॉर्ड भविष्य में बेहतर काम के अवसरों के लिए उपयोगी होगा; काम या कमाई की गारंटी नहीं है। SWAD KA JADU केवल संपर्क माध्यम है, नियोक्ता नहीं। सफल काम पर प्लेटफॉर्म कमीशन 20% से कम नहीं होगा (वर्तमान दर ${_workerFeePercent.toStringAsFixed(1)}%)। मजदूरी और काम की शर्तें ग्राहक से सीधे तय करें। यह शर्त कानून के तहत लागू अनिवार्य अधिकारों/जिम्मेदारियों को समाप्त नहीं करती।'), style: TextStyle(fontSize: 12, height: 1.45)),
      CheckboxListTile(value: _termsAccepted, onChanged: (v) => setState(() => _termsAccepted = v ?? false), contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, title: Text(serviceText(context, 'मैं स्वतंत्र सेवा प्रदाता के रूप में पंजीकरण और शर्तें स्वीकार करता/करती हूँ।'))),
      FilledButton(onPressed: _saving ? null : _submit, child: Text(_saving ? serviceText(context, 'सेव हो रहा है…') : serviceText(context, 'रजिस्ट्रेशन भेजें'))),
    ]),
  );
}

class _MarriageProfileForm extends StatefulWidget {
  const _MarriageProfileForm();
  @override State<_MarriageProfileForm> createState() => _MarriageProfileFormState();
}
class _MarriageProfileFormState extends State<_MarriageProfileForm> {
  final _name = TextEditingController(), _phone = TextEditingController(), _age = TextEditingController(),
    _education = TextEditingController(), _profession = TextEditingController(), _city = TextEditingController(), _about = TextEditingController();
  String _gender = 'वर';
  bool _saving = false;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      final d = (await FirebaseFirestore.instance.collection('customers').doc(u.uid).get()).data() ?? {};
      if (mounted) setState(() { _name.text = (d['name'] ?? '').toString(); _phone.text = (d['phone'] ?? '').toString(); });
    } catch (_) {}
  }
  @override void dispose() { for (final c in [_name,_phone,_age,_education,_profession,_city,_about]) { c.dispose(); } super.dispose(); }
  Future<void> _submit() async {
    final u = FirebaseAuth.instance.currentUser;
    final age = int.tryParse(_age.text.trim());
    if (u == null || u.emailVerified != true) { _msg('सत्यापित ग्राहक लॉगिन जरूरी है।'); return; }
    if (_name.text.trim().isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(_phone.text.trim()) ||
      age == null || age < 18 || age > 90 || _education.text.trim().isEmpty || _profession.text.trim().isEmpty || _city.text.trim().isEmpty) {
      _msg('नाम, मोबाइल, 18 वर्ष या अधिक आयु, शिक्षा, पेशा और शहर भरें।'); return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('marriageProfiles').add({
        'uid': u.uid, 'name': _name.text.trim(), 'phone': _phone.text.trim(), 'email': u.email ?? '',
        'profileType': _gender, 'age': age, 'education': _education.text.trim(), 'profession': _profession.text.trim(),
        'city': _city.text.trim(), 'about': _about.text.trim(), 'status': 'pending',
        'adminNotes': '', 'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) { _msg('विवाह परिचय सुरक्षित रूप से जमा हो गया है। एडमिन जाँच के बाद आपसे संपर्क करेगा।'); Navigator.pop(context); }
    } catch (_) { if (mounted) _msg('विवाह परिचय सेव नहीं हुआ। कृपया दोबारा प्रयास करें।'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  void _msg(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, s))));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(serviceText(context, 'विवाह परिचय पंजीकरण'))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Text(serviceText(context, 'यह निजी परिचय है। आपकी व्यक्तिगत जानकारी दूसरे ग्राहकों को नहीं दिखाई जाएगी।'), style: TextStyle(fontSize: 12)),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _gender, decoration: InputDecoration(labelText: serviceText(context, 'आप किसका परिचय दर्ज कर रहे हैं?')),
        items: [DropdownMenuItem(value: 'वर', child: Text(serviceText(context, 'वर / Groom'))), DropdownMenuItem(value: 'वधू', child: Text(serviceText(context, 'वधू / Bride')))],
        onChanged: (v) { if (v != null) setState(() => _gender = v); }),
      const SizedBox(height: 10),
      TextField(controller: _name, decoration: InputDecoration(labelText: serviceText(context, 'पूरा नाम'))),
      const SizedBox(height: 10),
      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: serviceText(context, 'संपर्क मोबाइल'))),
      const SizedBox(height: 10),
      TextField(controller: _age, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: serviceText(context, 'आयु (18 वर्ष या अधिक)'))),
      const SizedBox(height: 10),
      TextField(controller: _education, decoration: InputDecoration(labelText: serviceText(context, 'शिक्षा'))),
      const SizedBox(height: 10),
      TextField(controller: _profession, decoration: InputDecoration(labelText: serviceText(context, 'पेशा / कार्य'))),
      const SizedBox(height: 10),
      TextField(controller: _city, decoration: InputDecoration(labelText: serviceText(context, 'शहर / निवास क्षेत्र'))),
      const SizedBox(height: 10),
      TextField(controller: _about, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: serviceText(context, 'परिवार / परिचय (वैकल्पिक)'))),
      const SizedBox(height: 14),
      FilledButton(onPressed: _saving ? null : _submit, child: Text(_saving ? serviceText(context, 'जमा हो रहा है…') : serviceText(context, 'निजी परिचय जमा करें'))),
    ]),
  );
}
