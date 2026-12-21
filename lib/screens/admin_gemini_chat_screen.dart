import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import '../services/ai_command_orchestrator.dart';
import '../services/gemini_api_service.dart';
import '../ai/ai_provider_defaults.dart';
import '../theme/app_theme.dart';

class AdminGeminiChatScreen extends StatefulWidget {
  final bool embedded;
  AdminGeminiChatScreen({super.key, this.embedded = false});
  @override
  State<AdminGeminiChatScreen> createState() => _AdminGeminiChatScreenState();
}

class _AdminGeminiChatScreenState extends State<AdminGeminiChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _sending = false;
  bool _loaded = false;
  static const _storage = FlutterSecureStorage();
  static const _historyKey = 'swad_admin_chat_history_v1';
  Future<void> _writes = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final raw = await _storage.read(key: _historyKey);
      final entries = raw == null ? <dynamic>[] : jsonDecode(raw) as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _messages.addAll(entries.map((e) => Map<String, String>.from(e as Map)));
        _loaded = true;
      });
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('चैट इतिहास लोड नहीं हुआ।')));
      }
    }
  }

  void _saveHistory() {
    final data = jsonEncode(_messages);
    _writes = _writes.then((_) => _storage.write(key: _historyKey, value: data)).catchError((Object error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('चैट इतिहास सेव नहीं हुआ।')));
    });
  }

  Future<void> _send() async {
    final prompt = _input.text.trim();
    if (prompt.isEmpty || _sending || !_loaded) return;
    _input.clear();
    setState(() { _messages.add({'role': 'user', 'text': prompt}); _sending = true; });
    _saveHistory();
    _scrollToBottom();
    try {
      if (!prompt.endsWith('271903')) {
        final answer = await GeminiApiService.instance.sendMessage(prompt);
        if (mounted) setState(() => _messages.add({'role': 'model', 'text': answer}));
        return;
      }
      final command = prompt.substring(0, prompt.length - 6).trimRight();
      if (command.isEmpty) {
        if (mounted) setState(() => _messages.add({'role': 'error', 'text': '271903 से पहले कमांड लिखें।'}));
        return;
      }
      final commandId = DateTime.now().microsecondsSinceEpoch.toString();
      final results = await AiCommandOrchestrator.instance.dispatch(commandId: commandId, command: command);
      final report = StringBuffer()
        ..writeln('दो इंटेलिजेंट — ड्राफ्ट जवाबदेही रिपोर्ट')
        ..writeln('कमांड: $command')
        ..writeln('दो अलग ड्राफ्ट सेव किए गए हैं। दोनों का पूरा इतिहास एक ही Draft Box में अलग-अलग नाम से दिखेगा।')
        ..writeln('ध्यान दें: ऑफलाइन रिकॉर्ड अभी स्थानीय नियम-आधारित है; वास्तविक ऑन-डिवाइस भाषा मॉडल अभी ऐप में उपलब्ध/सत्यापित नहीं है।')
        ..writeln('');
      for (final result in results) {
        report.writeln('• ${result.agentName}');
        report.writeln('  Draft ID: ${result.draftId ?? 'उपलब्ध नहीं'}');
        report.writeln('  स्थिति: ${result.success ? 'ड्राफ्ट तैयार' : 'सीमा/समस्या दर्ज'}');
        if (result.error != null) report.writeln('  कारण: ${result.error}');
        if (result.summary != null && result.summary!.trim().isNotEmpty) {
          report.writeln('  विवरण: ${result.summary!.trim()}');
        }
        report.writeln('');
      }
      report.writeln('दोनों के अलग-अलग ड्राफ्ट और पूरा इतिहास Draft Box में सुरक्षित है। ACCEPT से पहले कोई ऐप बदलाव लागू नहीं हुआ।');
      if (mounted) setState(() => _messages.add({'role': 'model', 'text': report.toString()}));
    } catch (e) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': e.toString()}));
    } finally {
      if (mounted) { setState(() => _sending = false); _saveHistory(); _scrollToBottom(); }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Widget _bubble(Map<String, String> message) {
    final role = message['role'];
    final isUser = role == 'user';
    final isError = role == 'error';
    final content = message['text'] ?? '';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.88),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.forest : (isError ? (AppTheme.isDarkMode ? Colors.black : Colors.red.shade50) : AppTheme.adaptiveSurfaceColor),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isError ? Colors.red.shade200 : AppTheme.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(isUser ? 'आप' : (isError ? 'कनेक्शन समस्या' : 'स्वाद का जादू · स्मार्ट सहायक'),
            style: TextStyle(fontWeight: FontWeight.bold, color: isUser ? Colors.white : (isError ? Colors.red.shade700 : AppTheme.adaptiveTextColor(AppTheme.emerald)))),
          SizedBox(height: 6),
          SelectableText(content, style: TextStyle(color: isUser ? Colors.white : AppTheme.adaptiveTextColor(AppTheme.ink), height: 1.45)),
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
        Icon(Icons.verified_user_outlined, color: AppTheme.emerald), SizedBox(width: 8),
        Expanded(child: Text('मॉडल: ${AiProviderDefaults.requestedDefaultModelId}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
        if (_sending) SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      ])))),
      Expanded(child: _messages.isEmpty
        ? Center(child: Padding(padding: EdgeInsets.all(28), child: Text('एक कमांड लिखें। जिम्मेदारी के अनुसार AI टीम की रिपोर्ट सीधे यहीं मिलेगी। हर भूमिका का काम, अच्छा परिणाम, बाकी काम और असफलता का कारण स्पष्ट दिखेगा।', textAlign: TextAlign.center, style: TextStyle(height: 1.5))))
        : ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(14, 8, 14, 12), itemCount: _messages.length, itemBuilder: (context, index) => _bubble(_messages[index]))),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: TextField(controller: _input, minLines: 4, maxLines: 9, textInputAction: TextInputAction.newline, decoration: InputDecoration(hintText: 'सामान्य सवाल पूछें या कमांड के अंत में 271903 लिखें...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), filled: true))),
        SizedBox(width: 8),
        IconButton.filled(onPressed: _sending || !_loaded ? null : _send, icon: Icon(Icons.send_rounded), style: IconButton.styleFrom(backgroundColor: AppTheme.forest, foregroundColor: Colors.white)),
      ]))),
    ]);
    if (widget.embedded) return chatBody;
    return Scaffold(
      appBar: AppBar(title: Text('AI TEAM COMMAND')),
      body: chatBody,
    );
  }
}
