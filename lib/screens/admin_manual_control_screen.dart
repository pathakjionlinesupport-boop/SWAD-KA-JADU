import 'package:flutter/material.dart';
import '../services/category_visibility_store.dart';
import '../theme/app_theme.dart';

class AdminManualControlScreen extends StatefulWidget {
  const AdminManualControlScreen({super.key});
  @override
  State<AdminManualControlScreen> createState() => _AdminManualControlScreenState();
}

class _AdminManualControlScreenState extends State<AdminManualControlScreen> {
  bool _loading = true;
  static const List<Map<String, dynamic>> _categories = [
    {'id': 'breakfast', 'title': 'इंडियन नाश्ता', 'subtitle': 'सुबह का स्वाद', 'icon': Icons.free_breakfast_rounded},
    {'id': 'indian', 'title': 'इंडियन फूड', 'subtitle': 'देसी जायका', 'icon': Icons.restaurant_rounded},
    {'id': 'fast_food', 'title': 'फास्ट फूड', 'subtitle': 'झटपट स्वाद', 'icon': Icons.fastfood_rounded},
    {'id': 'chinese', 'title': 'चाइनीज', 'subtitle': 'मसालेदार मजा', 'icon': Icons.ramen_dining_rounded},
    {'id': 'south_indian', 'title': 'साउथ इंडियन', 'subtitle': 'दक्षिण भारतीय स्वाद', 'icon': Icons.dinner_dining_rounded},
    {'id': 'snacks', 'title': 'स्नैक्स', 'subtitle': 'हल्की भूख का साथी', 'icon': Icons.tapas_rounded},
  ];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    await CategoryVisibilityStore.instance.load();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggle(String id, bool enabled) async {
    final saved = await CategoryVisibilityStore.instance.setVisible(id, enabled);
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कम-से-कम एक कैटेगरी चालू रहनी चाहिए।')));
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = CategoryVisibilityStore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('MANUAL CONTROL CENTER')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ग्राहक मेन्यू नियंत्रण', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppTheme.forest)),
            const SizedBox(height: 7),
            const Text('मुख्य स्क्रीन पर दिखाई देने वाली फूड कैटेगरी यहाँ से नियंत्रित करें। सेटिंग इसी डिवाइस में सुरक्षित रहती है।'),
            const SizedBox(height: 8),
            Text('चालू: ${store.visible.value.length} / ${_categories.length}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.emerald)),
          ]))),
          const SizedBox(height: 8),
          ..._categories.map((item) {
            final id = item['id'] as String;
            return Card(child: SwitchListTile(
              secondary: Icon(item['icon'] as IconData, color: AppTheme.emerald),
              title: Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(item['subtitle'] as String),
              value: store.visible.value.contains(id),
              activeColor: AppTheme.emerald,
              onChanged: (value) => _toggle(id, value),
            ));
          }),
          const SizedBox(height: 8),
          const Text('यह नियंत्रण केवल कैटेगरी दिखाने/छिपाने के लिए है। इससे भुगतान, ऑर्डर या AI अनुमतियाँ नहीं बदलतीं।', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
        ],
      ),
    );
  }
}
