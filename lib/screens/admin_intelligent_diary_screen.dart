import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/intelligent_diary_service.dart';
import '../services/gemini_api_service.dart';
import '../widgets/brand_identity.dart';

class AdminIntelligentDiaryScreen extends StatefulWidget {
  const AdminIntelligentDiaryScreen({super.key});
  @override
  State<AdminIntelligentDiaryScreen> createState() => _AdminIntelligentDiaryScreenState();
}
class _AdminIntelligentDiaryScreenState extends State<AdminIntelligentDiaryScreen> {
  bool _loading = false;
  String _ready = 'अभी डायरी नहीं पढ़ी गई।';
  List<Map<String, dynamic>> _entries = [];

  Future<void> _readAndPrepare() async {
    if (_loading) return;
    setState(() { _loading = true; _ready = 'डायरी पढ़ी जा रही है…'; });
    try {
      final entries = await IntelligentDiaryService.instance.readRecent(limit: 100);
      final summary = entries.map((e) => {
        'action': e['action'], 'how': e['how'], 'who': e['who'], 'why': e['why'],
        'result': e['result'], 'status': e['status'], 'workDone': e['workDone'],
        'workRemaining': e['workRemaining'], 'createdAt': e['createdAt']?.toString(),
      }).toList();
      final answer = await GeminiApiService.instance.sendTextOnlyMessage(
        'आप SEVA SANGAM के Intelligent हैं। नीचे वास्तविक operational diary के नवीनतम records हैं। इन्हें पढ़ें। कोई कार्रवाई न करें, कोई PIN/Key/Token न माँगें। असफल और बाकी काम पहचानें। यदि records पढ़ लिए और समझ लिए हैं तो उत्तर ठीक "I am ready" से शुरू करें, फिर छोटा हिंदी सार दें। यदि डायरी खाली है तो यह साफ बताएं।\nDIARY RECORDS:\n$summary',
        maxOutputTokens: 300,
      );
      if (!mounted) return;
      setState(() { _entries = entries; _ready = answer.trim().isEmpty ? 'Intelligent से पुष्टि नहीं मिली।' : answer.trim(); });
      await IntelligentDiaryService.instance.record(
        action: 'Intelligent ने operational diary पढ़ी',
        how: 'Firestore से नवीनतम ${entries.length} records पढ़कर Gemini को सुरक्षित सार भेजा',
        why: 'नया Intelligent पिछले काम, असफलताओं और बाकी काम को समझकर आगे तैयार हो',
        result: answer, status: answer.toLowerCase().startsWith('i am ready') ? 'success' : 'failed',
        workDone: entries.length,
        workRemaining: entries.where((e) => e['status'] == 'failed' || (e['workRemaining'] is num && (e['workRemaining'] as num) > 0)).length,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _ready = 'डायरी पढ़ने में समस्या: $error');
      try {
        await IntelligentDiaryService.instance.record(
          action: 'Intelligent diary read failed', how: 'Firestore diary fetch / Gemini read',
          why: 'नई session readiness जाँच', result: error.toString(), status: 'failed',
          workDone: 0, workRemaining: 1);
      } catch (_) {}
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _date(dynamic value) {
    DateTime? date;
    if (value is DateTime) date = value;
    if (value is Timestamp) date = value.toDate();
    if (value is String) date = DateTime.tryParse(value);
    return date?.toLocal().toString() ?? 'समय उपलब्ध नहीं';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), const Expanded(child: Text('INTELLIGENT DIARY'))])),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Card(child: Padding(
        padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('वास्तविक काम का रिकॉर्ड', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 6),
          const Text('क्या हुआ · कैसे हुआ · किसने किया · क्यों किया · सफल/फेल · कितना पूरा · कितना बाकी'),
          const SizedBox(height: 10),
          Text(_ready, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _loading ? null : _readAndPrepare,
            icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.menu_book_rounded),
            label: const Text('डायरी पढ़ें और I am ready जाँचें')),
          const Text('PIN, API Key, Token और Password इस डायरी में दर्ज नहीं किए जाते।', style: TextStyle(fontSize: 12)),
        ]),
      ))),
      Expanded(child: _entries.isEmpty ? const Center(child: Text('रिकॉर्ड देखने के लिए ऊपर डायरी पढ़ें।'))
        : ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), itemCount: _entries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (context, i) {
            final e = _entries[i]; final ok = e['status'] == 'success';
            return Card(child: ListTile(
              leading: Icon(ok ? Icons.check_circle_rounded : Icons.error_outline_rounded, color: ok ? Colors.green : Colors.orange),
              title: Text((e['action'] ?? 'काम').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('किसने: ${e['who'] ?? '—'}\nकैसे: ${e['how'] ?? '—'}\nक्यों: ${e['why'] ?? '—'}\nपरिणाम: ${e['result'] ?? '—'}\nपूरा: ${e['workDone'] ?? 0} · बाकी: ${e['workRemaining'] ?? 0}\n${_date(e['createdAt'])}'),
            ));
          },
        )),
    ]),
  );
}
