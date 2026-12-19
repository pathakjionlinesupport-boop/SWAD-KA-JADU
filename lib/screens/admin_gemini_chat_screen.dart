import 'package:flutter/material.dart';
import '../services/ai_command_orchestrator.dart';
import '../services/admin_draft_store.dart';
import '../ai/ai_provider_defaults.dart';
import '../theme/app_theme.dart';

class AdminGeminiChatScreen extends StatefulWidget {
  final bool embedded;
  const AdminGeminiChatScreen({super.key, this.embedded = false});
  @override
  State<AdminGeminiChatScreen> createState() => _AdminGeminiChatScreenState();
}

class _AdminGeminiChatScreenState extends State<AdminGeminiChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _sending = false;

  Future<void> _send() async {
    final prompt = _input.text.trim();
    if (prompt.isEmpty || _sending) return;
    _input.clear();
    setState(() { _messages.add({'role': 'user', 'text': prompt}); _sending = true; });
    _scrollToBottom();
    try {
      final commandId = DateTime.now().microsecondsSinceEpoch.toString();
      final results = await AiCommandOrchestrator.instance.dispatch(commandId: commandId, command: prompt);
      final completed = results.where((result) => result.success).length;
      final report = StringBuffer()
        ..writeln('AI TEAM — जवाबदेही रिपोर्ट')
        ..writeln('कमांड: $prompt')
        ..writeln('भूमिका-आधारित कार्य: $completed / ${results.length} रिपोर्ट तैयार')
        ..writeln('नोट: सभी भूमिकाएँ वर्तमान में एक ही Gemini इंजन के माध्यम से चलती हैं; ये अलग-अलग प्रदाता/स्वतंत्र मॉडल नहीं हैं।')
        ..writeln('');
      for (final result in results) {
        report.writeln('• ${result.agentName}');
        if (result.success) {
          report.writeln('  स्थिति: रिपोर्ट तैयार और Draft Box में सुरक्षित');
          report.writeln('  Draft ID: ${result.draftId ?? 'उपलब्ध नहीं'}');
          report.writeln('  बाकी: प्रस्ताव की मालिक समीक्षा और आवश्यक तकनीकी लागूकरण');
          if (result.summary != null && result.summary!.trim().isNotEmpty) {
            report.writeln('  काम का विवरण / अच्छा परिणाम:');
            report.writeln('  ${result.summary!.trim()}');
          }
        } else {
          report.writeln('  स्थिति: काम पूरा नहीं हुआ');
          report.writeln('  कमी/कारण: ${result.error ?? 'कारण उपलब्ध नहीं'}');
          report.writeln('  बाकी: कनेक्शन/अनुमति/टूल की कमी दूर करके पुनः चलाएँ');
        }
        report.writeln('');
      }
      report.writeln('सफलता का अर्थ केवल भूमिका की रिपोर्ट Draft Box में सेव होना है; इससे ऐप में कोई बदलाव अपने-आप लाइव नहीं हुआ।');
      if (mounted) setState(() => _messages.add({'role': 'model', 'text': report.toString()}));
    } catch (e) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': e.toString()}));
    } finally {
      if (mounted) { setState(() => _sending = false); _scrollToBottom(); }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _makeDraft(String answer) async {
    await AdminDraftStore.instance.add(AdminDraft(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'Gemini AI प्रस्ताव', details: answer, category: 'AI सेवा',
      cost: 'मूल्यांकन आवश्यक', costType: 'मूल्यांकन आवश्यक', createdAt: DateTime.now(),
    ));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('AI जवाब Draft Manager में सेव हुआ।')));
  }

  Widget _bubble(Map<String, String> message) {
    final role = message['role'];
    final isUser = role == 'user';
    final isError = role == 'error';
    final content = message['text'] ?? '';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.forest : (isError ? Colors.red.shade50 : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isError ? Colors.red.shade200 : AppTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(isUser ? 'आप' : (isError ? 'कनेक्शन समस्या' : 'Gemini AI'),
            style: TextStyle(fontWeight: FontWeight.bold, color: isUser ? Colors.white : (isError ? Colors.red.shade700 : AppTheme.emerald))),
          const SizedBox(height: 6),
          SelectableText(content, style: TextStyle(color: isUser ? Colors.white : AppTheme.ink, height: 1.45)),
          if (role == 'model') ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight, child: TextButton.icon(
              onPressed: () => _makeDraft(content),
              icon: const Icon(Icons.drafts_outlined, size: 18), label: const Text('Draft में सेव करें'),
            )),
          ],
        ]),
      ),
    );
  }

  @override
  void dispose() { _input.dispose(); _scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final chatBody = Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 8), child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
        const Icon(Icons.verified_user_outlined, color: AppTheme.emerald), const SizedBox(width: 8),
        const Expanded(child: Text('मॉडल: ${AiProviderDefaults.requestedDefaultModelId}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
        if (_sending) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      ])))),
      Expanded(child: _messages.isEmpty
        ? const Center(child: Padding(padding: EdgeInsets.all(28), child: Text('एक कमांड लिखें। जिम्मेदारी के अनुसार AI टीम की रिपोर्ट सीधे यहीं मिलेगी। हर भूमिका का काम, अच्छा परिणाम, बाकी काम और असफलता का कारण स्पष्ट दिखेगा।', textAlign: TextAlign.center, style: TextStyle(height: 1.5))))
        : ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(14, 8, 14, 12), itemCount: _messages.length, itemBuilder: (context, index) => _bubble(_messages[index]))),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: TextField(controller: _input, minLines: 2, maxLines: 6, decoration: const InputDecoration(hintText: 'AI टीम को निर्देश लिखें...', border: OutlineInputBorder()))),
        const SizedBox(width: 8),
        IconButton.filled(onPressed: _sending ? null : _send, icon: const Icon(Icons.send_rounded), style: IconButton.styleFrom(backgroundColor: AppTheme.forest, foregroundColor: Colors.white)),
      ]))),
    ]);
    if (widget.embedded) return chatBody;
    return Scaffold(
      appBar: AppBar(title: const Text('AI TEAM COMMAND'), actions: [
        IconButton(tooltip: 'चैट साफ करें', onPressed: _sending ? null : () => setState(_messages.clear), icon: const Icon(Icons.delete_sweep_outlined)),
      ]),
      body: chatBody,
    );
  }
}
