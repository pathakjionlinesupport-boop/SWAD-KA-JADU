import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'admin_draft_manager_screen.dart';
import 'admin_gemini_matching_screen.dart';
import 'admin_service_matching_screen.dart';
import 'admin_government_schemes_screen.dart';

class AdminSmartDraftBoxScreen extends StatelessWidget {
  const AdminSmartDraftBoxScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Widget _section(BuildContext context, IconData icon, String title, String detail, Widget screen) =>
      Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          minVerticalPadding: 14,
          leading: Icon(icon, size: 28),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
          subtitle: Text(detail),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _open(context, screen),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [
      BrandEmblem(size: 30), const SizedBox(width: 9),
      const Expanded(child: Text('SMART DRAFT BOX', maxLines: 1, overflow: TextOverflow.ellipsis)),
    ])),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: Text('सभी प्रकार के प्रस्ताव एक ही प्रवेश स्थान पर। हर पुराने Draft store और उसकी मंजूरी प्रक्रिया सुरक्षित रखी गई है।',
          style: TextStyle(fontSize: 13)),
      ),
      _section(context, Icons.inbox_rounded, 'सामान्य और सरकारी Draft', 'Admin / Intelligent Draft, सरकारी योजना और नौकरी Draft; Accept · Reject · दूसरा विकल्प', AdminDraftManagerScreen()),
      _section(context, Icons.favorite_rounded, 'विवाह और विशेष सेवा Matching Draft', 'दोनों पक्षों की सहमति और Admin अंतिम निर्णय', AdminGeminiMatchingScreen()),
      _section(context, Icons.directions_car_rounded, 'गाड़ी / कमरा / Catering प्रस्ताव', 'AI provider suggestions और Admin approval', const AdminServiceMatchingScreen()),
      _section(context, Icons.account_balance_rounded, 'सरकारी स्कीम अनुरोध और प्रबंधन', 'सरकारी स्कीम queue और मौजूदा processing स्क्रीन', const AdminGovernmentSchemesScreen()),
    ]),
  );
}
