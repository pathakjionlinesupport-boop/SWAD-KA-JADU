import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../services/world_directory_service.dart';

class CustomerLocationSettingsScreen extends StatefulWidget {
  const CustomerLocationSettingsScreen({super.key});
  @override
  State<CustomerLocationSettingsScreen> createState() => _CustomerLocationSettingsScreenState();
}

class _CustomerLocationSettingsScreenState extends State<CustomerLocationSettingsScreen> {
  late String _code = AppSettings.instance.country.value;
  late String _name = AppSettings.instance.countryName.value;
  late String _currency = AppSettings.instance.currencyCode.value;
  late final _city = TextEditingController(text: AppSettings.instance.city.value);
  final _search = TextEditingController();
  bool _saving = false;

  @override
  void dispose() { _city.dispose(); _search.dispose(); super.dispose(); }

  Future<void> _selectCountry() async {
    final selected = await showModalBottomSheet<WorldCountry>(
      context: context, isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) => SafeArea(
        child: SizedBox(height: MediaQuery.of(ctx).size.height * .78, child: Column(children: [
          Padding(padding: const EdgeInsets.all(12), child: TextField(
            controller: _search, onChanged: (_) => setSheetState(() {}),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'देश खोजें / Search country'),
          )),
          Expanded(child: FutureBuilder<List<WorldCountry>>(
            future: WorldDirectoryService.instance.countries(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text('देशों की सूची नहीं मिली: ${snapshot.error}'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final q = _search.text.trim().toLowerCase();
              final items = snapshot.data!.where((item) => q.isEmpty || item.name.toLowerCase().contains(q) || item.code.toLowerCase() == q).toList();
              return ListView.builder(itemCount: items.length, itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  title: Text(item.name),
                  subtitle: Text('${item.code} · ${item.currencyCode.isEmpty ? 'Currency unavailable' : item.currencyCode}'),
                  onTap: () => Navigator.pop(ctx, item),
                );
              });
            },
          )),
        ])),
      )),
    );
    _search.clear();
    if (selected != null && mounted) setState(() {
      _code = selected.code; _name = selected.name; _currency = selected.currencyCode;
    });
  }

  Future<void> _save() async {
    if (_city.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('शहर का नाम भरें।')));
      return;
    }
    setState(() => _saving = true);
    try {
      await AppSettings.instance.saveSelection(
        languageCode: AppSettings.instance.language.value,
        countryCode: _code, countryDisplayName: _name,
        currency: _currency, cityName: _city.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('देश और शहर अपडेट हुए।')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्थान सेव नहीं हुआ: $e')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('देश और शहर')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('देश बदलने पर मुद्रा कोड अपने-आप देश की सूची से चुना जाएगा।'),
      const SizedBox(height: 14),
      OutlinedButton.icon(onPressed: _selectCountry, icon: const Icon(Icons.public), label: Text('$_name ($_code)')),
      const SizedBox(height: 10),
      TextField(controller: _city, decoration: const InputDecoration(labelText: 'शहर / City', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      ListTile(leading: const Icon(Icons.currency_exchange), title: const Text('मुद्रा कोड'), subtitle: Text(_currency.isEmpty ? 'इस देश के लिए मुद्रा सूची में नहीं मिली' : _currency)),
      const SizedBox(height: 20),
      FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'सेव हो रहा है…' : 'देश और शहर सेव करें')),
    ]),
  );
}
