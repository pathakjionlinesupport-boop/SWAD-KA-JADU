import 'package:flutter/material.dart';
import '../services/daily_update_engine.dart';
import '../services/daily_topic_catalog_service.dart';

class AdminTopicEditorScreen extends StatefulWidget {
  const AdminTopicEditorScreen({super.key});
  @override
  State<AdminTopicEditorScreen> createState() => _AdminTopicEditorScreenState();
}

class _AdminTopicEditorScreenState extends State<AdminTopicEditorScreen> {
  final _search = TextEditingController();
  String _query = '';
  bool _saving = false;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _editContent(DailyServiceItem topic, String current) async {
    final controller = TextEditingController(text: current);
    final content = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: Text('सामग्री बदलें: ${topic.name}'),
      content: SizedBox(width: 440, child: TextField(
        controller: controller, minLines: 5, maxLines: 10, maxLength: 4000,
        decoration: const InputDecoration(labelText: 'आज की सामग्री / निर्देश', border: OutlineInputBorder()),
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('सेव')),
      ],
    ));
    controller.dispose();
    if (content == null) return;
    setState(() => _saving = true);
    try {
      await DailyTopicCatalogService.instance.setContent(topic.id, content);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('विषय सामग्री सेव और सत्यापित हुई।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('सामग्री नहीं बदली: $e')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('500 विषय नियंत्रण')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(
        controller: _search, onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(
          hintText: '500 विषयों में खोजें…', prefixIcon: const Icon(Icons.search),
          suffixIcon: _query.isEmpty ? null : IconButton(onPressed: () { _search.clear(); setState(() => _query = ''); }, icon: const Icon(Icons.close)),
          border: const OutlineInputBorder(),
        ),
      )),
      Expanded(child: StreamBuilder<Map<String, Map<String, dynamic>>>(
        stream: DailyTopicCatalogService.instance.watchOverrides(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('विषय सेटिंग नहीं पढ़ी गई: ${snapshot.error}'));
          final overrides = snapshot.data ?? const <String, Map<String, dynamic>>{};
          final q = _query.trim().toLowerCase();
          final topics = dailyServiceCatalogue.where((topic) =>
            q.isEmpty || '${topic.name} ${topic.category} ${topic.id}'.toLowerCase().contains(q)
          ).toList();
          return Column(children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), child: Align(
              alignment: Alignment.centerLeft,
              child: Text('${topics.length} / ${dailyServiceCatalogue.length} विषय · चालू/बंद और सामग्री संपादन',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            )),
            Expanded(child: ListView.builder(
              itemCount: topics.length,
              itemBuilder: (context, index) {
                final topic = topics[index];
                final data = overrides[topic.id] ?? const <String, dynamic>{};
                final enabled = data['enabled'] != false;
                final content = (data['content'] ?? '').toString();
                return Card(
                  margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: ListTile(
                    title: Text(topic.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${topic.category} · ${topic.id}${content.isEmpty ? '' : '\nकस्टम सामग्री उपलब्ध'}'),
                    isThreeLine: content.isNotEmpty,
                    trailing: SizedBox(width: 112, child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      IconButton(
                        tooltip: 'सामग्री बदलें',
                        onPressed: _saving ? null : () => _editContent(topic, content),
                        icon: const Icon(Icons.edit_note_rounded),
                      ),
                      Switch(
                        value: enabled,
                        onChanged: _saving ? null : (v) async {
                          setState(() => _saving = true);
                          try { await DailyTopicCatalogService.instance.setEnabled(topic.id, v); }
                          catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('विषय स्थिति नहीं बदली: $e'))); }
                          finally { if (mounted) setState(() => _saving = false); }
                        },
                      ),
                    ])),
                  ),
                );
              },
            )),
          ]);
        },
      )),
    ]),
  );
}
