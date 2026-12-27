import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../theme/app_theme.dart';

class _WorkItem {
  const _WorkItem(this.title, this.detail, {this.active = true});
  final String title;
  final String detail;
  final bool active;
}

/// Central, code-maintained register of verified operational capabilities.
/// Add a row here only when the corresponding workflow is implemented and tested.
class AdminWorkRegistryScreen extends StatefulWidget {
  const AdminWorkRegistryScreen({super.key});

  @override
  State<AdminWorkRegistryScreen> createState() => _AdminWorkRegistryScreenState();
}

class _AdminWorkRegistryScreenState extends State<AdminWorkRegistryScreen> {
  static const automatic = <_WorkItem>[
    _WorkItem('ग्राहक सेवा चैट का उत्तर', 'मौजूदा CustomerSupportScreen में Gemini, केवल ग्राहक सेवाओं की जानकारी देता है।'),
    _WorkItem('Admin आदेश से Draft बनाना', 'Gemini आदेश का प्रस्ताव मौजूदा Draft Box में रखता है।'),
    _WorkItem('Draft का दूसरा विकल्प बनाना', 'Admin के अनुरोध पर Gemini अलग विकल्प Draft में जोड़ता है।'),
    _WorkItem('विशेष सेवा के लिए उम्मीदवार मिलान', 'नई special-service booking के बाद Gemini serviceWorkers में उपयुक्त उम्मीदवार खोजकर matchingDrafts में प्रस्ताव रखता है।'),
    _WorkItem('विवाह परिचय उम्मीदवार मिलान', 'मौजूदा approved marriageProfiles से उम्मीदवार प्रस्ताव बनते हैं; अंतिम निर्णय Admin का है।'),
    _WorkItem('गाड़ी / कमरा / Catering provider matching', 'Admin dashboard खुलते ही और उसके खुले रहने पर हर 10 मिनट Gemini pending requests के लिए केवल approved और city-matched providers में से एक प्रस्ताव बनाता है; Admin का Accept/Reject अंतिम रहता है.'),
    _WorkItem('स्वीकृत उत्पाद बदलाव लागू करना', 'Admin Accept के बाद सुरक्षित सूची में मौजूद उत्पाद की कीमत, उपलब्धता, नाम, विवरण, categoryId या discount बदलकर दोबारा पढ़कर जाँचा जाता है।'),
    _WorkItem('Category ग्राहक फोन पर दिखाना / छिपाना', 'Admin Accept के बाद Firestore की साझा सूची बदलती है; MenuItemStore ग्राहक उपकरणों पर live settings सुनकर छिपी Category के उत्पाद हटाता है।'),
    _WorkItem('केंद्रीय ग्राहक संपर्क सेटिंग बदलना', 'Admin Accept के बाद अनुमत contactSettings fields Firestore में लिखकर दोबारा पढ़े जाते हैं।'),
    _WorkItem('Poster प्रकाशित करना', 'Admin Accept के बाद मौजूदा vector poster generator चित्र बनाता है; आकार-सीमा के भीतर Firestore पर प्रकाशित करके दोबारा जाँचता है।'),
  ];

  static const admin = <_WorkItem>[
    _WorkItem('UPI / PayPal भुगतान जानकारी भरना', 'Admin मौजूदा Payment Settings में अपनी वास्तविक UPI, QR और PayPal account/link जानकारी भरता है।'),
    _WorkItem('भुगतान / UTR की जाँच', 'UPI/बैंक/PayPal भुगतान सही मिला या नहीं, Admin स्वयं जाँचता है।'),
    _WorkItem('Draft Accept / Reject / Another Option', 'हर प्रस्ताव पर अंतिम बटन Admin दबाता है; Accept के बाद ही अनुमत Action चलता है।'),
    _WorkItem('दोनों पक्षों की अलग सहमति और अंतिम Match', 'सहमति की पुष्टि, संपर्क साझा करना और Match पक्का करना Admin का निर्णय है।'),
    _WorkItem('Admin पहचान, सुरक्षा और पहुँच', 'Admin login, सुरक्षा विकल्प और संवेदनशील सेटिंग Admin के नियंत्रण में हैं।'),
    _WorkItem('ऑर्डर और बुकिंग का अंतिम निर्णय', 'ऑर्डर/बुकिंग की पुष्टि, अस्वीकृति और ग्राहक से आवश्यक संपर्क Admin संभालता है।'),
  ];

  int get _automaticCount => automatic.where((e) => e.active).length;
  int get _adminCount => admin.where((e) => e.active).length;
  int get _total => _automaticCount + _adminCount;
  double get _percent => _total == 0 ? 0 : _automaticCount * 100 / _total;

  Widget _panel(String title, IconData icon, List<_WorkItem> items, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: color.withOpacity(.35))),
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text('${items.where((e) => e.active).length} काम चालू'),
        children: [
          for (final item in items)
            ListTile(
              dense: false,
              leading: Icon(item.active ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                color: item.active ? AppTheme.emerald : Colors.orange),
              title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(item.detail),
              trailing: Text(item.active ? 'चालू है' : 'बनाना बाकी',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900,
                  color: item.active ? AppTheme.emerald : Colors.orange)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('काम का बँटवारा', maxLines: 1, overflow: TextOverflow.ellipsis))])),
    body: ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppTheme.forest, AppTheme.emerald]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.gold),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('वर्तमान काम की गिनती', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _metric('कुल काम', _total),
              _metric('Automatic', _automaticCount),
              _metric('Admin', _adminCount),
            ]),
            const SizedBox(height: 12),
            Text('Automatic अनुपात: ${_percent.toStringAsFixed(1)}%',
              style: const TextStyle(color: Color(0xFFFFD978), fontSize: 21, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            const Text('गिनती केवल नीचे दर्ज और कोड में मौजूद workflows की है; यह पूरे App के हर छोटे काम या 95% लक्ष्य का दावा नहीं है.',
              style: TextStyle(color: Colors.white, fontSize: 11, height: 1.4)),
          ]),
        ),
        _panel('Admin करेगा', Icons.admin_panel_settings_rounded, admin, AppTheme.gold),
        _panel('Automatic होगा', Icons.auto_awesome_rounded, automatic, AppTheme.emerald),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Text('सूची केंद्रीय code registry से बनती है। नया workflow चालू होने पर उसकी verified entry इसी registry में जोड़नी होगी; केवल स्क्रीन पर नाम जोड़ना पर्याप्त नहीं है। इस समय वाहन/कमरा/Catering provider match का कोई verified provider-data workflow नहीं मिला, इसलिए उसे चालू काम में नहीं गिना गया।',
            style: TextStyle(fontSize: 11, height: 1.45)),
        ),
      ],
    ),
  );

  Widget _metric(String label, int value) => Column(children: [
    Text('$value', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
    Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
  ]);
}
