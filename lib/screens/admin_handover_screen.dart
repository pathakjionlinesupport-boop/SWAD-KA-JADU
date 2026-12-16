import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../ai/ai_handover_context.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../theme/app_theme.dart';

class AdminHandoverScreen extends StatefulWidget {
  const AdminHandoverScreen({super.key});

  @override
  State<AdminHandoverScreen> createState() => _AdminHandoverScreenState();
}

class _AdminHandoverScreenState extends State<AdminHandoverScreen> {
  static const _storage = FlutterSecureStorage();
  static const _storageKey = 'swad_admin_handover_log_v1';
  final _items = <Map<String, dynamic>>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw = await _storage.read(key: _storageKey);
    final loaded = <Map<String, dynamic>>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final item in decoded) {
          if (item is Map) {
            loaded.add(Map<String, dynamic>.from(item));
          }
        }
      } catch (_) {
        // Keep the screen usable if a previous local record is damaged.
      }
    }
    if (!mounted) return;
    setState(() {
      _items
        ..clear()
        ..addAll(loaded);
      _loading = false;
    });
  }

  Future<void> _save() async {
    await _storage.write(key: _storageKey, value: jsonEncode(_items));
  }

  Future<void> _addRecord() async {
    final from = TextEditingController();
    final to = TextEditingController();
    final reason = TextEditingController();
    final duration = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('नया हस्तांतरण रिकॉर्ड'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: from,
                  decoration: const InputDecoration(labelText: 'पुराना मॉडल / जिम्मेदार व्यक्ति'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'यह जानकारी जरूरी है' : null,
                ),
                TextFormField(
                  controller: to,
                  decoration: const InputDecoration(labelText: 'नया मॉडल / जिम्मेदार व्यक्ति'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'यह जानकारी जरूरी है' : null,
                ),
                TextFormField(
                  controller: reason,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'कारण / काम की स्थिति'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'कारण लिखें' : null,
                ),
                TextFormField(
                  controller: duration,
                  decoration: const InputDecoration(labelText: 'अनुमानित अवधि (वैकल्पिक)'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करें')),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('रिकॉर्ड सेव करें'),
          ),
        ],
      ),
    );

    if (saved == true) {
      _items.insert(0, {
        'from': from.text.trim(),
        'to': to.text.trim(),
        'reason': reason.text.trim(),
        'duration': duration.text.trim(),
        'createdAt': DateTime.now().toIso8601String(),
      });
      await _save();
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('हस्तांतरण रिकॉर्ड सुरक्षित हुआ।')),
        );
      }
    }
    from.dispose();
    to.dispose();
    reason.dispose();
    duration.dispose();
  }

  Future<void> _deleteRecord(int index) async {
    setState(() => _items.removeAt(index));
    await _save();
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'तारीख उपलब्ध नहीं';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} · ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('HANDOVER & ACTIVITY')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addRecord,
          icon: const Icon(Icons.add),
          label: const Text('रिकॉर्ड जोड़ें'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('मॉडल हस्तांतरण रजिस्टर', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.forest)),
                          const SizedBox(height: 8),
                          Text('कुल रिकॉर्ड: ${_items.length}'),
                          const SizedBox(height: 8),
                          const Text(
                            'यह मालिक द्वारा दर्ज किया जाने वाला सुरक्षित स्थानीय रिकॉर्ड है। यह अपने आप AI मॉडल को बदलता या कार्य हस्तांतरित नहीं करता।',
                            style: TextStyle(fontSize: 12, color: AppTheme.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(children: [
                            Icon(Icons.psychology_alt_rounded, color: AppTheme.emerald),
                            SizedBox(width: 8),
                            Expanded(child: Text('AI ONBOARDING / KNOWLEDGE PACK', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.forest))),
                          ]),
                          const SizedBox(height: 8),
                          const Text(
                            'इस साझा संदर्भ में ऐप की ज्ञात संरचना, AI की वास्तविक सीमाएँ, मालिक के अधिकार और नए AI के लिए सत्यापन नियम हैं। यह पूरे ऐप को पढ़ लेने का प्रमाण नहीं है; नया AI इसे पढ़ने के बाद रिपॉज़िटरी और CI की जाँच करेगा।',
                            style: TextStyle(fontSize: 12, height: 1.45, color: AppTheme.muted),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(const ClipboardData(text: AiHandoverContext.promptContext));
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('AI onboarding संदर्भ कॉपी हो गया।')),
                                );
                              }
                            },
                            icon: const Icon(Icons.copy_rounded),
                            label: const Text('नए AI के लिए संदर्भ कॉपी करें'),
                          ),
                          const SizedBox(height: 4),
                          const Text('संदर्भ संस्करण: ${AiHandoverContext.version}', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                        ],
                      ),
                    ),
                  ),
                  if (_items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Text('अभी कोई हस्तांतरण रिकॉर्ड नहीं है। नया रिकॉर्ड जोड़ने के लिए नीचे का बटन दबाएँ।', textAlign: TextAlign.center),
                    ),
                  ..._items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.swap_horiz_rounded, color: AppTheme.emerald),
                                const SizedBox(width: 8),
                                Expanded(child: Text('${item['from'] ?? ''}  →  ${item['to'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                IconButton(
                                  tooltip: 'रिकॉर्ड हटाएँ',
                                  onPressed: () => _deleteRecord(index),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                            Text('कारण: ${item['reason'] ?? ''}'),
                            if ((item['duration'] ?? '').toString().isNotEmpty)
                              Text('अनुमानित अवधि: ${item['duration']}'),
                            const SizedBox(height: 6),
                            Text(_dateLabel(item['createdAt']), style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
      );
}
