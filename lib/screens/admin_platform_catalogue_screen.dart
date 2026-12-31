import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../services/platform_catalogue_service.dart';

IconData _platformServiceIconData(int codePoint) {
  const available = <IconData>[
    Icons.restaurant_menu_rounded,
    Icons.home_repair_service_rounded,
    Icons.temple_hindu_rounded,
    Icons.favorite_rounded,
    Icons.celebration_rounded,
    Icons.travel_explore_rounded,
    Icons.work_rounded,
    Icons.local_shipping_rounded,
  ];
  return available.firstWhere(
    (icon) => icon.codePoint == codePoint,
    orElse: () => Icons.restaurant_menu_rounded,
  );
}
import '../services/app_settings.dart';
import '../services/platform_catalogue_service.dart';

class AdminPlatformCatalogueScreen extends StatefulWidget {
  const AdminPlatformCatalogueScreen({super.key});
  @override
  State<AdminPlatformCatalogueScreen> createState() => _AdminPlatformCatalogueScreenState();
}

class _AdminPlatformCatalogueScreenState extends State<AdminPlatformCatalogueScreen> {
  final _country = TextEditingController(text: AppSettings.instance.country.value);
  final _countryName = TextEditingController(text: AppSettings.instance.countryName.value);
  final _city = TextEditingController(text: AppSettings.instance.city.value);
  bool _saving = false;

  @override
  void dispose() { _country.dispose(); _countryName.dispose(); _city.dispose(); super.dispose(); }

