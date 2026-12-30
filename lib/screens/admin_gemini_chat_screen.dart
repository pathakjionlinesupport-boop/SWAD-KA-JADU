import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'package:flutter/services.dart';
import '../services/gemini_api_service.dart';
import '../services/ai_command_orchestrator.dart';
import '../services/admin_draft_store.dart';
import '../services/auth_link_inbox.dart';
import 'admin_draft_manager_screen.dart';
import '../services/owner_security_service.dart';
import '../ai/ai_provider_defaults.dart';
import '../ai/ai_handover_context.dart';
import '../theme/app_theme.dart';

class AdminGeminiChatScreen extends StatefulWidget {
  final bool embedded;
  AdminGeminiChatScreen({super.key, this.embedded = false});
  @override
  State<AdminGeminiChatScreen> createState() => _AdminGeminiChatScreenState();
}

class _AdminGeminiChatScreenState extends State<AdminGeminiChatScreen> {
  final _input = TextEditingController();
  final _pinInput = TextEditingController();
  StreamSubscription<Uri>? _authLinkSubscription;\n  Timer? _buildPollTimer;\n  final Map<String, String> _knownBuildStates = <String, String>{};
  bool _pinMode = false;
  bool _showPin = false;
  final _scroll = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _sending = false;
  bool _loaded = false;
  bool _intelligentReady = false;
  bool _checkingReadiness = false;
  String? _readinessError;
  String get _readyKey => 'seva_sangam_intelligent_ready_${AiHandoverContext.version}';
  static const _storage = FlutterSecureStorage();
  static const _historyKey = 'swad_admin_chat_history_v1';
  Future<void> _writes = Future<void>.value();

  @override
  void initState() {
    super.initState();
    OwnerSecurityService.instance.purgeLegacyLocalPin();
    AuthLinkInbox.instance.initialize();
    _authLinkSubscription = AuthLinkInbox.instance.links.listen(_handleUnlockLink);
    final pendingLink = AuthLinkInbox.instance.takePending();
    if (pendingLink != null) WidgetsBinding.instance.addPostFrameCallback((_) => _handleUnlockLink(pendingLink));
    _loadHistory().then((_) => _initializeIntelligent());\n    _startBuildPolling();
  }

