import 'package:cloud_firestore/cloud_firestore.dart';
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('काम दिलाने और काम पाने की सेवा')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF174B32), Color(0xFF26734A)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.gold, width: 1.5),
          ),
          child: const Column(children: [
            Icon(Icons.handshake_rounded, color: Color(0xFFFFD36A), size: 42),
            SizedBox(height: 8),
            Text('काम भी मिले, सही सेवा भी मिले', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
            SizedBox(height: 5),
            Text('यह विभाग केवल काम देने वाले और काम करने वाले लोगों के लिए है। पंजीकरण और बुकिंग की जाँच के बाद ही प्रोफाइल सक्रिय होगी।',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white, height: 1.45)),
          ]),
        ),
        const SizedBox(height: 14),
        _choice(context, Icons.construction_rounded, 'काम करवाने के लिए बुकिंग',
          'बढ़ई, राजमिस्त्री, मजदूर, पेंटर, इलेक्ट्रिशियन, प्लंबर और अन्य कारीगर बुलाएँ',
          () => _open(context, const _WorkBookingForm())),
        _choice(context, Icons.engineering_rounded, 'काम पाने के लिए पंजीकरण',
          'अपना हुनर, अनुभव और कार्यक्षेत्र दर्ज करके काम के अवसर प्राप्त करें',
          () => _open(context, const _WorkerRegistrationForm())),
        _choice(context, Icons.assignment_turned_in_rounded, 'मेरे असाइन किए गए काम',
          'एडमिन द्वारा आपको दिए गए काम देखें और पूरा होने की पुष्टि करें',
          () => _open(context, const ServiceProviderJobsScreen())),
        const SizedBox(height: 10),
        const Text('सुरक्षा: मोबाइल नंबर और व्यक्तिगत परिचय सार्वजनिक सूची में नहीं दिखाए जाते। एडमिन संपर्क और उपलब्धता की जाँच करके ही आगे बात करवाएगा।',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.45)),
      ],
    ),
  );

  static void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  static Widget _choice(BuildContext context, IconData icon, String title, String detail, VoidCallback onTap) =>
    Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppTheme.gold, width: 1)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        leading: CircleAvatar(backgroundColor: const Color(0xFFFFF1CE), child: Icon(icon, color: const Color(0xFF17603D))),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(detail)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 17),
        onTap: onTap,
      ),
    );
}

class PanditBookingScreen extends StatelessWidget {
  const PanditBookingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('पंडित / पुरोहित बुकिंग')),
    body: const _WorkBookingForm(panditOnly: true),
  );
}

class MarriageIntroductionScreen extends StatelessWidget {
  const MarriageIntroductionScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('विवाह परिचय • वर-वधू पंजीकरण')),
    body: const _MarriageProfileForm(),
  );
}

class _WorkBookingForm extends StatefulWidget {
  const _WorkBookingForm({this.panditOnly = false});
  final bool panditOnly;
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

