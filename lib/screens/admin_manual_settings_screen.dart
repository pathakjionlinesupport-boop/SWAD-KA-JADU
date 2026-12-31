import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'admin_service_contact_controls_screen.dart';
import 'admin_operations_hub_screen.dart';
import 'admin_local_security_screen.dart';
import 'admin_customer_directory_screen.dart';
import 'admin_membership_cards_screen.dart';
import 'admin_payment_settings_screen.dart';
import 'admin_provider_approval_screen.dart';
import 'admin_ai_provider_screen.dart';
import '../services/app_update_service.dart';

class AdminManualSettingsScreen extends StatelessWidget {
  const AdminManualSettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Widget _item(BuildContext context, IconData icon, String title, String detail, Widget screen) =>
      Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(icon),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(detail),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _open(context, screen),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [
      BrandEmblem(size: 30), const SizedBox(width: 9),
      const Expanded(child: Text('MANUAL SETTING', maxLines: 1, overflow: TextOverflow.ellipsis)),
    ])),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: Text('Manual Setting के 9 मुख्य बॉक्स। पुराने काम और स्क्रीन अपने अंदर सुरक्षित रखे गए हैं; केवल दोहराए हुए रास्ते हटाए गए हैं।',
          style: TextStyle(fontSize: 13)),
      ),
      _item(context, Icons.tune_rounded, 'सेवा और संपर्क नियंत्रण',
        'केंद्रीय संपर्क, सभी सेवाएँ ON/OFF और खाना शहर — तीनों हिस्से एक जगह',
        const AdminServiceContactControlsScreen()),
      _item(context, Icons.verified_user_rounded, 'Provider और Product मंजूरी',
        'Worker, Restaurant, Product, वाहन/कमरा/Catering और Marriage profile',
        const AdminProviderApprovalScreen()),
      _item(context, Icons.payments_rounded, 'पेमेंट और QR सेटिंग',
        'UPI, QR, बैंक विवरण और PayPal जानकारी', const AdminPaymentSettingsScreen()),
      _item(context, Icons.people_alt_rounded, 'ग्राहक जानकारी',
        'पंजीकृत ग्राहक रिकॉर्ड देखना और खोजना', AdminCustomerDirectoryScreen()),
      _item(context, Icons.card_membership_rounded, 'सदस्यता कार्ड सेटिंग',
        'मौजूदा membership cards का नियंत्रण', const AdminMembershipCardsScreen()),
      _item(context, Icons.security_rounded, 'Admin सुरक्षा',
        'Biometric, Authenticator और recovery विकल्प', AdminLocalSecurityScreen()),
      _item(context, Icons.auto_awesome_rounded, 'AI Provider',
        'मौजूदा AI, मॉडल, Worker कनेक्शन स्थिति और जाँच; API Key ऐप में नहीं',
        const AdminAiProviderScreen()),
      _item(context, Icons.system_update_alt_rounded, 'ऐप अपडेट जाँचें',
        'उपलब्ध ऐप अपडेट की मैन्युअल जाँच',
        _ActionScreen(onOpen: () => AppUpdateService.instance.checkForUpdate(manual: true))),
      _item(context, Icons.menu_book_rounded, 'डायरी और मैन्युअल',
        'Intelligent Diary, मेरे लिए मैन्युअल और Work Registry — तीनों पूरे',
        const AdminOperationsHubScreen()),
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