  Future<void> _loadHistory() async {
    try {
      final raw = await _storage.read(key: _historyKey);
      final entries = raw == null ? <dynamic>[] : jsonDecode(raw) as List<dynamic>;
      if (!mounted) return;
      setState(() {
        // Remove legacy PIN/OTP-like values from the saved transcript before display.
        _messages.addAll(entries.map((e) {
          final item = Map<String, String>.from(e as Map);
          final value = item['text'];
          if (value != null) item['text'] = value.replaceAll(RegExp(r'\b\d{6}\b'), '[गोपनीय कोड हटाया]');
          return item;
        }));
        _loaded = true;
      });
      _saveHistory();
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        setState(() => _loaded = true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('चैट इतिहास लोड नहीं हुआ। नया चैट सत्र शुरू किया जा रहा है।')));
      }
    }
  }

  Future<void> _initializeIntelligent() async {
    if (!mounted || _checkingReadiness) return;
    setState(() { _checkingReadiness = true; _readinessError = null; });
    try {
      if (!await GeminiApiService.instance.hasApiKey()) {
        throw StateError('सुरक्षित Cloudflare Worker अभी ऐप से जुड़ा नहीं है। कोई PIN या API key इस फोन में सेव नहीं होगी।');
      }
      final saved = await _storage.read(key: _readyKey);
      if (saved == 'yes') {
        if (mounted) {
          setState(() { _intelligentReady = true; _readinessError = null; });
          if (!_messages.any((m) => m['text'] == 'I AM READY')) {
            _messages.add({'role': 'model', 'text': 'I AM READY'});
            _saveHistory();
          }
        }
        return;
      }
      _messages.removeWhere((m) => m['text'] == 'I AM READY');
      _saveHistory();
      final manual = await rootBundle.loadString('assets/knowledge/SEVA_SANGAM_INTELLIGENT_MANUAL.md');
      if (manual.trim().length < 3000) {
        throw StateError('स्थायी Intelligent जानकारी अधूरी या पढ़ने योग्य नहीं है।');
      }
      final answer = await GeminiApiService.instance.sendTextOnlyMessage(
        'आपका नया Intelligent onboarding है। नीचे दिया गया पूरा SEVA SANGAM operating manual शुरू से अंत तक पढ़ें। ऐप के उद्देश्य, सभी मॉड्यूल, वास्तविक सीमाएँ, डेटा कहाँ सेव/डिलीट होता है, Draft Box नियम और Admin के सुरक्षित 5% काम को समझें। अभी कोई आदेश न चलाएँ, कोई Draft न बनाएँ और कोई कार्रवाई न करें। पूरा manual पढ़ने और समझने के बाद केवल ठीक यही उत्तर दें, बिना किसी अन्य शब्द के: I AM READY\n\nपूरा स्थायी मैनुअल:\n$manual',
        maxOutputTokens: 80,
      );
      if (answer.trim() != 'I AM READY') {
        throw StateError('Intelligent ने readiness की पुष्टि ठीक निर्धारित रूप में नहीं की। मिला जवाब: $answer');
      }
      await _storage.write(key: _readyKey, value: 'yes');
      if (!mounted) return;
      setState(() { _intelligentReady = true; _readinessError = null; });
      _messages.add({'role': 'model', 'text': 'I AM READY'});
      _saveHistory();
    } catch (error) {
      if (mounted) {
        setState(() {
          _intelligentReady = false;
          _readinessError = error.toString().replaceFirst('Bad state: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _checkingReadiness = false);
    }
  }

  void _saveHistory() {
    final safeMessages = _messages.map((message) {
      final copy = Map<String, String>.from(message);
      final value = copy['text'];
      if (value != null) copy['text'] = value.replaceAll(RegExp(r'\b\d{6}\b'), '[गोपनीय कोड हटाया]');
      return copy;
    }).toList();
    final data = jsonEncode(safeMessages);
    _writes = _writes.then((_) => _storage.write(key: _historyKey, value: data)).catchError((Object error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('चैट इतिहास सेव नहीं हुआ।')));
    });
  }

  Future<void> _send() async {
    final prompt = _input.text.trim();
    if (prompt.isEmpty || _sending || !_loaded || !_intelligentReady || _checkingReadiness) return;
    final pin = _pinInput.text.trim();
    if (_pinMode && !RegExp(r'^\d{6,12}.hasMatch(pin)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कमांड के लिए 6 से 12 अंकों का PIN भरें।')));
      return;
    }
    _input.clear();
    if (_pinMode) _pinInput.clear();
    setState(() { _messages.add({'role': 'user', 'text': prompt}); _sending = true; });
    _saveHistory();
    _scrollToBottom();
    try {
      if (_pinMode) {
        await OwnerSecurityService.instance.authorizeCommand(pin, prompt);
        final commandId = DateTime.now().microsecondsSinceEpoch.toString();
        final results = await AiCommandOrchestrator.instance.dispatch(commandId: commandId, command: prompt);
        final result = results.first;
        if (result.success) {
          final drafts = await AdminDraftStore.instance.load();
          final found = drafts.where((item) => item.id == result.draftId).toList();
          final title = found.isEmpty ? (result.draftId ?? 'नया Draft') : found.first.title;
          if (mounted) setState(() => _messages.add({'role': 'model',
            'text': 'PIN और फिंगरप्रिंट जाँच सफल। Draft तैयार है: ' + title + '.\\nअभी कोई बदलाव लाइव नहीं हुआ। Draft Box खोलकर जाँचें और Accept करें।'}));
        } else {
          if (mounted) setState(() => _messages.add({'role': 'error', 'text': 'कमांड अधिकृत हुई, लेकिन Draft नहीं बन सका: ' + (result.error ?? 'अज्ञात त्रुटि')}));
        }
      } else {
        final answer = await GeminiApiService.instance.sendTextOnlyMessage(prompt);
        if (mounted) setState(() => _messages.add({'role': 'model', 'text': answer}));
      }
    } catch (e) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': e.toString()}));
    } finally {
      if (mounted) { setState(() => _sending = false); _saveHistory(); _scrollToBottom(); }
    }
  }

  Future<void> _startBuildPolling() async {
    if (!await OwnerSecurityService.instance.isConfigured) return;
    await _checkBuilds(silent: true);
    _buildPollTimer = Timer.periodic(const Duration(seconds: 30), (_) => _checkBuilds(silent: true));
  }

  Future<void> _checkBuilds({bool silent = false}) async {
    try {
      final result = await OwnerSecurityService.instance.fetchBuilds();
      final runs = result['runs'];
      final rows = runs is List ? runs.map((item) => Map<String, dynamic>.from(item as Map)).toList() : <Map<String, dynamic>>[];
      final changed = <String>[];
      for (final row in rows) {
        final id = (row['runNumber'] ?? '').toString();
        final state = '${row['status']}|${row['conclusion']}|${row['sha']}';
        if (_knownBuildStates[id] != state) {
          _knownBuildStates[id] = state;
          changed.add('Build #${row['runNumber']} · ${row['status']} · ${row['conclusion'] ?? 'चल रहा है'}\\nCommit: ${row['sha']}\\n${row['url']}');
        }
      }
      if (mounted && (!silent || changed.isNotEmpty)) {
        final content = silent
          ? 'GitHub Build में नया बदलाव:\\n' + changed.join('\\n\\n')
          : 'GitHub Build स्थिति:\\n' + (rows.map((row) => 'Build #${row['runNumber']} · ${row['status']} · ${row['conclusion'] ?? 'चल रहा है'}\\nCommit: ${row['sha']}\\n${row['url']}').join('\\n\\n'));
        setState(() => _messages.add({'role': 'model', 'text': content}));
      }
    } catch (error) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': 'Build स्थिति नहीं मिली: ' + error.toString()}));
    }
    _saveHistory(); _scrollToBottom();
  }

  Future<void> _rollbackDialog() async {
    final pin = TextEditingController();
    final sha = TextEditingController();
    final approved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('पुराना Build वापस लाएँ'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: sha, maxLines: 2, decoration: const InputDecoration(labelText: 'पहले सफल Build का 40-अक्षर Commit SHA')),
        TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'Admin PIN')),
        const Text('Fingerprint सत्यापन भी अनिवार्य होगा। Rollback main पर नया commit बनाएगा और सामान्य Build चलाएगा।', style: TextStyle(fontSize: 12)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Rollback शुरू करें')),
      ],
    ));
    if (approved == true) {
      try {
        final result = await OwnerSecurityService.instance.rollbackToCommit(pin.text.trim(), sha.text.trim());
        if (mounted) setState(() => _messages.add({'role': 'model', 'text': result['message']?.toString() ?? 'Rollback workflow शुरू हुआ।'}));
      } catch (error) {
        if (mounted) setState(() => _messages.add({'role': 'error', 'text': 'Rollback शुरू नहीं हुआ: ' + error.toString()}));
      }
      _saveHistory(); _scrollToBottom();
    }
    pin.dispose(); sha.dispose();
  }

  Future<void> _handleUnlockLink(Uri uri) async {
    try {
      final completed = await OwnerSecurityService.instance.completeUnlockEmailLink(uri);
      if (!completed || !mounted) return;
      setState(() => _messages.add({'role': 'model', 'text': 'Firebase ईमेल सत्यापन सफल हुआ। अब फिंगरप्रिंट के बाद नया PIN बनाएँ।'}));
      _saveHistory();
      await _showResetPinDialog();
    } catch (error) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': 'ईमेल सत्यापन पूरा नहीं हुआ: ' + error.toString()}));
    }
  }

  Future<void> _showPinSetupDialog() async {
    final oldPin = TextEditingController();
    final newPin = TextEditingController();
    final confirmPin = TextEditingController();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Admin PIN सेट / बदलें'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: oldPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'पुराना PIN (पहली बार खाली छोड़ें)')),
        TextField(controller: newPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN')),
        TextField(controller: confirmPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN दोबारा')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('सुरक्षित करें')),
      ],
    ));
    if (saved == true) {
      try {
        if (newPin.text != confirmPin.text) throw ArgumentError('दोनों नए PIN एक जैसे नहीं हैं।');
        if (oldPin.text.trim().isEmpty) {
          await OwnerSecurityService.instance.setupFirstPin(newPin.text.trim());
        } else {
          await OwnerSecurityService.instance.changePin(oldPin.text.trim(), newPin.text.trim());
        }
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN सुरक्षित रूप से Worker पर सेट हुआ।')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PIN सेट नहीं हुआ: ' + error.toString())));
      }
    }
    oldPin.dispose(); newPin.dispose(); confirmPin.dispose();
  }

  Future<void> _showResetPinDialog() async {
    final next = TextEditingController();
    final confirm = TextEditingController();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('नया Admin PIN बनाएँ'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: next, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN')),
        TextField(controller: confirm, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN दोबारा')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('बाद में')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('PIN बदलें')),
      ],
    ));
    if (saved == true) {
      try {
        if (next.text != confirm.text) throw ArgumentError('दोनों नए PIN एक जैसे नहीं हैं।');
        await OwnerSecurityService.instance.resetPinAfterEmail(next.text.trim());
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('नया PIN बन गया और लॉक खुल गया।')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('नया PIN सेट नहीं हुआ: ' + error.toString())));
      }
    }
    next.dispose(); confirm.dispose();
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
          Text(isUser ? 'आप' : (isError ? 'कनेक्शन समस्या' : 'SEVA SANGAM · स्मार्ट सहायक'),
            style: TextStyle(fontWeight: FontWeight.bold, color: isUser ? Colors.white : (isError ? Colors.red.shade700 : AppTheme.adaptiveTextColor(AppTheme.emerald)))),
          SizedBox(height: 6),
          SelectableText(content, style: TextStyle(color: isUser ? Colors.white : AppTheme.adaptiveTextColor(AppTheme.ink), height: 1.45)),
        ]),
      ),
    );
  }

  @override
  void dispose() { _buildPollTimer?.cancel(); _authLinkSubscription?.cancel(); _input.dispose(); _pinInput.dispose(); _scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final chatBody = Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 8), child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_intelligentReady ? Icons.verified_rounded : Icons.lock_clock_rounded, color: _intelligentReady ? AppTheme.emerald : AppTheme.gold), SizedBox(width: 8),
          Expanded(child: Text('मॉडल: ${AiProviderDefaults.requestedDefaultModelId}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
          if (_checkingReadiness || _sending) SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
        SizedBox(height: 6),
        Text(_intelligentReady ? 'I AM READY · आदेश की प्रतीक्षा में' : (_checkingReadiness ? 'स्थायी जानकारी पढ़ी जा रही है…' : 'तैयारी पूरी नहीं हुई'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _intelligentReady ? AppTheme.emerald : AppTheme.adaptiveTextColor(AppTheme.ink))),
        if (_readinessError != null) ...[
          SizedBox(height: 6),
          Text(_readinessError!, style: TextStyle(fontSize: 12, color: Colors.red)),
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _checkingReadiness ? null : _initializeIntelligent, child: Text('दोबारा जाँचें'))),
        ],
      ])))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Card(child: ExpansionTile(
        leading: const Icon(Icons.list_alt_rounded),
        title: const Text('चैट से उपलब्ध काम'),
        subtitle: const Text('सवाल बिना PIN · बदलाव के लिए PIN + फिंगरप्रिंट'),
        children: [
          const ListTile(dense: true, leading: Icon(Icons.chat_bubble_outline), title: Text('सामान्य सवाल-जवाब — PIN नहीं')),
          const ListTile(dense: true, leading: Icon(Icons.lock_outline), title: Text('कमांड लिखकर Draft बनाना — छिपा PIN + फिंगरप्रिंट')),
          ListTile(dense: true, leading: const Icon(Icons.inventory_2_outlined), title: const Text('Draft Box जाँचना / Accept / Reject'),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminDraftManagerScreen()))),
          ListTile(dense: true, leading: const Icon(Icons.terminal_rounded), title: const Text('GitHub Build की खबर चैट में'),
            onTap: _checkBuilds),
          ListTile(dense: true, leading: const Icon(Icons.restore_rounded), title: const Text('पुराना सफल Build वापस लाएँ'),
            onTap: _rollbackDialog),
          const ListTile(dense: true, leading: Icon(Icons.info_outline_rounded), title: Text('Draft Accept से GitHub PR — अगला integration चरण')),
        ],
      ))),
      Expanded(child: _messages.isEmpty
        ? Center(child: Padding(padding: EdgeInsets.all(28), child: Text('सामान्य सवाल बिना PIN पूछें। बदलाव के लिए PIN मोड चुनें।', textAlign: TextAlign.center, style: TextStyle(height: 1.5))))
        : ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(14, 8, 14, 12), itemCount: _messages.length, itemBuilder: (context, index) => _bubble(_messages[index]))),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_pinMode) Row(children: [
          Expanded(child: TextField(controller: _pinInput, enabled: _intelligentReady && !_checkingReadiness,
            obscureText: !_showPin, keyboardType: TextInputType.number, maxLength: 12,
            decoration: InputDecoration(labelText: 'गोपनीय Admin PIN', counterText: '',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              suffixIcon: IconButton(onPressed: () => setState(() => _showPin = !_showPin),
                icon: Icon(_showPin ? Icons.visibility_off : Icons.visibility))))),
        ]),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          IconButton.filledTonal(
            tooltip: _pinMode ? 'PIN मोड बंद करें' : 'PIN कमांड मोड',
            onPressed: () => setState(() { _pinMode = !_pinMode; _showPin = false; _pinInput.clear(); }),
            icon: Icon(_pinMode ? Icons.lock_open_rounded : Icons.lock_rounded)),
          IconButton(onPressed: _showPinSetupDialog, tooltip: 'PIN सेट / बदलें', icon: const Icon(Icons.password_rounded)),
          Expanded(child: TextField(controller: _input, enabled: _intelligentReady && !_checkingReadiness,
            minLines: 3, maxLines: 7, textInputAction: TextInputAction.newline,
            decoration: InputDecoration(hintText: _pinMode ? 'PIN के साथ कमांड लिखें…' : 'अपना सवाल लिखें…',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), filled: true))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: _sending || !_loaded || !_intelligentReady || _checkingReadiness ? null : _send,
            icon: const Icon(Icons.send_rounded),
            style: IconButton.styleFrom(backgroundColor: AppTheme.forest, foregroundColor: Colors.white)),
        ]),
      ]))),
    ]);
    if (widget.embedded) return chatBody;
    return Scaffold(
      appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('SEVA SANGAM · INTELLIGENT', maxLines: 1, overflow: TextOverflow.ellipsis))])),
      body: chatBody,
    );
  }
}
).hasMatch(pin)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कमांड के लिए 6 से 12 अंकों का PIN भरें।')));
      return;
    }
    _input.clear();
    if (_pinMode) _pinInput.clear();
    setState(() { _messages.add({'role': 'user', 'text': prompt}); _sending = true; });
    _saveHistory();
    _scrollToBottom();
    try {
      if (_pinMode) {
        await OwnerSecurityService.instance.authorizeCommand(pin, prompt);
        final commandId = DateTime.now().microsecondsSinceEpoch.toString();
        final results = await AiCommandOrchestrator.instance.dispatch(commandId: commandId, command: prompt);
        final result = results.first;
        if (result.success) {
          final drafts = await AdminDraftStore.instance.load();
          final found = drafts.where((item) => item.id == result.draftId).toList();
          final title = found.isEmpty ? (result.draftId ?? 'नया Draft') : found.first.title;
          if (mounted) setState(() => _messages.add({'role': 'model',
            'text': 'PIN और फिंगरप्रिंट जाँच सफल। Draft तैयार है: ' + title + '.\\nअभी कोई बदलाव लाइव नहीं हुआ। Draft Box खोलकर जाँचें और Accept करें।'}));
        } else {
          if (mounted) setState(() => _messages.add({'role': 'error', 'text': 'कमांड अधिकृत हुई, लेकिन Draft नहीं बन सका: ' + (result.error ?? 'अज्ञात त्रुटि')}));
        }
      } else {
        final answer = await GeminiApiService.instance.sendTextOnlyMessage(prompt);
        if (mounted) setState(() => _messages.add({'role': 'model', 'text': answer}));
      }
    } catch (e) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': e.toString()}));
    } finally {
      if (mounted) { setState(() => _sending = false); _saveHistory(); _scrollToBottom(); }
    }
  }

  Future<void> _checkBuilds() async {
    try {
      final result = await OwnerSecurityService.instance.fetchBuilds();
      final runs = result['runs'];
      final lines = runs is List ? runs.map((item) {
        final row = Map<String, dynamic>.from(item as Map);
        return 'Build #${row['runNumber']} · ${row['status']} · ${row['conclusion'] ?? 'चल रहा है'}\\nCommit: ${row['sha']}\\n${row['url']}';
      }).join('\\n\\n') : 'अभी कोई Build विवरण नहीं मिला।';
      if (mounted) setState(() => _messages.add({'role': 'model', 'text': 'GitHub Build स्थिति:\\n' + lines}));
    } catch (error) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': 'Build स्थिति नहीं मिली: ' + error.toString()}));
    }
    _saveHistory(); _scrollToBottom();
  }

  Future<void> _rollbackDialog() async {
    final pin = TextEditingController();
    final sha = TextEditingController();
    final approved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('पुराना Build वापस लाएँ'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: sha, maxLines: 2, decoration: const InputDecoration(labelText: 'पहले सफल Build का 40-अक्षर Commit SHA')),
        TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'Admin PIN')),
        const Text('Fingerprint सत्यापन भी अनिवार्य होगा। Rollback main पर नया commit बनाएगा और सामान्य Build चलाएगा।', style: TextStyle(fontSize: 12)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Rollback शुरू करें')),
      ],
    ));
    if (approved == true) {
      try {
        final result = await OwnerSecurityService.instance.rollbackToCommit(pin.text.trim(), sha.text.trim());
        if (mounted) setState(() => _messages.add({'role': 'model', 'text': result['message']?.toString() ?? 'Rollback workflow शुरू हुआ।'}));
      } catch (error) {
        if (mounted) setState(() => _messages.add({'role': 'error', 'text': 'Rollback शुरू नहीं हुआ: ' + error.toString()}));
      }
      _saveHistory(); _scrollToBottom();
    }
    pin.dispose(); sha.dispose();
  }

  Future<void> _handleUnlockLink(Uri uri) async {
    try {
      final completed = await OwnerSecurityService.instance.completeUnlockEmailLink(uri);
      if (!completed || !mounted) return;
      setState(() => _messages.add({'role': 'model', 'text': 'Firebase ईमेल सत्यापन सफल हुआ। अब फिंगरप्रिंट के बाद नया PIN बनाएँ।'}));
      _saveHistory();
      await _showResetPinDialog();
    } catch (error) {
      if (mounted) setState(() => _messages.add({'role': 'error', 'text': 'ईमेल सत्यापन पूरा नहीं हुआ: ' + error.toString()}));
    }
  }

  Future<void> _showPinSetupDialog() async {
    final oldPin = TextEditingController();
    final newPin = TextEditingController();
    final confirmPin = TextEditingController();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Admin PIN सेट / बदलें'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: oldPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'पुराना PIN (पहली बार खाली छोड़ें)')),
        TextField(controller: newPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN')),
        TextField(controller: confirmPin, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN दोबारा')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('सुरक्षित करें')),
      ],
    ));
    if (saved == true) {
      try {
        if (newPin.text != confirmPin.text) throw ArgumentError('दोनों नए PIN एक जैसे नहीं हैं।');
        if (oldPin.text.trim().isEmpty) {
          await OwnerSecurityService.instance.setupFirstPin(newPin.text.trim());
        } else {
          await OwnerSecurityService.instance.changePin(oldPin.text.trim(), newPin.text.trim());
        }
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN सुरक्षित रूप से Worker पर सेट हुआ।')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PIN सेट नहीं हुआ: ' + error.toString())));
      }
    }
    oldPin.dispose(); newPin.dispose(); confirmPin.dispose();
  }

  Future<void> _showResetPinDialog() async {
    final next = TextEditingController();
    final confirm = TextEditingController();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('नया Admin PIN बनाएँ'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: next, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN')),
        TextField(controller: confirm, obscureText: true, keyboardType: TextInputType.number, maxLength: 12,
          decoration: const InputDecoration(labelText: 'नया PIN दोबारा')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('बाद में')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('PIN बदलें')),
      ],
    ));
    if (saved == true) {
      try {
        if (next.text != confirm.text) throw ArgumentError('दोनों नए PIN एक जैसे नहीं हैं।');
        await OwnerSecurityService.instance.resetPinAfterEmail(next.text.trim());
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('नया PIN बन गया और लॉक खुल गया।')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('नया PIN सेट नहीं हुआ: ' + error.toString())));
      }
    }
    next.dispose(); confirm.dispose();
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
          Text(isUser ? 'आप' : (isError ? 'कनेक्शन समस्या' : 'SEVA SANGAM · स्मार्ट सहायक'),
            style: TextStyle(fontWeight: FontWeight.bold, color: isUser ? Colors.white : (isError ? Colors.red.shade700 : AppTheme.adaptiveTextColor(AppTheme.emerald)))),
          SizedBox(height: 6),
          SelectableText(content, style: TextStyle(color: isUser ? Colors.white : AppTheme.adaptiveTextColor(AppTheme.ink), height: 1.45)),
        ]),
      ),
    );
  }

  @override
  void dispose() { _authLinkSubscription?.cancel(); _input.dispose(); _pinInput.dispose(); _scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final chatBody = Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 8), child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_intelligentReady ? Icons.verified_rounded : Icons.lock_clock_rounded, color: _intelligentReady ? AppTheme.emerald : AppTheme.gold), SizedBox(width: 8),
          Expanded(child: Text('मॉडल: ${AiProviderDefaults.requestedDefaultModelId}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
          if (_checkingReadiness || _sending) SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
        SizedBox(height: 6),
        Text(_intelligentReady ? 'I AM READY · आदेश की प्रतीक्षा में' : (_checkingReadiness ? 'स्थायी जानकारी पढ़ी जा रही है…' : 'तैयारी पूरी नहीं हुई'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _intelligentReady ? AppTheme.emerald : AppTheme.adaptiveTextColor(AppTheme.ink))),
        if (_readinessError != null) ...[
          SizedBox(height: 6),
          Text(_readinessError!, style: TextStyle(fontSize: 12, color: Colors.red)),
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _checkingReadiness ? null : _initializeIntelligent, child: Text('दोबारा जाँचें'))),
        ],
      ])))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Card(child: ExpansionTile(
        leading: const Icon(Icons.list_alt_rounded),
        title: const Text('चैट से उपलब्ध काम'),
        subtitle: const Text('सवाल बिना PIN · बदलाव के लिए PIN + फिंगरप्रिंट'),
        children: [
          const ListTile(dense: true, leading: Icon(Icons.chat_bubble_outline), title: Text('सामान्य सवाल-जवाब — PIN नहीं')),
          const ListTile(dense: true, leading: Icon(Icons.lock_outline), title: Text('कमांड लिखकर Draft बनाना — छिपा PIN + फिंगरप्रिंट')),
          ListTile(dense: true, leading: const Icon(Icons.inventory_2_outlined), title: const Text('Draft Box जाँचना / Accept / Reject'),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminDraftManagerScreen()))),
          ListTile(dense: true, leading: const Icon(Icons.terminal_rounded), title: const Text('GitHub Build की खबर चैट में'),
            onTap: _checkBuilds),
          ListTile(dense: true, leading: const Icon(Icons.restore_rounded), title: const Text('पुराना सफल Build वापस लाएँ'),
            onTap: _rollbackDialog),
          const ListTile(dense: true, leading: Icon(Icons.info_outline_rounded), title: Text('Draft Accept से GitHub PR — अगला integration चरण')),
        ],
      ))),
      Expanded(child: _messages.isEmpty
        ? Center(child: Padding(padding: EdgeInsets.all(28), child: Text('सामान्य सवाल बिना PIN पूछें। बदलाव के लिए PIN मोड चुनें।', textAlign: TextAlign.center, style: TextStyle(height: 1.5))))
        : ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(14, 8, 14, 12), itemCount: _messages.length, itemBuilder: (context, index) => _bubble(_messages[index]))),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_pinMode) Row(children: [
          Expanded(child: TextField(controller: _pinInput, enabled: _intelligentReady && !_checkingReadiness,
            obscureText: !_showPin, keyboardType: TextInputType.number, maxLength: 12,
            decoration: InputDecoration(labelText: 'गोपनीय Admin PIN', counterText: '',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              suffixIcon: IconButton(onPressed: () => setState(() => _showPin = !_showPin),
                icon: Icon(_showPin ? Icons.visibility_off : Icons.visibility))))),
        ]),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          IconButton.filledTonal(
            tooltip: _pinMode ? 'PIN मोड बंद करें' : 'PIN कमांड मोड',
            onPressed: () => setState(() { _pinMode = !_pinMode; _showPin = false; _pinInput.clear(); }),
            icon: Icon(_pinMode ? Icons.lock_open_rounded : Icons.lock_rounded)),
          IconButton(onPressed: _showPinSetupDialog, tooltip: 'PIN सेट / बदलें', icon: const Icon(Icons.password_rounded)),
          Expanded(child: TextField(controller: _input, enabled: _intelligentReady && !_checkingReadiness,
            minLines: 3, maxLines: 7, textInputAction: TextInputAction.newline,
            decoration: InputDecoration(hintText: _pinMode ? 'PIN के साथ कमांड लिखें…' : 'अपना सवाल लिखें…',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), filled: true))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: _sending || !_loaded || !_intelligentReady || _checkingReadiness ? null : _send,
            icon: const Icon(Icons.send_rounded),
            style: IconButton.styleFrom(backgroundColor: AppTheme.forest, foregroundColor: Colors.white)),
        ]),
      ]))),
    ]);
    if (widget.embedded) return chatBody;
    return Scaffold(
      appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('SEVA SANGAM · INTELLIGENT', maxLines: 1, overflow: TextOverflow.ellipsis))])),
      body: chatBody,
    );
  }
}
