import 'package:flutter/material.dart';
import '../services/admin_command_store.dart';
import '../services/admin_draft_store.dart';
import '../theme/app_theme.dart';

class AdminChatCenterScreen extends StatefulWidget {
  const AdminChatCenterScreen({super.key});

  @override
  State<AdminChatCenterScreen> createState() => _AdminChatCenterScreenState();
}

class _AdminChatCenterScreenState extends State<AdminChatCenterScreen> {
  List<AdminCommand> _commands = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await AdminCommandStore.instance.load();
    if (!mounted) return;
    setState(() { _commands = items; _loading = false; });
  }

  Future<void> _clearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('पूरी चैट हिस्ट्री हटाएँ?'),
        content: const Text('सभी सेव किए गए मालिक निर्देश इस डिवाइस से हट जाएँगे। यह काम वापस नहीं किया जा सकेगा।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करें')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('पूरी हिस्ट्री हटाएँ')),
        ],
      ),
    );
    if (confirmed == true) {
      await AdminCommandStore.instance.clearAll();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('चैट हिस्ट्री हटा दी गई।')),
        );
      }
    }
  }

  Future<void> _addCommand() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('नया मालिक निर्देश'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            minLines: 3,
            maxLines: 6,
            maxLength: 1200,
            decoration: const InputDecoration(
              labelText: 'निर्देश लिखें',
              hintText: 'उदाहरण: मेन्यू स्क्रीन के लिए नया लेआउट प्रस्ताव तैयार करें।',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty ? 'निर्देश लिखना जरूरी है।' : null,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करें')),
          ElevatedButton(onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(dialogContext, true);
          }, child: const Text('निर्देश सेव करें')),
        ],
      ),
    );
    if (saved == true) {
      await AdminCommandStore.instance.add(AdminCommand(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        text: controller.text.trim(),
        createdAt: DateTime.now(),
      ));
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('निर्देश सुरक्षित हुआ। अभी कोई AI कार्रवाई नहीं हुई।')),
        );
      }
    }
    controller.dispose();
  }

  Future<void> _makeDraft(AdminCommand command) async {
    await AdminDraftStore.instance.add(AdminDraft(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'AI निर्देश की समीक्षा',
      details: command.text,
      category: 'AI सेवा',
      cost: 'मूल्यांकन आवश्यक',
      costType: 'मूल्यांकन आवश्यक',
      createdAt: DateTime.now(),
    ));
    await AdminCommandStore.instance.update(command.copyWith(sentToDraft: true));
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('निर्देश Draft Manager में भेजा गया। मालिक की मंजूरी के बिना कुछ लागू नहीं होगा।')),
      );
    }
  }

  Future<void> _delete(AdminCommand command) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('निर्देश हटाएँ?'),
        content: const Text('यह निर्देश और उसका स्थानीय रिकॉर्ड हट जाएगा।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('रद्द करें')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('हटाएँ')),
        ],
      ),
    );
    if (ok == true) {
      await AdminCommandStore.instance.delete(command.id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('AI CHAT CENTER'),
      actions: [
        IconButton(
          tooltip: 'पूरी चैट हिस्ट्री हटाएँ',
          onPressed: _commands.isEmpty || _loading ? null : _clearHistory,
          icon: const Icon(Icons.delete_sweep_outlined),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _addCommand,
      icon: const Icon(Icons.add_comment_outlined),
      label: const Text('नया निर्देश'),
    ),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(Icons.info_outline, color: AppTheme.emerald),
                      SizedBox(width: 8),
                      Expanded(child: Text('निर्देश केंद्र', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                    ]),
                    SizedBox(height: 8),
                    Text('यहाँ मालिक के निर्देश सुरक्षित रखे जाते हैं। AI Provider अभी कनेक्ट नहीं है, इसलिए यह स्क्रीन AI से जवाब मिलने का दावा नहीं करती।'),
                    SizedBox(height: 8),
                    Text('हिस्ट्री अपने-आप 3 महीने से पुराने निर्देश हटाती है। ऊपर दिए विकल्प से पूरी हिस्ट्री कभी भी हटाई जा सकती है।', style: TextStyle(fontWeight: FontWeight.w600)),
                    SizedBox(height: 8),
                    Text('किसी निर्देश को Draft Manager में भेजें. वह बदलाव तभी आगे बढ़ेगा जब मालिक समीक्षा और मंजूरी देगा।', style: TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
              if (_commands.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Text('अभी कोई निर्देश सेव नहीं है। “नया निर्देश” दबाकर शुरुआत करें।', textAlign: TextAlign.center),
                ),
              ..._commands.map((command) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.message_outlined, color: AppTheme.emerald),
                      const SizedBox(width: 8),
                      Expanded(child: Text(
                        command.sentToDraft ? 'Draft में भेजा गया' : 'मालिक का निर्देश',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      )),
                      IconButton(
                        tooltip: 'हटाएँ',
                        onPressed: () => _delete(command),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ]),
                    Text(command.text),
                    const SizedBox(height: 8),
                    Text(command.createdAt.toLocal().toString().substring(0, 16),
                      style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                    if (!command.sentToDraft) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          onPressed: () => _makeDraft(command),
                          icon: const Icon(Icons.drafts_outlined),
                          label: const Text('Draft Manager में भेजें'),
                        ),
                      ),
                    ],
                  ]),
                ),
              )),
            ],
          ),
        ),
  );
}
