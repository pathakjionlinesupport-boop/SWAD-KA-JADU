import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'admin_service_controls_screen.dart';
import 'admin_food_city_controls_screen.dart';
import 'admin_provider_approval_screen.dart';
import 'admin_customer_directory_screen.dart';
import 'admin_membership_cards_screen.dart';
import 'admin_payment_settings_screen.dart';
import 'admin_platform_settings_screen.dart';
import 'admin_local_security_screen.dart';
import 'admin_ai_provider_screen.dart';
import 'admin_operations_hub_screen.dart';
import 'admin_government_schemes_screen.dart';
import 'daily_update_sources_screen.dart';
import 'admin_poster_visibility_screen.dart';
import 'admin_gemini_chat_screen.dart';
import 'admin_smart_manual_guide_screen.dart';
import 'admin_platform_catalogue_screen.dart';
import '../services/app_update_service.dart';

class AdminManualSettingsScreen extends StatefulWidget {
  const AdminManualSettingsScreen({super.key});

  @override
  State<AdminManualSettingsScreen> createState() => _AdminManualSettingsScreenState();
}

class _AdminManualSettingsScreenState extends State<AdminManualSettingsScreen> {
  final _search = TextEditingController();

  late final List<_ManualBox> _boxes = [
    _ManualBox('सेवा नियंत्रण', 'मौजूदा 7 सेवा स्विच और Food city; 53 उप-सेवा, नाम और आइकॉन संपादन अभी बाकी', 'service module city subservice rename icon',
      _ManualGroupScreen(title: 'सेवा नियंत्रण', links: [
        _ManualLink('7 सेवा और 53 उप-सेवा कैटलॉग', 'नाम बदलें, उप-सेवा चालू/बंद और नई उप-सेवा जोड़ें', const AdminPlatformCatalogueScreen()),
        _ManualLink('सभी सेवाएँ चालू / बंद', 'मौजूदा सेवा स्विच', const AdminServiceControlsScreen()),
        _ManualLink('खाना: शहर चालू / बंद', 'मौजूदा Food city सूची', const AdminFoodCityControlsScreen()),
      ])),
    _ManualBox('खाना', 'मौजूदा Products approval tab; पूरा कैटलॉग, कीमत, छूट और फोटो संपादन अभी बाकी', 'food menu product price discount photo category',
      const AdminProviderApprovalScreen(initialTabIndex: 2)),
    _ManualBox('Provider और मंजूरी', 'Worker, Restaurant, Vehicle, Room, Catering और Marriage आवेदन', 'provider worker restaurant approval partner vehicle room catering marriage',
      const AdminProviderApprovalScreen()),
    _ManualBox('ग्राहक और सदस्यता', 'ग्राहक रिकॉर्ड और Membership card सेटिंग', 'customer directory member membership card',
      _ManualGroupScreen(title: 'ग्राहक और सदस्यता', links: [
        _ManualLink('ग्राहक जानकारी', 'मौजूदा ग्राहक रिकॉर्ड', AdminCustomerDirectoryScreen()),
        _ManualLink('सदस्यता कार्ड', 'मौजूदा कार्ड नियंत्रण', const AdminMembershipCardsScreen()),
      ])),
    _ManualBox('सरकारी स्कीम, नौकरी और 500 विषय', 'स्कीम/नौकरी अनुरोध और 500 विषय-स्रोत की जानकारी; विषय संपादन अभी बाकी', 'government scheme job topic daily update 500',
      _ManualGroupScreen(title: 'सरकारी स्कीम, नौकरी और 500 विषय', links: [
        _ManualLink('सरकारी स्कीम / नौकरी अपडेट', 'मौजूदा request queue और स्थिति', const AdminGovernmentSchemesScreen()),
        _ManualLink('500 विषय और स्रोत स्थिति', 'विषयों की उपलब्धता और API स्रोत विवरण', const DailyUpdateSourcesScreen()),
      ])),
    _ManualBox('पोस्टर', 'केवल मौजूदा प्रकाशित Poster दिखाएँ या छिपाएँ', 'poster banner show hide published',
      const AdminPosterVisibilityScreen()),
    _ManualBox('संपर्क और पेमेंट', 'फोन, WhatsApp, QR, UPI और बैंक विवरण', 'contact phone whatsapp payment qr upi bank',
      _ManualGroupScreen(title: 'संपर्क और पेमेंट', links: [
        _ManualLink('फोन और संपर्क सेटिंग', 'ग्राहक को दिखने वाली संपर्क जानकारी', const AdminPlatformSettingsScreen()),
        _ManualLink('पेमेंट और QR सेटिंग', 'मौजूदा UPI, QR और बैंक विवरण', const AdminPaymentSettingsScreen()),
      ])),
    _ManualBox('कूड़ादान', 'मौजूदा स्रोत में साझा Restore / Undo कूड़ादान नहीं मिला', 'trash recycle restore undo deleted bin',
      const AdminTrashReadinessScreen()),
    _ManualBox('सुरक्षा', 'मौजूदा PIN और fingerprint / biometric सुरक्षा', 'security pin fingerprint biometric authenticator',
      AdminLocalSecurityScreen()),
    _ManualBox('डायरी, मैन्युअल, AI, Update / Rollback', 'Intelligent Diary, मैन्युअल, AI Provider, Update और Rollback प्रवेश', 'diary manual ai provider update rollback build',
      _ManualGroupScreen(title: 'डायरी, मैन्युअल, AI, Update / Rollback', links: [
        _ManualLink('Smart Manual Guide', 'हर काम की खोज, Chat कमांड, Manual steps, Draft और सुरक्षा नियम', const AdminSmartManualGuideScreen()),
        _ManualLink('डायरी और Work Registry', 'Intelligent Diary, Owner Manual और Work Registry', const AdminOperationsHubScreen()),
        _ManualLink('AI Provider', 'मौजूदा Provider / Model और connection check', const AdminAiProviderScreen()),
        _ManualLink('ऐप अपडेट जाँचें', 'मौजूदा in-app updater', _ActionScreen(onOpen: () => AppUpdateService.instance.checkForUpdate(manual: true))),
        _ManualLink('Chat और Rollback', 'मौजूदा Chat में Build जाँच और पुराना सफल Build वापस लाने का विकल्प', AdminGeminiChatScreen()),
      ])),
  ];

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final visible = _boxes.where((box) =>
      query.isEmpty || ('${box.title} ${box.detail} ${box.keywords}').toLowerCase().contains(query)
    ).toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: Row(children: [
        BrandEmblem(size: 30), const SizedBox(width: 9),
        const Expanded(child: Text('MANUAL SETTING', maxLines: 1, overflow: TextOverflow.ellipsis)),
      ])),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 4), child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Manual में खोजें — सेवा, शहर, खाना, ग्राहक…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isEmpty ? null : IconButton(
              onPressed: () { _search.clear(); setState(() {}); },
              icon: const Icon(Icons.close_rounded),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        )),
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: Text(
          '10 मुख्य बॉक्स। पुराने screens और data को हटाने के बजाय जहाँ उपलब्ध हैं वहीं से जोड़ा गया है।',
          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
        )),
        Expanded(child: visible.isEmpty
          ? const Center(child: Text('इस नाम से कोई Manual विकल्प नहीं मिला।'))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final box = visible[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${_boxes.indexOf(box) + 1}')),
                    title: Text(box.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(box.detail),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _open(context, box.screen),
                  ),
                );
              },
            )),
      ]),
    );
  }
}

