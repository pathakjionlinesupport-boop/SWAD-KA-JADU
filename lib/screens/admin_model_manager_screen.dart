import 'package:flutter/material.dart';
import '../services/admin_ai_model_store.dart';
import '../theme/app_theme.dart';

class AdminModelManagerScreen extends StatefulWidget {
  const AdminModelManagerScreen({super.key});
  @override
  State<AdminModelManagerScreen> createState() => _AdminModelManagerScreenState();
}

class _AdminModelManagerScreenState extends State<AdminModelManagerScreen> {
  List<AdminAiModel> _models = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final models = await AdminAiModelStore.instance.load();
    if (!mounted) return;
    setState(() { _models = models; _loading = false; });
  }

  Future<void> _edit([AdminAiModel? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final provider = TextEditingController(text: existing?.provider ?? '');
    final role = TextEditingController(text: existing?.role ?? '');
    final capabilities = TextEditingController(text: existing?.capabilities ?? '');
    final key = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(existing == null ? 'नया AI मॉडल जोड़ें' : 'AI मॉडल संपादित करें'),
      content: Form(key: key, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: name, decoration: const InputDecoration(labelText: 'मॉडल का नाम'), validator: (v) => v == null || v.trim().isEmpty ? 'नाम जरूरी है' : null),
        TextFormField(controller: provider, decoration: const InputDecoration(labelText: 'कंपनी / Provider'), validator: (v) => v == null || v.trim().isEmpty ? 'Provider जरूरी है' : null),
        TextFormField(controller: role, decoration: const InputDecoration(labelText: 'नियुक्त भूमिका'), validator: (v) => v == null || v.trim().isEmpty ? 'भूमिका जरूरी है' : null),
        TextFormField(controller: capabilities, maxLines: 3, decoration: const InputDecoration(labelText: 'क्षमताएँ / जिम्मेदारियाँ'), validator: (v) => v == null || v.trim().isEmpty ? 'क्षमताएँ लिखें' : null),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करें')),
        ElevatedButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(dialogContext, true); }, child: const Text('सेव करें')),
      ],
    ));
    if (saved == true) {
      final model = AdminAiModel(
        id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.text.trim(), provider: provider.text.trim(),
        role: role.text.trim(), capabilities: capabilities.text.trim(),
        enabled: existing?.enabled ?? true,
      );
      final list = List<AdminAiModel>.from(_models);
      final index = list.indexWhere((item) => item.id == model.id);
      if (index < 0) { list.add(model); } else { list[index] = model; }
      await AdminAiModelStore.instance.save(list);
      await _load();
    }
    name.dispose(); provider.dispose(); role.dispose(); capabilities.dispose();
  }

  Future<void> _toggle(AdminAiModel model, bool value) async {
    final list = _models.map((item) => item.id == model.id ? item.copyWith(enabled: value) : item).toList();
    await AdminAiModelStore.instance.save(list);
    await _load();
  }

  Future<void> _delete(AdminAiModel model) async {
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('मॉडल हटाएँ?'),
      content: Text('${model.name} सूची से हट जाएगा।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('रद्द करें')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('हटाएँ')),
      ],
    ));
    if (ok == true) {
      final list = _models.where((item) => item.id != model.id).toList();
      await AdminAiModelStore.instance.save(list);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _models.where((model) => model.enabled).length;
    final query = _searchQuery.trim().toLowerCase();
    final visibleModels = _models.where((model) {
      if (query.isEmpty) return true;
      return model.name.toLowerCase().contains(query) ||
          model.provider.toLowerCase().contains(query) ||
          model.role.toLowerCase().contains(query) ||
          model.capabilities.toLowerCase().contains(query);
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('AI MODEL MANAGER')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _edit, icon: const Icon(Icons.add), label: const Text('मॉडल जोड़ें')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('मॉडल रजिस्टर', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.forest)),
            const SizedBox(height: 6),
            Text('कुल ${_models.length} मॉडल · सक्षम $active'),
            const SizedBox(height: 8),
            const Text('यह सूची और भूमिका प्रबंधन है। API कनेक्शन अभी सक्रिय नहीं है। कोई API key यहाँ दर्ज न करें।', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
          ]))),
          TextField(
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'मॉडल, कंपनी, भूमिका या क्षमता खोजें',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'खोज साफ करें',
                      onPressed: () => setState(() => _searchQuery = ''),
                      icon: const Icon(Icons.close),
                    ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          if (_models.isEmpty)
            const Padding(padding: EdgeInsets.all(30), child: Text('अभी कोई AI मॉडल दर्ज नहीं है। “मॉडल जोड़ें” से शुरुआत करें।', textAlign: TextAlign.center))
          else if (visibleModels.isEmpty)
            const Padding(padding: EdgeInsets.all(30), child: Text('इस खोज से कोई मॉडल नहीं मिला। दूसरा शब्द लिखकर देखें।', textAlign: TextAlign.center))
          else
          ...visibleModels.map((model) => Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const CircleAvatar(child: Icon(Icons.smart_toy_outlined)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(model.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(model.provider, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
              ])),
              Switch(value: model.enabled, onChanged: (value) => _toggle(model, value)),
            ]),
            const SizedBox(height: 6),
            Text('भूमिका: ${model.role}'),
            Text('क्षमताएँ: ${model.capabilities}'),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton.icon(onPressed: () => _edit(model), icon: const Icon(Icons.edit_outlined), label: const Text('संपादित करें')),
              TextButton.icon(onPressed: () => _delete(model), icon: const Icon(Icons.delete_outline), label: const Text('हटाएँ')),
            ]),
          ])))),
        ]),
      ),
    );
  }
}
