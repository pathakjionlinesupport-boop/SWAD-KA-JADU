import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/device_location_service.dart';
import '../theme/app_theme.dart';
import 'map_location_picker_screen.dart';
import '../widgets/customer_chat_action.dart';
import '../widgets/service_brand_poster.dart';
import '../utils/service_localization.dart';
import '../services/app_settings.dart';
import '../services/platform_record_metadata.dart';
import 'service_provider_registration_screen.dart';

class HaridwarTravelBookingScreen extends StatefulWidget {
  const HaridwarTravelBookingScreen({super.key, this.initialKind = 'vehicle'});
  final String initialKind;
  @override
  State<HaridwarTravelBookingScreen> createState() => _HaridwarTravelBookingScreenState();
}

class _HaridwarTravelBookingScreenState extends State<HaridwarTravelBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(), _phone = TextEditingController(), _notes = TextEditingController();
  DeliveryLocation? _pickup, _drop;
  String _kind = 'vehicle', _vehicle = 'ई-रिक्शा', _room = 'सामान्य कमरा';
  DateTime _start = DateTime.now().add(const Duration(days: 1));
  DateTime _end = DateTime.now().add(const Duration(days: 2));
  TimeOfDay _time = TimeOfDay.now();
  int _people = 2, _rooms = 1;
  bool _saving = false, _locating = false;

  @override
  void initState() { super.initState(); _kind = widget.initialKind == 'room' ? 'room' : 'vehicle'; _loadCustomer(); }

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
  void dispose() { _name.dispose(); _phone.dispose(); _notes.dispose(); super.dispose(); }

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

  Future<void> _pickLocation({required bool pickup}) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      DeliveryLocation? initial = pickup ? _pickup : (_drop ?? _pickup);
      if (initial == null && pickup) initial = await DeviceLocationService.current();
      if (!mounted) return;
      final selected = await Navigator.of(context).push<DeliveryLocation>(MaterialPageRoute(
        builder: (_) => MapLocationPickerScreen(
          initialLocation: initial,
          title: serviceText(context, pickup ? 'पिकअप स्थान चुनें' : 'ड्रॉप स्थान चुनें'),
        ),
      ));
      if (selected != null && mounted) {
        setState(() { if (pickup) { _pickup = selected; } else { _drop = selected; } });
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error is StateError ? error.message : serviceText(context, 'GPS लोकेशन नहीं मिल सकी। Location चालू करके दोबारा प्रयास करें।')),
        action: SnackBarAction(label: serviceText(context, 'फिर प्रयास'), onPressed: () => _pickLocation(pickup: pickup)),
      ));
    } finally { if (mounted) setState(() => _locating = false); }
  }

  Widget _locationCard({required String title, required String subtitle, required IconData icon, required DeliveryLocation? location, required VoidCallback onTap, required bool isPickup}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _locating ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(
              color: isPickup ? Colors.green.withOpacity(.12) : Colors.red.withOpacity(.12),
              borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: isPickup ? Colors.green : Colors.red)),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(serviceText(context, title), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
              const SizedBox(height: 3),
              Text(location?.address ?? serviceText(context, subtitle), maxLines: 3, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppTheme.adaptiveTextColor(location == null ? AppTheme.muted : AppTheme.forest), fontSize: 12, height: 1.35)),
              if (location != null) ...[
                const SizedBox(height: 3),
                Text('GPS: ${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}',
                  style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 10)),
              ],
            ])),
            const SizedBox(width: 6),
            Icon(location == null ? Icons.add_location_alt_rounded : Icons.edit_location_alt_rounded,
              color: isDark ? Colors.white : AppTheme.emerald),
          ]),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    if (_kind == 'vehicle' && (_pickup == null || _drop == null)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'मैप पर पिकअप और ड्रॉप दोनों स्थान चुनना जरूरी है।'))));
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'बुकिंग के लिए सत्यापित ग्राहक खाते से लॉगिन करें।'))));
      return;
    }
    if (_kind == 'room' && !_end.isAfter(_start)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'चेक-आउट तारीख चेक-इन के बाद रखें।')))); return;
    }
    setState(() => _saving = true);
    try {
      final ref = FirebaseFirestore.instance.collection('haridwarTravelBookings').doc();
      await ref.set({
        ...PlatformRecordMetadata.current(recordId: ref.id, serviceKey: 'haridwar_yatra'),
        'uid': user.uid, 'customerEmail': user.email ?? '',
        'customerName': _name.text.trim(), 'customerPhone': _phone.text.trim(),
        'city': AppSettings.instance.city.value, 'bookingType': _kind,
        'vehicleType': _kind == 'vehicle' ? _vehicle : '',
        'pickupLocation': _kind == 'vehicle' ? _pickup!.address : '',
        'pickupLatitude': _kind == 'vehicle' ? _pickup!.latitude : null,
        'pickupLongitude': _kind == 'vehicle' ? _pickup!.longitude : null,
        'dropLocation': _kind == 'vehicle' ? _drop!.address : '',
        'dropLatitude': _kind == 'vehicle' ? _drop!.latitude : null,
        'dropLongitude': _kind == 'vehicle' ? _drop!.longitude : null,
        'locationSource': _kind == 'vehicle' ? 'gps_map_pin' : '',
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'अनुरोध भेज दिया गया। आईडी: ') + ref.id)));
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Haridwar booking save failed: $e');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serviceText(context, 'अनुरोध सेव नहीं हुआ। इंटरनेट जाँचकर दोबारा प्रयास करें।'))));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Widget _field(String label, TextEditingController controller, {TextInputType? keyboard, String? Function(String?)? validator, int lines = 1, String? hint}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(
      controller: controller, keyboardType: keyboard, maxLines: lines,
      decoration: InputDecoration(labelText: serviceText(context, label), hintText: hint == null ? null : serviceText(context, hint)), validator: validator));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(serviceText(context, 'हरिद्वार यात्रा सुविधा')), actions: [const CustomerChatAction(), IconButton(tooltip: serviceText(context, 'सेवा प्रदाता पंजीकरण'), icon: const Icon(Icons.directions_car_filled_rounded), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServiceProviderRegistrationScreen(initialType: 'vehicle'))))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const ServiceBrandPoster(brand: 'yatra'),
        const SizedBox(height: 14),
        SegmentedButton<String>(
          segments: [ButtonSegment(value: 'vehicle', icon: const Icon(Icons.local_taxi_rounded), label: Text(serviceText(context, 'लोकल गाड़ी'))), ButtonSegment(value: 'room', icon: const Icon(Icons.hotel_rounded), label: Text(serviceText(context, 'कमरा')))],
          selected: {_kind}, onSelectionChanged: (v) => setState(() => _kind = v.first)),
        const SizedBox(height: 14),
        Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _field('यात्री का नाम', _name, validator: (v) => v == null || v.trim().isEmpty ? 'नाम आवश्यक है' : null),
          _field('मोबाइल नंबर', _phone, keyboard: TextInputType.phone, validator: (v) => v == null || !PlatformRecordMetadata.isValidPhone(v.trim(), AppSettings.instance.country.value) ? '10 अंकों का सही मोबाइल नंबर भरें' : null),
          if (_kind == 'vehicle') ...[
            const SizedBox(height: 3),
            Text(serviceText(context, 'अपनी यात्रा के स्थान चुनें'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.adaptiveTextColor(AppTheme.forest))),
            const SizedBox(height: 3),
            Text(serviceText(context, 'GPS से शुरुआत करें और जरूरत हो तो मैप पर पिन सही जगह रखें।'), style: TextStyle(fontSize: 11, color: AppTheme.adaptiveTextColor(AppTheme.muted))),
            const SizedBox(height: 10),
            _locationCard(title: 'पिकअप कहाँ से?', subtitle: serviceText(context, 'वर्तमान GPS लोकेशन चुनें'), icon: Icons.my_location_rounded, location: _pickup, isPickup: true, onTap: () => _pickLocation(pickup: true)),
            _locationCard(title: 'ड्रॉप कहाँ तक?', subtitle: serviceText(context, 'मैप पर गंतव्य का पिन चुनें'), icon: Icons.location_on_rounded, location: _drop, isPickup: false, onTap: () => _pickLocation(pickup: false)),
            if (_locating) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
            DropdownButtonFormField<String>(value: _vehicle, decoration: InputDecoration(labelText: serviceText(context, 'गाड़ी का प्रकार')),
              items: const ['ई-रिक्शा', 'ऑटो', 'कार / टैक्सी', 'बड़ी गाड़ी'].map((v) => DropdownMenuItem(value: v, child: Text(serviceText(context, v)))).toList(),
              onChanged: (v) => setState(() => _vehicle = v ?? _vehicle)),
            const SizedBox(height: 12),
            OutlinedButton.icon(onPressed: () async { final t = await showTimePicker(context: context, initialTime: _time); if (t != null && mounted) setState(() => _time = t); }, icon: const Icon(Icons.schedule), label: Text(serviceText(context, 'समय: ') + _time.format(context))),
            _counter('यात्रियों की संख्या', _people, (v) => setState(() => _people = v), 1, 20),
          ] else ...[
            DropdownButtonFormField<String>(value: _room, decoration: InputDecoration(labelText: serviceText(context, 'कमरे का प्रकार')),
              items: const ['सामान्य कमरा', 'AC कमरा', 'परिवार के लिए कमरा', 'डॉर्मिटरी'].map((v) => DropdownMenuItem(value: v, child: Text(serviceText(context, v)))).toList(),
              onChanged: (v) => setState(() => _room = v ?? _room)),
            _counter('कमरों की संख्या', _rooms, (v) => setState(() => _rooms = v), 1, 10),
          ],
          OutlinedButton.icon(onPressed: () => _chooseDate(false), icon: const Icon(Icons.calendar_today), label: Text(serviceText(context, _kind == 'room' ? 'चेक-इन' : 'यात्रा') + ': ' + _date(_start))),
          if (_kind == 'room') ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => _chooseDate(true), icon: const Icon(Icons.event_available), label: Text(serviceText(context, 'चेक-आउट: ') + _date(_end))),
          ],
          const SizedBox(height: 12),
          _field('अन्य जानकारी (वैकल्पिक)', _notes, lines: 3, hint: 'कोई विशेष आवश्यकता हो तो लिखें'),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _saving ? null : _submit,
            icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
            label: Text(serviceText(context, _saving ? 'भेज रहे हैं…' : 'बुकिंग अनुरोध भेजें'))),
          const SizedBox(height: 8),
          Text(serviceText(context, 'नोट: यह उपलब्धता की पुष्टि नहीं है। टीम द्वारा पुष्टि और किराया बताने के बाद ही बुकिंग पक्की होगी।'), textAlign: TextAlign.center, style: TextStyle(color: AppTheme.adaptiveTextColor(AppTheme.muted), fontSize: 12)),
        ])),
      ]),
    );
  }

  Widget _counter(String label, int value, ValueChanged<int> change, int min, int max) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(children: [
      Expanded(child: Text(serviceText(context, label), style: const TextStyle(fontWeight: FontWeight.w700))),
      IconButton(onPressed: value <= min ? null : () => change(value - 1), icon: const Icon(Icons.remove_circle_outline)),
      Text('$value', style: const TextStyle(fontWeight: FontWeight.w900)),
      IconButton(onPressed: value >= max ? null : () => change(value + 1), icon: const Icon(Icons.add_circle_outline)),
    ]));
}
