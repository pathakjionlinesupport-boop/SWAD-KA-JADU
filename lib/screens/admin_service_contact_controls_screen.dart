import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'admin_platform_settings_screen.dart';
import 'admin_service_controls_screen.dart';
import 'admin_food_city_controls_screen.dart';

class AdminServiceContactControlsScreen extends StatelessWidget {
  const AdminServiceContactControlsScreen({super.key});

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
      const Expanded(child: Text('सेवा और संपर्क नियंत्रण')),
    ])),
    body: ListView(padding: const EdgeInsets.all(14), children: [
      const Text('तीनों पुराने नियंत्रण अपने पूरे विकल्पों सहित यहीं उपलब्ध हैं। किसी सेटिंग या सेवा को हटाया नहीं गया।'),
      const SizedBox(height: 12),
      _section(context, Icons.contact_phone_rounded, 'केंद्रीय ऐप और संपर्क सेटिंग',
        'ग्राहक को दिखने वाली फोन, WhatsApp, ईमेल, वेबसाइट और सोशल लिंक',
        const AdminPlatformSettingsScreen()),
      _section(context, Icons.toggle_on_rounded, 'सभी सेवाएँ चालू / बंद',
        'Intelligent ON/OFF और सभी सेवा मॉड्यूल के स्विच',
        const AdminServiceControlsScreen()),
      _section(context, Icons.location_city_rounded, 'खाना: शहर चालू / बंद',
        'Haridwar और अन्य Food service city controls',
        const AdminFoodCityControlsScreen()),
    ]),
  );
}