  Future<String?> _ask(String title, String initial) async {
    final controller = TextEditingController(text: initial);
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: controller, autofocus: true, maxLength: 100, decoration: const InputDecoration(border: OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('सेव')),
      ],
    ));
    controller.dispose();
    return value;
  }

  Future<void> _save(PlatformServiceDefinition service, {String? name, List<PlatformSubservice>? subservices, bool? enabled}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await PlatformCatalogueService.instance.saveService(PlatformServiceDefinition(
        id: service.id, name: name ?? service.name, iconCodePoint: service.iconCodePoint,
        sortOrder: service.sortOrder, enabled: enabled ?? service.enabled,
        subservices: subservices ?? service.subservices,
      ));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('सेवा कैटलॉग सेव और सत्यापित हुआ।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('बदलाव नहीं हुआ: $e')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _setSubservice(PlatformServiceDefinition service, PlatformSubservice sub, {String? name, bool? enabled}) async {
    final next = service.subservices.map((item) => item.id == sub.id
      ? PlatformSubservice(id: item.id, name: name ?? item.name, enabled: enabled ?? item.enabled) : item).toList();
    await _save(service, subservices: next);
  }

  Future<void> _chooseServiceIcon(PlatformServiceDefinition service) async {
    const icons = <IconData>[
      Icons.restaurant_menu_rounded, Icons.home_repair_service_rounded,
      Icons.temple_hindu_rounded, Icons.favorite_rounded,
      Icons.celebration_rounded, Icons.travel_explore_rounded,
      Icons.work_rounded, Icons.local_shipping_rounded,
    ];
    final selected = await showDialog<int>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('सेवा का आइकॉन चुनें'),
      content: Wrap(spacing: 10, runSpacing: 10, children: [
        for (final icon in icons)
          IconButton.filledTonal(
            onPressed: () => Navigator.pop(ctx, icon.codePoint),
            icon: Icon(icon),
            tooltip: icon.codePoint.toString(),
          ),
      ]),
    ));
    if (selected == null) return;
    try {
      await PlatformCatalogueService.instance.saveService(PlatformServiceDefinition(
        id: service.id, name: service.name, iconCodePoint: selected,
        sortOrder: service.sortOrder, enabled: service.enabled, subservices: service.subservices,
      ));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('आइकॉन नहीं बदला: $e'))); }
  }

  Future<void> _addSubservice(PlatformServiceDefinition service) async {
    final name = await _ask('नई उप-सेवा का नाम', '');
    if (name == null || name.trim().isEmpty) return;
    final id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    await _save(service, subservices: [...service.subservices, PlatformSubservice(id: id, name: name.trim())]);
  }

  Future<void> _saveAvailability(PlatformServiceDefinition service, bool enabled) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await PlatformCatalogueService.instance.saveLocationAvailability(
        countryCode: _country.text, countryName: _countryName.text, city: _city.text,
        serviceId: service.id, enabled: enabled,
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('देश/शहर की सेवा उपलब्धता सेव हुई।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('देश/शहर नियंत्रण सेव नहीं हुआ: $e')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('सेवा और देश-शहर नियंत्रण')),
    body: StreamBuilder<List<PlatformServiceDefinition>>(
      stream: PlatformCatalogueService.instance.watchServices(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('सेवा कैटलॉग नहीं पढ़ा गया: ${snapshot.error}'));
        final services = snapshot.data ?? PlatformCatalogueService.defaults;
        return ListView(padding: const EdgeInsets.all(12), children: [
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('देश और शहर के अनुसार उपलब्धता', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextField(controller: _country, onChanged: (_) => setState(() {}), textCapitalization: TextCapitalization.characters, maxLength: 2, decoration: const InputDecoration(labelText: 'ISO देश कोड', counterText: ''))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _countryName, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'देश का नाम'))),
            ]),
            TextField(controller: _city, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'शहर का नाम')),
            const SizedBox(height: 8),
            const Text('नीचे हर सेवा के लिए इस देश और शहर की उपलब्धता अलग से चालू/बंद करें।'),
          ]))),
          for (final service in services)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ExpansionTile(
                leading: Icon(_platformServiceIconData(service.iconCodePoint)),
                title: Text(service.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                subtitle: Text('${service.subservices.length} उप-सेवाएँ · ${service.enabled ? 'सेवा चालू' : 'सेवा बंद'}'),
                trailing: Switch(value: service.enabled, onChanged: _saving ? null : (v) => _save(service, enabled: v)),
                children: [
                  ListTile(
                    title: const Text('सेवा का नाम बदलें'),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: _saving ? null : () async { final value = await _ask('सेवा का नाम', service.name); if (value != null && value.isNotEmpty) await _save(service, name: value); },
                  ),
                  ListTile(
                    title: const Text('सेवा का आइकॉन बदलें'),
                    trailing: const Icon(Icons.palette_outlined),
                    onTap: _saving ? null : () => _chooseServiceIcon(service),
                  ),
                  for (final sub in service.subservices)
                    ListTile(
                      dense: true,
                      title: Text(sub.name),
                      subtitle: Text(sub.id),
                      leading: const Icon(Icons.subdirectory_arrow_right_rounded),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(onPressed: _saving ? null : () async { final value = await _ask('उप-सेवा का नाम बदलें', sub.name); if (value != null && value.isNotEmpty) await _setSubservice(service, sub, name: value); }, icon: const Icon(Icons.edit_outlined)),
                        Switch(value: sub.enabled, onChanged: _saving ? null : (v) => _setSubservice(service, sub, enabled: v)),
                      ]),
                    ),
                  Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                    onPressed: _saving ? null : () => _addSubservice(service),
                    icon: const Icon(Icons.add), label: const Text('नई उप-सेवा जोड़ें'),
                  )),
                  const Divider(),
                  StreamBuilder(
                    stream: _country.text.trim().length == 2 && _city.text.trim().isNotEmpty
                      ? PlatformCatalogueService.instance.watchLocationAvailability(_country.text, _city.text)
                      : null,
                    builder: (context, availabilitySnapshot) {
                      final map = availabilitySnapshot.data?.data()?['serviceAvailability'];
                      final active = map is Map ? map[service.id] == true : false;
                      return SwitchListTile(
                        title: Text('${_country.text.toUpperCase()} · ${_city.text} में उपलब्ध'),
                        subtitle: const Text('देश कोड और शहर भरकर ही चालू/बंद करें।'),
                        value: active,
                        onChanged: _saving || _country.text.trim().length != 2 || _city.text.trim().isEmpty ? null : (v) => _saveAvailability(service, v),
                      );
                    },
                  ),
                ],
              ),
            ),
        ]);
      },
    ),
  );
}
