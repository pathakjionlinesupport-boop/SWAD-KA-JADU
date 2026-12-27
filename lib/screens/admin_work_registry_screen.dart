import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../theme/app_theme.dart';

enum _RunMode { automatic, adminButton, adminApproval }

class _WorkItem {
  const _WorkItem(this.title, this.detail, this.mode);
  final String title;
  final String detail;
  final _RunMode mode;
}

class AdminWorkRegistryScreen extends StatelessWidget {
  const AdminWorkRegistryScreen({super.key});

  // The original 16 business workflows are counted once each. Matching
  // workflows also expose a manual button fallback when Intelligent is OFF.
  static const _items = <_WorkItem>[
    _WorkItem('ग्राहक चैट का उत्तर',
        'ग्राहक संदेश भेजने पर Gemini जवाब देता है; Admin approval या निजी Admin tools इसमें शामिल नहीं हैं।',
        _RunMode.automatic),
    _WorkItem('नई विशेष सेवा बुकिंग पर उम्मीदवार खोजना',
        'नई pending booking पर matching draft अपने-आप बनता है, लेकिन Admin ऐप online और signed-in होना चाहिए। Intelligent OFF पर Admin Matching screen से manual Run कर सकता है।',
        _RunMode.automatic),
    _WorkItem('Admin आदेश से Draft बनाना',
        'Admin Chat में मान्य command देने पर ही Draft बनता है।',
        _RunMode.adminButton),
    _WorkItem('Draft का दूसरा विकल्प',
        'Admin के Another Option बटन से मूल Draft को बदले बिना नया विकल्प बनता है।',
        _RunMode.adminButton),
    _WorkItem('विवाह उम्मीदवार matching',
        'मंजूर विवाह प्रोफाइल पर Intelligent ON और Admin ऐप online होने पर प्रस्ताव अपने-आप बनता है; OFF पर Admin Run button से चला सकता है।',
        _RunMode.automatic),
    _WorkItem('गाड़ी / कमरा / Catering provider matching',
        'नई pending यात्रा या Catering booking पर approved provider का प्रस्ताव अपने-आप बनता है; Admin ऐप online होना जरूरी है। Admin manual matching button भी उपलब्ध है।',
        _RunMode.automatic),
    _WorkItem('उत्पाद बदलाव लागू करना',
        'केवल allow-listed product बदलाव Admin के Draft Accept के बाद लागू और read-back verify होते हैं।',
        _RunMode.adminApproval),
    _WorkItem('Category दिखाना / छिपाना',
        'साझा Category visibility केवल Admin Draft Accept के बाद बदलती है।',
        _RunMode.adminApproval),
    _WorkItem('ग्राहक संपर्क सेटिंग बदलना',
        'Customer-facing contact settings केवल Admin Draft Accept के बाद बदलती हैं।',
        _RunMode.adminApproval),
    _WorkItem('Poster प्रकाशित करना',
        'तैयार poster केवल Admin Draft Accept के बाद प्रकाशित होता है।',
        _RunMode.adminApproval),
    _WorkItem('भुगतान जानकारी भरना',
        'Admin मौजूदा UPI, QR और उपलब्ध manual PayPal विवरण Payment Settings में भरता है।',
        _RunMode.adminButton),
    _WorkItem('भुगतान / UTR सत्यापन',
        'Admin बैंक / payment provider में लेन-देन देखकर भुगतान सत्यापित या अस्वीकार करता है; auto-verification नहीं है।',
        _RunMode.adminButton),
    _WorkItem('Draft Accept / Reject',
        'हर Draft का अंतिम Accept या Reject Admin करता है; Reject पर Draft record हटाया जाता है।',
        _RunMode.adminApproval),
    _WorkItem('दोनों पक्षों की सहमति और Match',
        'दोनों पक्षों की अलग-अलग स्पष्ट सहमति जाँचने के बाद ही Admin अंतिम Match करता है।',
        _RunMode.adminApproval),
    _WorkItem('Admin पहचान और सुरक्षा',
        'Admin login, owner verification, सुरक्षा विकल्प और access नियंत्रण Admin के पास रहते हैं।',
        _RunMode.adminButton),
    _WorkItem('ऑर्डर और बुकिंग का अंतिम निर्णय',
        'बुकिंग की पुष्टि / अस्वीकृति और आवश्यक ग्राहक संपर्क Admin करता है।',
        _RunMode.adminButton),
  ];

  static double _percent(int count) => count * 100 / _items.length;

  @override
  Widget build(BuildContext context) {
    final automatic = _items.where((e) => e.mode == _RunMode.automatic).toList();
    final buttons = _items.where((e) => e.mode == _RunMode.adminButton).toList();
    final approvals = _items.where((e) => e.mode == _RunMode.adminApproval).toList();
    String pct(int count) => '${_percent(count).toStringAsFixed(1)}%';

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          BrandEmblem(size: 30),
          const SizedBox(width: 9),
          const Expanded(child: Text('काम का बँटवारा', maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      ),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('काम कैसे चलता है', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
              const SizedBox(height: 8),
              Text('कुल ${_items.length} काम • अपने-आप: ${automatic.length} (${pct(automatic.length)}) • Admin button: ${buttons.length} (${pct(buttons.length)}) • Admin मंजूरी: ${approvals.length} (${pct(approvals.length)})'),
              const SizedBox(height: 8),
              const Text('Matching के automatic triggers Admin ऐप के Firestore listeners में चलते हैं। इसलिए Admin ऐप बंद / offline हो तो नया matching draft उसी समय नहीं बनेगा। Intelligent OFF या setting पढ़ने में त्रुटि होने पर automatic matching रुकती है; Admin manual Run button इस्तेमाल कर सकता है। किसी matching से booking अपने-आप confirm नहीं होती।'),
            ]),
          ),
        ),
        _section('अपने-आप चलता है', Icons.autorenew_rounded, automatic, AppTheme.emerald),
        _section('Admin के button से चलता है', Icons.touch_app_rounded, buttons, AppTheme.gold),
        _section('Admin की मंजूरी चाहिए', Icons.verified_user_rounded, approvals, Colors.blueGrey),
      ]),
    );
  }

  Widget _section(String title, IconData icon, List<_WorkItem> items, Color color) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: ExpansionTile(
      initiallyExpanded: true,
      leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text('${items.length} काम'),
      children: [
        for (final item in items)
          ListTile(
            dense: true,
            leading: Icon(Icons.check_circle_rounded, color: color),
            title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(item.detail),
          ),
      ],
    ),
  );
}
