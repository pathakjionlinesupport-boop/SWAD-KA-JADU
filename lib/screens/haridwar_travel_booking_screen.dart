import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HaridwarTravelBookingScreen extends StatefulWidget {
  const HaridwarTravelBookingScreen({super.key});
  @override
  State<HaridwarTravelBookingScreen> createState() => _HaridwarTravelBookingScreenState();
}

class _HaridwarTravelBookingScreenState extends State<HaridwarTravelBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(), _phone = TextEditingController();
  final _pickup = TextEditingController(), _drop = TextEditingController(), _notes = TextEditingController();
  String _kind = 'vehicle', _vehicle = 'ई-रिक्शा', _room = 'सामान्य कमरा';
  DateTime _start = DateTime.now().add(const Duration(days: 1));
  DateTime _end = DateTime.now().add(const Duration(days: 2));
  TimeOfDay _time = TimeOfDay.now();
  int _people = 2, _rooms = 1;
  bool _saving = false;

  @override
  void initState() { super.initState(); _loadCustomer(); }

  Future<void> _loadCustomer() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snap = await FirebaseFirestore.instance.collection('customers').doc(user.uid).get();
      if (!mounted) return;
      final data = snap.data() ?? {};
      setState(() {
        _name.text = (data['name'] as String?) ?? '';
        _phone.text = (data['phone'] as String?) ?? '';
      });
    } catch (e) { debugPrint('Travel profile load failed: $e'); }
  }

  @override
  void dispose() { _name.dispose(); _phone.dispose(); _pickup.dispose(); _drop.dispose(); _notes.dispose(); super.dispose(); }

  String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _chooseDate(bool end) async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: end ? (_end.isAfter(_start) ? _end : _start.add(const Duration(days: 1))) : _start,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 2),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (end) { _end = picked; }
      else { _start = picked; if (!_end.isAfter(_start)) _end = _start.add(const Duration(days: 1)); }
    });
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('बुकिंग के लिए सत्यापित ग्राहक खाते से लॉगिन करें।')));
      return;
    }
    if (_kind == 'room' && !_end.isAfter(_start)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('चेक-आउट तारीख चेक-इन के बाद रखें।'))); return;
    }
    setState(() => _saving = true);
    try {
      final ref = FirebaseFirestore.instance.collection('haridwarTravelBookings').doc();
      await ref.set({
        'uid': user.uid, 'customerEmail': user.email ?? '',
        'customerName': _name.text.trim(), 'customerPhone': _phone.text.trim(),
        'city': 'Haridwar', 'bookingType': _kind,
        'vehicleType': _kind == 'vehicle' ? _vehicle : '',
        'pickupLocation': _kind == 'vehicle' ? _pickup.text.trim() : '',
        'dropLocation': _kind == 'vehicle' ? _drop.text.trim() : '',
        'roomType': _kind == 'room' ? _room : '',
        'startDate': Timestamp.fromDate(DateTime(_start.year, _start.month, _start.day)),
        'endDate': Timestamp.fromDate(DateTime(_end.year, _end.month, _end.day)),
        'travelTime': _kind == 'vehicle' ? _time.format(context) : '',
        'peopleCount': _kind == 'vehicle' ? _people : 0,
        'roomCount': _kind == 'room' ? _rooms : 0,
        'notes': _notes.text.trim(), 'bookingStatus': 'pending', 'adminNote': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('अनुरोध भेज दिया गया। आईडी: ${ref.id}')));
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Haridwar booking save failed: $e');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('अनुरोध सेव नहीं हुआ। इंटरनेट जाँचकर दोबारा प्रयास करें।')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Widget _field(String label, TextEditingController controller, {TextInputType? keyboard, String? Function(String?)? validator, int lines = 1, String? hint}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(
      controller: controller, keyboardType: keyboard, maxLines: lines,
      decoration: InputDecoration(labelText: label, hintText: hint), validator: validator));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('हरिद्वार यात्रा सुविधा')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]), borderRadius: BorderRadius.circular(18)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('हरिद्वार में यात्रा और ठहरने की सुविधा', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
            SizedBox(height: 5),
            Text('लोकल गाड़ी या कमरे का अनुरोध भेजें। उपलब्धता और किराया टीम पुष्टि करके बताएगी।', style: TextStyle(color: Colors.white, height: 1.4)),
          ])),
        const SizedBox(height: 14),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'vehicle', icon: Icon(Icons.local_taxi_rounded), label: Text('लोकल गाड़ी')), ButtonSegment(value: 'room', icon: Icon(Icons.hotel_rounded), label: Text('कमरा'))],
          selected: {_kind}, onSelectionChanged: (v) => setState(() => _kind = v.first)),
        const SizedBox(height: 14),
        Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _field('यात्री का नाम', _name, validator: (v) => v == null || v.trim().isEmpty ? 'नाम आवश्यक है' : null),
          _field('मोबाइल नंबर', _phone, keyboard: TextInputType.phone, validator: (v) => v == null || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(v.trim()) ? '10 अंकों का सही मोबाइल नंबर भरें' : null),
          if (_kind == 'vehicle') ...[
            DropdownButtonFormField<String>(value: _vehicle, decoration: const InputDecoration(labelText: 'गाड़ी का प्रकार'),
              items: const ['ई-रिक्शा', 'ऑटो', 'कार / टैक्सी', 'बड़ी गाड़ी'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => _vehicle = v ?? _vehicle)),
            const SizedBox(height: 12),
            _field('कहाँ से लेना है?', _pickup, hint: 'हरिद्वार का स्थान / घाट / होटल', validator: (v) => v == null || v.trim().isEmpty ? 'पिकअप स्थान भरें' : null),
            _field('कहाँ जाना है?', _drop, validator: (v) => v == null || v.trim().isEmpty ? 'गंतव्य भरें' : null),
            OutlinedButton.icon(onPressed: () async { final t = await showTimePicker(context: context, initialTime: _time); if (t != null && mounted) setState(() => _time = t); }, icon: const Icon(Icons.schedule), label: Text('समय: ${_time.format(context)}')),
            _counter('यात्रियों की संख्या', _people, (v) => setState(() => _people = v), 1, 20),
          ] else ...[
            DropdownButtonFormField<String>(value: _room, decoration: const InputDecoration(labelText: 'कमरे का प्रकार'),
              items: const ['सामान्य कमरा', 'AC कमरा', 'परिवार के लिए कमरा', 'डॉर्मिटरी'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => _room = v ?? _room)),
            _counter('कमरों की संख्या', _rooms, (v) => setState(() => _rooms = v), 1, 10),
          ],
          OutlinedButton.icon(onPressed: () => _chooseDate(false), icon: const Icon(Icons.calendar_today), label: Text('${_kind == 'room' ? 'चेक-इन' : 'यात्रा'}: ${_date(_start)}')),
          if (_kind == 'room') ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => _chooseDate(true), icon: const Icon(Icons.event_available), label: Text('चेक-आउट: ${_date(_end)}')),
          ],
          const SizedBox(height: 12),
          _field('अन्य जानकारी (वैकल्पिक)', _notes, lines: 3, hint: 'कोई विशेष आवश्यकता हो तो लिखें'),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _saving ? null : _submit,
            icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
            label: Text(_saving ? 'भेज रहे हैं…' : 'बुकिंग अनुरोध भेजें')),
          const SizedBox(height: 8),
          Text('नोट: यह उपलब्धता की पुष्टि नहीं है। टीम द्वारा पुष्टि और किराया बताने के बाद ही बुकिंग पक्की होगी।', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
        ])),
      ]),
    );
  }

  Widget _counter(String label, int value, ValueChanged<int> change, int min, int max) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
      IconButton(onPressed: value <= min ? null : () => change(value - 1), icon: const Icon(Icons.remove_circle_outline)),
      Text('$value', style: const TextStyle(fontWeight: FontWeight.w900)),
      IconButton(onPressed: value >= max ? null : () => change(value + 1), icon: const Icon(Icons.add_circle_outline)),
    ]));
}
