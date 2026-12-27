import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../theme/app_theme.dart';

enum _RunMode { automatic, adminButton, adminApproval }
class _WorkItem {
  const _WorkItem(this.title, this.detail, this.mode);
  final String title, detail;
  final _RunMode mode;
}

class AdminWorkRegistryScreen extends StatelessWidget {
  const AdminWorkRegistryScreen({super.key});

  static const _items = <_WorkItem>[
    _WorkItem('ग्राहक चैट का उत्तर', 'ग्राहक संदेश आने पर Gemini जवाब देता है; यह matching approval नहीं करता।', _RunMode.automatic),
    _WorkItem('नई विशेष सेवा बुकिंग पर उम्मीदवार खोजना', 'Admin ऐप online और signed-in होने पर नई pending booking event से matching draft बनता है।', _RunMode.automatic),
    _WorkItem('मंजूर विवाह प्रोफाइल की matching', 'Admin द्वारा profile approve होते ही Intelligent ON होने पर matching draft बनता है।', _RunMode.automatic),
    _WorkItem('नई गाड़ी / कमरा / Catering booking की matching', 'Admin ऐप online और signed-in होने पर booking event से provider proposal बनता है; booking अपने-आप confirm नहीं होती।', _RunMode.automatic),
    _WorkItem('Admin आदेश से Draft बनाना', 'Gemini केवल Admin command मिलने पर Draft बनाता है।', _RunMode.adminButton),
    _WorkItem('Draft का दूसरा विकल्प', 'Admin के Another Option बटन से नया Draft बनता है।', _RunMode.adminButton),
    _WorkItem('Intelligent OFF पर सेवा / विवाह matching', 'Admin matching screen के Run बटन से manual AI matching शुरू कर सकता है।', _RunMode.adminButton),
    _WorkItem('Intelligent OFF पर गाड़ी / कमरा / Catering AI matching', 'Admin matching screen के Run बटन से manual AI provider प्रस्ताव बनाए जा सकते हैं।', _RunMode.adminButton),
    _WorkItem('मंजूर प्रदाता को हाथ से चुनना', 'Admin Orders inbox में booking के लिए approved provider चुनता है; अंतिम booking confirmation अलग Admin action है।', _RunMode.adminButton),
    _WorkItem('भुगतान जानकारी भरना', 'Admin Payment Settings में मौजूदा UPI, QR और PayPal विवरण नियंत्रित करता है।', _RunMode.adminButton),
    _WorkItem('भुगतान / UTR सत्यापन', 'बैंक/PayPal रिकॉर्ड देखकर Admin भुगतान सत्यापित या अस्वीकार करता है।', _RunMode.adminButton),
    _WorkItem('Admin पहचान और सुरक्षा', 'Admin login, security options और access नियंत्रण Admin संभालता है।', _RunMode.adminButton),
    _WorkItem('ऑर्डर और बुकिंग का अंतिम निर्णय', 'पुष्टि, अस्वीकृति और ग्राहक से आवश्यक संपर्क Admin करता है।', _RunMode.adminButton),
    _WorkItem('उत्पाद बदलाव लागू करना', 'Draft Accept के बाद ही allow-listed बदलाव लागू और read-back verify होता है।', _RunMode.adminApproval),
    _WorkItem('Category दिखाना / छिपाना', 'Admin Draft Accept करने पर साझा Firestore setting बदलती है।', _RunMode.adminApproval),
    _WorkItem('ग्राहक संपर्क सेटिंग बदलना', 'Admin Draft Accept के बाद contactSettings बदलती हैं।', _RunMode.adminApproval),
    _WorkItem('Poster प्रकाशित करना', 'Admin Draft Accept के बाद poster प्रकाशित होता है।', _RunMode.adminApproval),
    _WorkItem('Draft Accept / Reject', 'अंतिम निर्णय Admin के Accept/Reject बटन से होता है।', _RunMode.adminApproval),
    _WorkItem('दोनों पक्षों की सहमति और Match', 'दोनों पक्षों की अलग सहमति जाँचकर Admin Match पक्का करता है।', _RunMode.adminApproval),
  ];

  static double _percent(int count) => count * 100 / _items.length;

  @override
  Widget build(BuildContext context) {
    final automatic = _items.where((e) => e.mode == _RunMode.automatic).toList();
    final buttons = _items.where((e) => e.mode == _RunMode.adminButton).toList();
    final approvals = _items.where((e) => e.mode == _RunMode.adminApproval).toList();
    String pct(int count) => '${_percent(count).toStringAsFixed(1)}%';
    return Scaffold(
      appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9),
        const Expanded(child: Text('काम का बँटवारा', maxLines: 1, overflow: TextOverflow.ellipsis))])),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('काम कैसे चलता है', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 8),
          Text('कुल ${_items.length} काम • अपने-आप: ${automatic.length} (${pct(automatic.length)}) • Admin button: ${buttons.length} (${pct(buttons.length)}) • Admin मंजूरी: ${approvals.length} (${pct(approvals.length)})'),
          const SizedBox(height: 6),
          const Text('Automatic matching के लिए Admin ऐप signed-in और internet से जुड़ा होना चाहिए। Intelligent OFF पर Admin के manual matching और provider assignment रास्ते उपलब्ध हैं। किसी matching से booking अपने-आप confirm नहीं होती।'),
        ]))),
        _section('अपने-आप चलता है', Icons.autorenew_rounded, automatic, AppTheme.emerald),
        _section('Admin के button से चलता है', Icons.touch_app_rounded, buttons, AppTheme.gold),
        _section('Admin की मंजूरी चाहिए', Icons.verified_user_rounded, approvals, Colors.blueGrey),
      ]),
    );
  }

  Widget _section(String title, IconData icon, List<_WorkItem> items, Color color) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: ExpansionTile(initiallyExpanded: true, leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text('${items.length} काम'),
      children: [for (final item in items) ListTile(
        dense: true, leading: Icon(Icons.check_circle_rounded, color: color),
        title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(item.detail),
      )]),
  );
}
