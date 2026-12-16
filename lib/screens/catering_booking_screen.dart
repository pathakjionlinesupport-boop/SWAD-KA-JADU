import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';

class CateringBookingScreen extends StatefulWidget {
  const CateringBookingScreen({super.key});
  @override
  State<CateringBookingScreen> createState() => _CateringBookingScreenState();
}
class _CateringBookingScreenState extends State<CateringBookingScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _guests = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  final Map<String, int> _quantities = {};
  String _eventType = 'शादी / विवाह';
  DateTime? _eventDate;
  bool _needHalwai = true;
  static const _menu = {
    'नाश्ता': ['चाय', 'कॉफी', 'पूरी-सब्जी', 'कचौड़ी', 'जलेबी', 'इडली-सांभर', 'पोहा'],
    'दोपहर का भोजन': ['दाल', 'मटर पनीर', 'शाही पनीर', 'मिक्स वेज', 'आलू दम', 'रायता', 'सलाद', 'रोटी', 'पूरी', 'चावल'],
    'रात्रि भोजन': ['दाल मखनी', 'पनीर की सब्जी', 'मौसमी सब्जी', 'नान', 'रोटी', 'पुलाव', 'रायता'],
    'मिठाई एवं स्नैक्स': ['गुलाब जामुन', 'रसगुल्ला', 'लड्डू', 'बर्फी', 'समोसा', 'पकौड़ी'],
  };
  @override
  void dispose() {
    _name.dispose(); _phone.dispose(); _guests.dispose(); _address.dispose(); _notes.dispose();
    super.dispose();
  }
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(context: context,
      firstDate: DateTime(now.year, now.month, now.day), lastDate: DateTime(now.year + 2),
      initialDate: _eventDate ?? now.add(const Duration(days: 7)));
    if (picked != null) setState(() => _eventDate = picked);
  }
  void _submit() {
    final phone = _phone.text.trim();
    final guests = int.tryParse(_guests.text.trim()) ?? 0;
    if (_name.text.trim().isEmpty || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone) ||
        guests < 1 || _address.text.trim().length < 8 || _eventDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('नाम, सही मोबाइल, मेहमानों की संख्या, तारीख और पूरा पता भरें।')));
      return;
    }
    if (_quantities.values.every((q) => q == 0) && !_needHalwai) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('मेन्यू में आइटम चुनें या हलवाई सेवा चुनें।')));
      return;
    }
    final menu = _quantities.entries.where((e) => e.value > 0).map((e) => '${e.key}: ${e.value}').join(', ');
    final message = 'नमस्ते, मुझे कैटरिंग / हलवाई बुकिंग चाहिए। नाम: ${_name.text.trim()} | मोबाइल: $phone | कार्यक्रम: $_eventType | तारीख: ${_eventDate!.day}/${_eventDate!.month}/${_eventDate!.year} | मेहमान: $guests | हलवाई: ${_needHalwai ? 'हाँ' : 'नहीं'} | मेन्यू: $menu | पता: ${_address.text.trim()} | निर्देश: ${_notes.text.trim()}';
    Clipboard.setData(ClipboardData(text: message));
    showDialog<void>(context: context, builder: (context) => AlertDialog(
      title: const Text('बुकिंग अनुरोध तैयार है'),
      content: const Text('अनुरोध कॉपी हो गया है। इसे WhatsApp 9877839519 पर भेजें या swadkajaaduindia@gmail.com पर संपर्क करें। कीमत और उपलब्धता की पुष्टि के बाद ही बुकिंग पक्की होगी।'),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('ठीक है'))]));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('कैटरिंग एवं हलवाई बुकिंग'),
      bottom: const HaridwarWelcomePoster(title: 'हर आयोजन में स्वाद और सात्विकता', subtitle: 'भंडारा, विवाह, उत्सव और विशेष आयोजनों के लिए।')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Container(padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF29202E), Color(0xFF654039), Color(0xFF8D493B)]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppTheme.gold.withOpacity(.55)),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.volunteer_activism_rounded, color: AppTheme.gold, size: 34),
          const SizedBox(height: 10),
          const Text('सेवा, श्रद्धा और स्वाद के साथ भंडारा एवं लंगर',
            style: TextStyle(color: Colors.white, fontSize: 19, height: 1.25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text('हरिद्वार में गंगा मैया के दर्शन, कथा, सत्संग, मंदिर सेवा या तीर्थयात्रियों के लिए भंडारा आयोजित कर रहे हैं? भोजन की व्यवस्था की योजना हमसे साझा करें।',
            style: TextStyle(color: Colors.white, height: 1.45, fontSize: 12)),
          const SizedBox(height: 10),
          const Text('लंगर • भंडारा • प्रसाद वितरण • संत-सेवा • तीर्थयात्री समूह • विवाह एवं पारिवारिक आयोजन',
            style: TextStyle(color: AppTheme.gold, height: 1.45, fontSize: 11, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('मेहमानों की संख्या, तारीख, स्थान और भोजन की जरूरत बताइए। मेन्यू, सेवा और अनुमानित लागत पर बातचीत करके व्यवस्था तय की जाएगी।',
            style: TextStyle(color: Colors.white70, height: 1.4, fontSize: 11)),
        ])),
      const SizedBox(height: 18),
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'आपका नाम', prefixIcon: Icon(Icons.person_outline))),
      const SizedBox(height: 12),
      TextField(controller: _phone, keyboardType: TextInputType.phone, maxLength: 10,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(labelText: 'मोबाइल नंबर', prefixIcon: Icon(Icons.phone), counterText: '')),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: _eventType, decoration: const InputDecoration(labelText: 'कार्यक्रम का प्रकार'),
        items: ['भंडारा', 'लंगर सेवा', 'प्रसाद वितरण', 'कथा / सत्संग / धार्मिक आयोजन', 'तीर्थयात्री समूह का भोजन', 'शादी / विवाह', 'जन्मदिन / पार्टी', 'सगाई / सालगिरह', 'अन्य']
          .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) { if (v != null) setState(() => _eventType = v); }),
      const SizedBox(height: 12),
      TextField(controller: _guests, keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(labelText: 'कुल मेहमानों की संख्या', prefixIcon: Icon(Icons.groups_outlined))),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_month_rounded),
        label: Text(_eventDate == null ? 'कार्यक्रम की तारीख चुनें' : 'तारीख: ${_eventDate!.day}/${_eventDate!.month}/${_eventDate!.year}')),
      const SizedBox(height: 12),
      TextField(controller: _address, minLines: 2, maxLines: 4,
        decoration: const InputDecoration(labelText: 'कार्यक्रम का पूरा पता', prefixIcon: Icon(Icons.location_on_outlined))),
      const SizedBox(height: 18),
      Text('अपना मेन्यू चुनें', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      ..._menu.entries.map((section) => Card(margin: const EdgeInsets.only(bottom: 10),
        child: ExpansionTile(initiallyExpanded: section.key == 'नाश्ता',
          title: Text(section.key, style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.forest)),
          children: section.value.map((item) {
            final qty = _quantities[item] ?? 0;
            return ListTile(dense: true, title: Text(item),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: qty == 0 ? null : () => setState(() => _quantities[item] = qty - 1), icon: const Icon(Icons.remove_circle_outline)),
                SizedBox(width: 28, child: Text('$qty', textAlign: TextAlign.center)),
                IconButton(onPressed: () => setState(() => _quantities[item] = qty + 1), icon: const Icon(Icons.add_circle_outline)),
              ]));
          }).toList()))),
      SwitchListTile(contentPadding: EdgeInsets.zero, value: _needHalwai,
        onChanged: (v) => setState(() => _needHalwai = v),
        title: const Text('हलवाई / कुकिंग टीम चाहिए'),
        subtitle: const Text('हलवाई, रसोई टीम और आयोजन के अनुसार सेवा की जरूरत बताएं')),
      const SizedBox(height: 8),
      TextField(controller: _notes, minLines: 2, maxLines: 4,
        decoration: const InputDecoration(labelText: 'विशेष निर्देश (वैकल्पिक)', alignLabelWithHint: true)),
      const SizedBox(height: 18),
      ElevatedButton.icon(onPressed: _submit, icon: const Icon(Icons.send_rounded), label: const Text('भंडारा / लंगर / कैटरिंग अनुरोध तैयार करें')),
      const SizedBox(height: 10),
      const Text('पहले आपकी जरूरत और मेन्यू समझकर कोटेशन दिया जाएगा। आपकी स्वीकृति के बाद ही UPI भुगतान होगा।',
        textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.45)),
      const SizedBox(height: 14),
      const Text('WhatsApp: 9877839519\nEmail: swadkajaaduindia@gmail.com',
        textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontSize: 12)),
    ]),
  );
}
