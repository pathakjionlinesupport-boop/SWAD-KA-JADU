import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import '../theme/app_theme.dart';

enum _RunMode { automatic, admin }
enum _WorkStatus { active, remaining }

class _WorkItem {
  const _WorkItem(this.title, this.detail, this.mode,
      {this.status = _WorkStatus.active});
  final String title;
  final String detail;
  final _RunMode mode;
  final _WorkStatus status;
}

class AdminWorkRegistryScreen extends StatelessWidget {
  const AdminWorkRegistryScreen({super.key});

  // Sixteen existing workflows are counted once. Five additional roadmap
  // items make the unfinished app-wide automation/control gaps visible.
  static const _items = <_WorkItem>[
    _WorkItem('ग्राहक चैट का उत्तर',
        'ग्राहक संदेश भेजने पर Gemini जवाब देता है; Admin approval या निजी Admin tools इसमें शामिल नहीं हैं।',
        _RunMode.automatic),
    _WorkItem('नई विशेष सेवा बुकिंग पर उम्मीदवार खोजना',
        'नई pending booking पर matching draft अपने-आप बनता है, लेकिन Admin ऐप online और signed-in होना चाहिए। Intelligent OFF पर Admin Matching screen से manual Run कर सकता है।',
        _RunMode.automatic),
    _WorkItem('Admin आदेश से Draft बनाना',
        'Admin Chat में मान्य command देने पर ही Draft बनता है।',
        _RunMode.admin),
    _WorkItem('Draft का दूसरा विकल्प',
        'Admin के Another Option बटन से मूल Draft को बदले बिना नया विकल्प बनता है।',
        _RunMode.admin),
    _WorkItem('विवाह उम्मीदवार matching',
        'मंजूर विवाह प्रोफाइल पर Intelligent ON और Admin ऐप online होने पर प्रस्ताव अपने-आप बनता है; OFF पर Admin Run button से चला सकता है।',
        _RunMode.automatic),
    _WorkItem('गाड़ी / कमरा / Catering provider matching',
        'नई pending यात्रा या Catering booking पर approved provider का प्रस्ताव अपने-आप बनता है; Admin ऐप online होना जरूरी है। Admin manual matching button भी उपलब्ध है।',
        _RunMode.automatic),
    _WorkItem('उत्पाद बदलाव लागू करना',
        'केवल allow-listed product बदलाव Admin के Draft Accept के बाद लागू और read-back verify होते हैं।',
        _RunMode.admin),
    _WorkItem('Category दिखाना / छिपाना',
        'साझा Category visibility केवल Admin Draft Accept के बाद बदलती है।',
        _RunMode.admin),
    _WorkItem('ग्राहक संपर्क सेटिंग बदलना',
        'Customer-facing contact settings केवल Admin Draft Accept के बाद बदलती हैं।',
        _RunMode.admin),
    _WorkItem('Poster प्रकाशित करना',
        'तैयार poster केवल Admin Draft Accept के बाद प्रकाशित होता है।',
        _RunMode.admin),
    _WorkItem('भुगतान जानकारी भरना',
        'Admin मौजूदा UPI, QR और उपलब्ध manual PayPal विवरण Payment Settings में भरता है।',
        _RunMode.admin),
    _WorkItem('भुगतान / UTR सत्यापन',
        'Admin बैंक / payment provider में लेन-देन देखकर भुगतान सत्यापित या अस्वीकार करता है; auto-verification नहीं है।',
        _RunMode.admin),
    _WorkItem('Draft Accept / Reject',
        'हर Draft का अंतिम Accept या Reject Admin करता है; Reject पर Draft record हटाया जाता है।',
        _RunMode.admin),
    _WorkItem('दोनों पक्षों की सहमति और Match',
        'दोनों पक्षों की अलग-अलग स्पष्ट सहमति जाँचने के बाद ही Admin अंतिम Match करता है।',
        _RunMode.admin),
    _WorkItem('Admin पहचान और सुरक्षा',
        'Admin login, owner verification, सुरक्षा विकल्प और access नियंत्रण Admin के पास रहते हैं।',
        _RunMode.admin),
    _WorkItem('ऑर्डर और बुकिंग का अंतिम निर्णय',
        'बुकिंग की पुष्टि / अस्वीकृति और आवश्यक ग्राहक संपर्क Admin करता है।',
        _RunMode.admin),

    // Remaining work: these are not represented as active until implemented.
    _WorkItem('पूरे App के screens/features बदलना, हटाना या ON/OFF करना',
        'मौजूदा Draft Action Service केवल सीमित allow-listed product/category/contact/poster actions लागू करता है। सामान्य app-wide code और screen changes अभी supported नहीं हैं।',
        _RunMode.admin, status: _WorkStatus.remaining),
    _WorkItem('सातों services के लिए city-wise availability control',
        'Global service switches मौजूद हैं और foodCityControls भोजन सेवा के शहर नियंत्रित करता है; बाकी छह services के लिए अलग city-wise controls बाकी हैं।',
        _RunMode.admin, status: _WorkStatus.remaining),
    _WorkItem('हर accepted change का universal rollback',
        'कुछ allow-listed actions reversible हैं; हर screen, setting और content change का automatic snapshot/rollback अभी उपलब्ध नहीं है।',
        _RunMode.admin, status: _WorkStatus.remaining),
    _WorkItem('Admin ऐप offline होने पर matching चलाना',
        'वर्तमान matching triggers Admin ऐप के Firestore listeners में हैं। Admin ऐप बंद/offline होने पर independent server-side matching अभी बाकी है।',
        _RunMode.automatic, status: _WorkStatus.remaining),
    _WorkItem('सभी सात services में 95% end-to-end automation',
        'वर्तमान 16 workflows में automatic 4/16 (25%) और Admin-managed 12/16 (75%) हैं। 95% Intelligent / 5% Admin लक्ष्य अभी पूरा नहीं हुआ है।',
        _RunMode.automatic, status: _WorkStatus.remaining),
  ];

