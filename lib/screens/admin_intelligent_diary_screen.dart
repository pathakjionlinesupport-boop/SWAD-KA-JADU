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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _readAndPrepare();
    });
  }

  Future<void> _readAndPrepare() async {
    if (_loading) return;
    final english = Localizations.localeOf(context).languageCode == 'en';
    setState(() { _loading = true; _ready = english ? 'Reading diary…' : 'डायरी पढ़ी जा रही है…'; });
    try {
      final entries = await IntelligentDiaryService.instance.readRecent(limit: 100);
      final summary = entries.map((e) => {
        'action': e['action'], 'how': e['how'], 'who': e['who'], 'why': e['why'],
        'result': e['result'], 'status': e['status'], 'workDone': e['workDone'],
        'workRemaining': e['workRemaining'], 'createdAt': e['createdAt']?.toString(),
      }).toList();
      final prompt = english
        ? 'Read these real Admin work diary records. Do not perform actions or ask for secrets. Identify completed, failed and remaining work. Reply only in English. Preserve personal names, addresses, dates, times, quantities and numbers. Give a concise factual summary. If the diary is empty, say so.\\nDIARY RECORDS:\\n' + summary.toString()
        : 'इन वास्तविक Admin काम के रिकॉर्ड को पढ़ें। कोई कार्रवाई न करें और कोई गोपनीय जानकारी न माँगें। पूरे हुए, असफल और बाकी काम पहचानें। उत्तर केवल शुद्ध हिंदी में दें। व्यक्ति के नाम, पते, तारीख, समय, मात्रा और अंक जैसे हैं वैसे रखें। छोटा तथ्यात्मक सार दें। डायरी खाली हो तो साफ बताएं।\\nकाम के रिकॉर्ड:\\n' + summary.toString();
      final answer = await GeminiApiService.instance.sendTextOnlyMessage(prompt, maxOutputTokens: 300, includeGovernanceProof: true);
      if (!mounted) return;
      setState(() { _entries = entries; _ready = answer.trim().isEmpty ? (english ? 'No verified rulebook-read proof was received.' : 'नियम किताब पढ़ने का सत्यापित प्रमाण नहीं मिला।') : answer.trim(); });
      await IntelligentDiaryService.instance.record(
        action: english ? 'Admin diary read automatically' : 'Admin डायरी अपने-आप पढ़ी गई',
        how: english ? 'Read ${entries.length} recent records and sent a protected summary to Gemini' : 'नवीनतम ${entries.length} रिकॉर्ड पढ़कर सुरक्षित सार Gemini को भेजा',
        why: english ? 'Understand previous work, failures and remaining tasks' : 'पिछले काम, असफलता और बाकी काम समझना',
        result: answer, status: answer.startsWith(english ? 'Admin rulebook version ' : 'Admin नियम किताब का संस्करण ') ? 'success' : 'failed',
        workDone: entries.length,
        workRemaining: entries.where((e) => e['status'] == 'failed' || (e['workRemaining'] is num && (e['workRemaining'] as num) > 0)).length,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _ready = english ? 'The diary could not be read. Check Admin access and the saved rulebook, then try again.' : 'डायरी नहीं पढ़ी जा सकी। व्यवस्थापक अनुमति और सेव नियम किताब जाँचकर फिर प्रयास करें।');
      try {
        await IntelligentDiaryService.instance.record(
          action: english ? 'Automatic diary reading failed' : 'डायरी अपने-आप पढ़ने में गलती',
          how: english ? 'Firestore diary fetch / Gemini read' : 'डायरी पढ़ना / Gemini से पढ़वाना',
          why: english ? 'Automatic readiness check' : 'अपने-आप तैयारी की जाँच', result: error.toString(), status: 'failed',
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
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    return Scaffold(
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text(Localizations.localeOf(context).languageCode == 'en' ? 'INTELLIGENT DIARY' : 'बुद्धिमान डायरी'))])),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Card(child: Padding(
        padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(english ? 'Real work record' : 'वास्तविक काम का रिकॉर्ड', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 6),
          Text(english ? 'What happened · how · who · why · result · completed · remaining' : 'क्या हुआ · कैसे हुआ · किसने किया · क्यों किया · परिणाम · पूरा · बाकी'),
          const SizedBox(height: 10),
          Text(_ready, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(english ? 'Diary is read and checked automatically when this screen opens.' : 'यह स्क्रीन खुलते ही डायरी अपने-आप पढ़ी और जाँची जाती है।'),
          Text(english ? 'PINs, keys, tokens and passwords are never stored in this diary.' : 'गोपनीय संकेत, कुंजी, टोकन और पासवर्ड डायरी में दर्ज नहीं होते।', style: const TextStyle(fontSize: 12)),
        ]),
      ))),
      Expanded(child: _entries.isEmpty ? Center(child: Text(english ? 'No diary records were found.' : 'डायरी में अभी कोई काम का रिकॉर्ड नहीं मिला।'))
        : ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), itemCount: _entries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (context, i) {
            final e = _entries[i]; final ok = e['status'] == 'success';
            return Card(child: ListTile(
              leading: Icon(ok ? Icons.check_circle_rounded : Icons.error_outline_rounded, color: ok ? Colors.green : Colors.orange),
              title: Text((e['action'] ?? (english ? 'Work' : 'काम')).toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(english ? 'Who: ${e['who'] ?? '—'}\nHow: ${e['how'] ?? '—'}\nWhy: ${e['why'] ?? '—'}\nResult: ${e['result'] ?? '—'}\nDone: ${e['workDone'] ?? 0} · Remaining: ${e['workRemaining'] ?? 0}\n${_date(e['createdAt'])}' : 'किसने: ${e['who'] ?? '—'}\nकैसे: ${e['how'] ?? '—'}\nक्यों: ${e['why'] ?? '—'}\nपरिणाम: ${e['result'] ?? '—'}\nपूरा: ${e['workDone'] ?? 0} · बाकी: ${e['workRemaining'] ?? 0}\n${_date(e['createdAt'])}'),
            ));
          },
        )),
    ]),
  );
}
}
