import 'package:flutter/material.dart';
import '../services/admin_command_store.dart';
import '../services/ai_command_orchestrator.dart';
import '../services/admin_draft_store.dart';
import '../theme/app_theme.dart';

class AdminChatCenterScreen extends StatefulWidget {
  const AdminChatCenterScreen({super.key});

  @override
  State<AdminChatCenterScreen> createState() => _AdminChatCenterScreenState();
}

class _AdminChatCenterScreenState extends State<AdminChatCenterScreen> {
  final TextEditingController _input = TextEditingController();
  List<AdminCommand> _commands = [];
  List<AiAgentRunResult> _lastRuns = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await AdminCommandStore.instance.load();
    if (!mounted) return;
    setState(() {
      _commands = items;
      _loading = false;
    });
  }

  Future<void> _sendCommand() async {
    final commandText = _input.text.trim();
    if (commandText.isEmpty || _sending) return;
    final commandId = DateTime.now().microsecondsSinceEpoch.toString();
    final command = AdminCommand(id: commandId, text: commandText, createdAt: DateTime.now(), sentToDraft: true);
    _input.clear();
    setState(() {
      _sending = true;
      _lastRuns = [];
    });
    await AdminCommandStore.instance.add(command);
    await _load();
    try {
      final results = await AiCommandOrchestrator.instance.dispatch(commandId: commandId, command: commandText);
      if (!mounted) return;
      setState(() => _lastRuns = results);
      final success = results.where((result) => result.success).length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$success / ${results.length} स्वतंत्र ड्राफ्ट सेव हुए। Draft Manager में देखें।')),
      );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('कमांड सेव हुआ, लेकिन एजेंट चलाने में समस्या: $error')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('पूरी कमांड हिस्ट्री हटाएँ?'),
        content: const Text('सभी सेव किए गए मालिक निर्देश इस डिवाइस से हट जाएँगे। Draft Manager के प्रस्ताव नहीं हटेंगे।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करें')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('हटाएँ')),
        ],
      ),
    );
    if (confirmed == true) {
      await AdminCommandStore.instance.clearAll();
      await _load();
    }
  }

  Future<void> _delete(AdminCommand command) async {
    await AdminCommandStore.instance.delete(command.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('AI COMMAND CENTER'),
      actions: [
        IconButton(
          tooltip: 'कमांड हिस्ट्री साफ करें',
          onPressed: _commands.isEmpty || _loading || _sending ? null : _clearHistory,
          icon: const Icon(Icons.delete_sweep_outlined),
        ),
      ],
    ),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(Icons.hub_rounded, color: AppTheme.emerald),
                              SizedBox(width: 8),
                              Expanded(child: Text('एक कमांड · स्वतंत्र विशेषज्ञ ड्राफ्ट', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.forest))),
                            ]),
                            SizedBox(height: 8),
                            Text('आपका एक निर्देश चार अलग-अलग विशेषज्ञ भूमिकाओं को भेजा जाएगा। हर भूमिका अपना अलग जवाब बनाएगी और Draft Manager में अलग सेव करेगी। वे एक-दूसरे के ड्राफ्ट नहीं पढ़ते।', style: TextStyle(height: 1.45)),
                            SizedBox(height: 8),
                            Text('ईमानदार स्थिति: अभी ये चार विशेषज्ञ भूमिकाएँ एक ही जुड़े Gemini इंजन से चलती हैं; Qwen/अन्य offline मॉडल अभी live कनेक्ट नहीं हैं।', style: TextStyle(fontSize: 12, color: AppTheme.muted, height: 1.4)),
                            SizedBox(height: 10),
                            Wrap(spacing: 6, runSpacing: 6, children: [
                              Chip(label: Text('डिजाइन')),
                              Chip(label: Text('प्रोडक्ट')),
                              Chip(label: Text('इंजीनियरिंग')),
                              Chip(label: Text('गुणवत्ता / सुरक्षा')),
                            ]),
                          ],
                        ),
                      ),
                    ),
                    if (_lastRuns.isNotEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('इस कमांड के परिणाम', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.forest)),
                            const SizedBox(height: 8),
                            ..._lastRuns.map((run) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(run.success ? Icons.check_circle : Icons.error_outline, color: run.success ? AppTheme.emerald : Colors.red),
                              title: Text(run.agentName),
                              subtitle: Text(run.success ? 'अलग Draft सेव हुआ' : (run.error ?? 'एजेंट विफल')),
                            )),
                          ]),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Expanded(child: Text('कमांड हिस्ट्री', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.forest))),
                      Text('${_commands.length} निर्देश', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                    ]),
                    if (_commands.isEmpty)
                      const Padding(padding: EdgeInsets.all(28), child: Text('अभी कोई कमांड नहीं है। नीचे बॉक्स में अपना पहला निर्देश लिखें।', textAlign: TextAlign.center)),
                    ..._commands.map((command) => Card(
                      margin: const EdgeInsets.only(top: 9),
                      child: Padding(
                        padding: const EdgeInsets.all(13),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            const Icon(Icons.terminal_rounded, color: AppTheme.emerald),
                            const SizedBox(width: 8),
                            const Expanded(child: Text('मालिक का कमांड', style: TextStyle(fontWeight: FontWeight.bold))),
                            IconButton(tooltip: 'हटाएँ', onPressed: () => _delete(command), icon: const Icon(Icons.delete_outline)),
                          ]),
                          Text(command.text),
                          const SizedBox(height: 6),
                          Text(command.createdAt.toLocal().toString().substring(0, 16), style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                          const Text('एजेंट परिणाम Draft Manager में सुरक्षित रखें।', style: TextStyle(fontSize: 11, color: AppTheme.emerald)),
                        ]),
                      ),
                    )),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: TextField(
                    controller: _input,
                    minLines: 2,
                    maxLines: 5,
                    maxLength: 2000,
                    decoration: const InputDecoration(
                      hintText: 'अपना कमांड लिखें… सभी विशेषज्ञों को भेजें',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                  )),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'सभी विशेषज्ञों को कमांड भेजें',
                    onPressed: _sending ? null : _sendCommand,
                    icon: _sending
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(backgroundColor: AppTheme.forest, foregroundColor: Colors.white),
                  ),
                ]),
              ),
            ),
          ],
        ),
  );
}