class _ManualBox {
  const _ManualBox(this.title, this.detail, this.keywords, this.screen);
  final String title, detail, keywords;
  final Widget screen;
}

class _ManualLink {
  const _ManualLink(this.title, this.detail, this.screen);
  final String title, detail;
  final Widget screen;
}

class _ManualGroupScreen extends StatelessWidget {
  const _ManualGroupScreen({required this.title, required this.links});
  final String title;
  final List<_ManualLink> links;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      for (final link in links)
        Card(child: ListTile(
          title: Text(link.title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(link.detail),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => link.screen)),
        )),
    ]),
  );
}

class AdminTrashReadinessScreen extends StatelessWidget {
  const AdminTrashReadinessScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('कूड़ादान और Restore')),
    body: ListView(padding: const EdgeInsets.all(16), children: const [
      Card(child: Padding(padding: EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('जाँच का परिणाम', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          SizedBox(height: 8),
          Text('जाँचे गए मौजूदा Manual, Draft Store, Provider approval, Diary और Firestore rules में सभी रिकॉर्ड के लिए साझा 30-दिन वाला Trash / Restore / Undo सिस्टम नहीं मिला।'),
          SizedBox(height: 10),
          Text('इसलिए इस स्क्रीन से कोई Delete नहीं किया जाता। पहले सुरक्षित Trash collection, 30-दिन की server-side expiry, जुड़े रिकॉर्ड की गिनती, PIN + fingerprint re-authentication और स्थायी रूप से सुरक्षित रिकॉर्ड की रोक तैयार करनी होगी।'),
          SizedBox(height: 10),
          Text('ऑर्डर, भुगतान-सबूत, ग्राहक रिकॉर्ड और Intelligent Diary को स्थायी रूप से मिटाने का विकल्प नहीं बनाया जाएगा।'),
        ],
      ))),
    ]),
  );
}

class _ActionScreen extends StatelessWidget {
  const _ActionScreen({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        onOpen();
        Navigator.of(context).maybePop();
      }
    });
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
