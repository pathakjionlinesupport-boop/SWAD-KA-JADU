import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'admin_intelligent_diary_screen.dart';
import 'admin_owner_manual_screen.dart';
import 'admin_work_registry_screen.dart';

class AdminOperationsHubScreen extends StatelessWidget {
  const AdminOperationsHubScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Widget _section(BuildContext context, IconData icon, String title, String detail, Widget screen) =>
      Card(
        margin: const EdgeInsets.only(bottom: 10),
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
      const Expanded(child: Text('डायरी और मैन्युअल')),
    ])),
    body: ListView(padding: const EdgeInsets.all(14), children: [
      const Text('तीनों पुराने हिस्से पूरे रूप में उपलब्ध हैं। यह केवल एक साझा प्रवेश-द्वार है।'),
      const SizedBox(height: 12),
      _section(context, Icons.menu_book_rounded, 'Intelligent Diary · वास्तविक काम का रिकॉर्ड',
        'काम, तरीका, जिम्मेदार, कारण, परिणाम, सफल/फेल और बाकी काम',
        const AdminIntelligentDiaryScreen()),
      _section(context, Icons.help_outline_rounded, 'मेरे लिए मैन्युअल',
        'आसान हिंदी में Chat, Draft, Order, Manual और सुरक्षा की गाइड',
        const AdminOwnerManualScreen()),
      _section(context, Icons.list_alt_rounded, 'पुरानी Work Registry · कार्य सूची',
        'पहले से मौजूद workflow सूची और roadmap; वास्तविक diary अलग है',
        const AdminWorkRegistryScreen()),
    ]),
  );
}