  @override void initState() { super.initState(); _loadProfile(); _loadFeeSettings(); }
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
      builder: (_) => MapLocationPickerScreen(initialLocation: _location, title: 'काम की जगह चुनें')));
    if (picked != null && mounted) setState(() => _location = picked);
  }
  Future<void> _gps() async {
    try { final p = await DeviceLocationService.current(); if (mounted) setState(() => _location = p); }
    catch (e) { if (mounted) _message(e is StateError ? e.message : 'GPS स्थान नहीं मिला।'); }
  }
  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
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
    appBar: AppBar(title: Text(widget.panditOnly ? 'पंडित बुकिंग' : 'मिस्त्री / मजदूर बुकिंग')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      if (!widget.panditOnly) DropdownButtonFormField<String>(value: _category, isExpanded: true,
        decoration: const InputDecoration(labelText: 'किस प्रकार का काम चाहिए?'),
        items: _workTypes.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) { if (v != null) setState(() => _category = v); }),
      if (widget.panditOnly) DropdownButtonFormField<String>(value: _work, isExpanded: true,
        decoration: const InputDecoration(labelText: 'कौन-सा संस्कार / कार्यक्रम?'),
        items: _panditWork.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) { if (v != null) setState(() => _work = v); }),
      const SizedBox(height: 10),
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'आपका नाम')),
      const SizedBox(height: 10),
      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'मोबाइल नंबर')),
      const SizedBox(height: 10),
      TextField(controller: _details, minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'काम का पूरा विवरण / जरूरत')),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: () async {
        final now = DateTime.now();
        final d = await showDatePicker(context: context, firstDate: DateTime(now.year, now.month, now.day),
          lastDate: DateTime(now.year + 2), initialDate: _date ?? now.add(const Duration(days: 2)));
        if (d != null) setState(() => _date = d);
      }, icon: const Icon(Icons.calendar_month), label: Text(_date == null ? 'काम की तारीख चुनें' : 'तारीख: ${_date!.day}/${_date!.month}/${_date!.year}')),
      const SizedBox(height: 8),
      Text(_location?.address ?? 'काम की जगह अभी नहीं चुनी गई।', style: const TextStyle(fontSize: 12)),
      OutlinedButton.icon(onPressed: _gps, icon: const Icon(Icons.my_location), label: const Text('GPS से जगह लें')),
      OutlinedButton.icon(onPressed: _chooseMap, icon: const Icon(Icons.map_outlined), label: const Text('नक्शे पर जगह चुनें')),
      const SizedBox(height: 12),
      const Text('महत्वपूर्ण शर्त: SWAD KA JADU केवल ग्राहक और स्वतंत्र सेवा प्रदाता के बीच संपर्क/बुकिंग का माध्यम है। सेवा प्रदाता हमारा कर्मचारी या एजेंट नहीं है। काम की गुणवत्ता, समय, मजदूरी, व्यवहार और सुरक्षा की शर्तें दोनों पक्ष आपस में तय करेंगे। हम काम या परिणाम की गारंटी नहीं देते। यह शर्त कानून के तहत लागू अनिवार्य अधिकारों/जिम्मेदारियों को समाप्त नहीं करती।', style: TextStyle(fontSize: 12, height: 1.45)),
      Text('सफल काम पर प्लेटफॉर्म कमीशन कुल 20% से कम नहीं होगा • ग्राहक ${_customerFeePercent.toStringAsFixed(1)}% • सेवा प्रदाता ${_workerFeePercent.toStringAsFixed(1)}%। शुरुआती व्यवस्था में कमीशन सेवा प्रदाता से लिया जाएगा; दोनों पक्षों की पुष्टि के बाद ही देय होगा।', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      CheckboxListTile(value: _termsAccepted, onChanged: (v) => setState(() => _termsAccepted = v ?? false), contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, title: const Text('मैंने शर्तें पढ़ ली हैं और स्वीकार करता/करती हूँ।')),
      FilledButton.icon(onPressed: _saving ? null : _submit, icon: const Icon(Icons.send_rounded),
        label: Text(_saving ? 'भेज रहे हैं…' : 'बुकिंग रिक्वेस्ट भेजें')),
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
  void _msg(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('कारीगर रजिस्ट्रेशन')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      DropdownButtonFormField<String>(value: _category, isExpanded: true, decoration: const InputDecoration(labelText: 'आपका काम'),
        items: _workTypes.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) { if (v != null) setState(() => _category = v); }),
      const SizedBox(height: 10),
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'पूरा नाम')),
      const SizedBox(height: 10),
      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'मोबाइल नंबर')),
      const SizedBox(height: 10),
      TextField(controller: _skills, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'कौन-कौन सा काम आता है?')),
      const SizedBox(height: 10),
      TextField(controller: _experience, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'अनुभव (वर्ष)')),
      const SizedBox(height: 10),
      TextField(controller: _area, decoration: const InputDecoration(labelText: 'किस इलाके में काम करेंगे?')),
      const SizedBox(height: 10),
      TextField(controller: _rate, decoration: const InputDecoration(labelText: 'मजदूरी / फीस (वैकल्पिक)')),
      const SizedBox(height: 14),
      Text('काम और व्यवहार रिकॉर्ड: स्वीकृत प्रोफाइल पर काम के अवसर, समयपालन, ग्राहक प्रतिक्रिया और शिकायतों का रिकॉर्ड रखा जा सकता है। अच्छा रिकॉर्ड भविष्य में बेहतर काम के अवसरों के लिए उपयोगी होगा; काम या कमाई की गारंटी नहीं है। SWAD KA JADU केवल संपर्क माध्यम है, नियोक्ता नहीं। सफल काम पर प्लेटफॉर्म कमीशन 20% से कम नहीं होगा (वर्तमान दर ${_workerFeePercent.toStringAsFixed(1)}%)। मजदूरी और काम की शर्तें ग्राहक से सीधे तय करें। यह शर्त कानून के तहत लागू अनिवार्य अधिकारों/जिम्मेदारियों को समाप्त नहीं करती।', style: TextStyle(fontSize: 12, height: 1.45)),
      CheckboxListTile(value: _termsAccepted, onChanged: (v) => setState(() => _termsAccepted = v ?? false), contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, title: const Text('मैं स्वतंत्र सेवा प्रदाता के रूप में पंजीकरण और शर्तें स्वीकार करता/करती हूँ।')),
      FilledButton(onPressed: _saving ? null : _submit, child: Text(_saving ? 'सेव हो रहा है…' : 'रजिस्ट्रेशन भेजें')),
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
  void _msg(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('विवाह परिचय पंजीकरण')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('यह निजी परिचय है। आपकी व्यक्तिगत जानकारी दूसरे ग्राहकों को नहीं दिखाई जाएगी।', style: TextStyle(fontSize: 12)),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _gender, decoration: const InputDecoration(labelText: 'आप किसका परिचय दर्ज कर रहे हैं?'),
        items: const [DropdownMenuItem(value: 'वर', child: Text('वर / Groom')), DropdownMenuItem(value: 'वधू', child: Text('वधू / Bride'))],
        onChanged: (v) { if (v != null) setState(() => _gender = v); }),
      const SizedBox(height: 10),
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'पूरा नाम')),
      const SizedBox(height: 10),
      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'संपर्क मोबाइल')),
      const SizedBox(height: 10),
      TextField(controller: _age, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'आयु (18 वर्ष या अधिक)')),
      const SizedBox(height: 10),
      TextField(controller: _education, decoration: const InputDecoration(labelText: 'शिक्षा')),
      const SizedBox(height: 10),
      TextField(controller: _profession, decoration: const InputDecoration(labelText: 'पेशा / कार्य')),
      const SizedBox(height: 10),
      TextField(controller: _city, decoration: const InputDecoration(labelText: 'शहर / निवास क्षेत्र')),
      const SizedBox(height: 10),
      TextField(controller: _about, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'परिवार / परिचय (वैकल्पिक)')),
      const SizedBox(height: 14),
      FilledButton(onPressed: _saving ? null : _submit, child: Text(_saving ? 'जमा हो रहा है…' : 'निजी परिचय जमा करें')),
    ]),
  );
}