  static String _pct(int count, int total) =>
      total == 0 ? '0.0%' : '${(count * 100 / total).toStringAsFixed(1)}%';

  @override
  Widget build(BuildContext context) {
    final admin = _items.where((e) => e.mode == _RunMode.admin).toList();
    final automatic =
        _items.where((e) => e.mode == _RunMode.automatic).toList();
    final active = _items.where((e) => e.status == _WorkStatus.active).length;
    final remaining = _items.length - active;
    final adminActive =
        admin.where((e) => e.status == _WorkStatus.active).length;
    final automaticActive =
        automatic.where((e) => e.status == _WorkStatus.active).length;

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          BrandEmblem(size: 30),
          const SizedBox(width: 9),
          const Expanded(
              child: Text('INTELLIGENT DIARY · काम का रिकॉर्ड',
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
      ),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Intelligent की कार्य-डायरी',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                  const SizedBox(height: 8),
                  Text('कुल ${_items.length} काम • चालू $active (${_pct(active, _items.length)}) • बाकी $remaining (${_pct(remaining, _items.length)})',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('Admin करेगा: ${admin.length} (चालू $adminActive / बाकी ${admin.length - adminActive}) • Automatic होगा: ${automatic.length} (चालू $automaticActive / बाकी ${automatic.length - automaticActive})'),
                  const SizedBox(height: 8),
                  Text('मौजूदा 16 workflows में Automatic $automaticActive/16 (25%) और Admin $adminActive/16 (75%) हैं। लक्ष्य 95% Intelligent / 5% Admin है; यह अभी पूरा नहीं हुआ।'),
                  const SizedBox(height: 8),
                  const Text('यह कार्य-डायरी code में दर्ज workflows और बाकी काम दिखाती है; इसे वास्तविक समय की execution history न समझें। “चालू” का अर्थ code path मौजूद होना है, हर वास्तविक flow का end-to-end परीक्षण पास होना नहीं।',
                      style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 8),
                  const Text('Matching के मौजूदा automatic triggers Admin ऐप के Firestore listeners में चलते हैं। इसलिए Admin ऐप बंद / offline हो तो नया matching draft उसी समय नहीं बनेगा। किसी matching से booking अपने-आप confirm नहीं होती।',
                      style: TextStyle(fontSize: 12)),
                ]),
          ),
        ),
        _section('Admin करेगा', Icons.admin_panel_settings_rounded, admin,
            AppTheme.gold),
        _section('Automatic होगा', Icons.autorenew_rounded, automatic,
            AppTheme.emerald),
      ]),
    );
  }

  Widget _section(
          String title, IconData icon, List<_WorkItem> items, Color color) =>
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ExpansionTile(
          initiallyExpanded: false,
          leading: Icon(icon, color: color),
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.w900)),
          subtitle: Text(
              '${items.length} काम • चालू ${items.where((e) => e.status == _WorkStatus.active).length} • बाकी ${items.where((e) => e.status == _WorkStatus.remaining).length}'),
          children: [
            for (final item in items)
              ListTile(
                dense: true,
                leading: Icon(
                  item.status == _WorkStatus.active
                      ? Icons.check_circle_rounded
                      : Icons.hourglass_top_rounded,
                  color: item.status == _WorkStatus.active
                      ? AppTheme.emerald
                      : AppTheme.gold,
                ),
                title: Text(item.title,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(item.detail),
                trailing: Text(
                  item.status == _WorkStatus.active ? 'चालू' : 'बाकी',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: item.status == _WorkStatus.active
                        ? AppTheme.emerald
                        : AppTheme.gold,
                  ),
                ),
              ),
          ],
        ),
      );
}
