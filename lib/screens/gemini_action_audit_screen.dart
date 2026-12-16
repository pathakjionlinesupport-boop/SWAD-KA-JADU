import 'package:flutter/material.dart';
import '../services/gemini_action_audit_store.dart';
import '../theme/app_theme.dart';

class GeminiActionAuditScreen extends StatefulWidget {
  const GeminiActionAuditScreen({super.key});
  @override
  State<GeminiActionAuditScreen> createState() => _GeminiActionAuditScreenState();
}

class _GeminiActionAuditScreenState extends State<GeminiActionAuditScreen> {
  List<Map<String, dynamic>> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await GeminiActionAuditStore.instance.load();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'समय उपलब्ध नहीं';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('GEMINI ACTION LOG'),
      actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'रिफ्रेश')],
    ),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : _entries.isEmpty
        ? const Center(child: Text('अभी तक Gemini का कोई Action रिकॉर्ड नहीं है।'))
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    const Icon(Icons.history_rounded, color: AppTheme.emerald, size: 30),
                    const SizedBox(width: 12),
                    Expanded(child: Text('कुल ${_entries.length} रिकॉर्ड · अधिकतम 100 नवीनतम रिकॉर्ड सुरक्षित रहते हैं', style: const TextStyle(fontWeight: FontWeight.w700))),
                  ]),
                )),
                ..._entries.map((entry) {
                  final success = entry['success'] == true;
                  final args = entry['arguments'];
                  final result = entry['result'];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ExpansionTile(
                      leading: Icon(success ? Icons.check_circle : Icons.error, color: success ? Colors.green : Colors.red),
                      title: Text(entry['action']?.toString() ?? 'Unknown action', style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${_date(entry['timestamp'])} · ${entry['durationMs'] ?? 0} ms · ${success ? 'सफल' : 'असफल'}'),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        const Align(alignment: Alignment.centerLeft, child: Text('इनपुट', style: TextStyle(fontWeight: FontWeight.w800))),
                        SelectableText(args?.toString() ?? '{}'),
                        const SizedBox(height: 8),
                        const Align(alignment: Alignment.centerLeft, child: Text('परिणाम', style: TextStyle(fontWeight: FontWeight.w800))),
                        SelectableText(result?.toString() ?? '{}'),
                        const SizedBox(height: 6),
                        const Align(alignment: Alignment.centerLeft, child: Text('दायरा: केवल इस डिवाइस का स्थानीय रिकॉर्ड', style: TextStyle(color: AppTheme.muted, fontSize: 12))),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
  );
}
