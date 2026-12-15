import 'package:flutter/material.dart';
import '../services/gemini_api_service.dart';
import '../ai/ai_provider_defaults.dart';
import '../theme/app_theme.dart';

class AdminGeminiSettingsScreen extends StatefulWidget {
  const AdminGeminiSettingsScreen({super.key});
  @override
  State<AdminGeminiSettingsScreen> createState() => _AdminGeminiSettingsScreenState();
}

class _AdminGeminiSettingsScreenState extends State<AdminGeminiSettingsScreen> {
  final _controller = TextEditingController();
  bool _saved = false, _loading = true, _busy = false, _showKey = false, _success = false;
  String? _message;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final value = await GeminiApiService.instance.hasApiKey();
    if (mounted) setState(() { _saved = value; _loading = false; });
  }

  Future<void> _save() async {
    if (_controller.text.trim().isEmpty) {
      setState(() { _message = 'पहले API Key डालें।'; _success = false; }); return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      await GeminiApiService.instance.saveApiKey(_controller.text);
      if (!mounted) return;
      setState(() { _saved = true; _message = 'API Key इस डिवाइस के सुरक्षित स्टोरेज में सेव हो गई।'; _success = true; _controller.clear(); });
    } catch (e) {
      if (mounted) setState(() { _message = e.toString(); _success = false; });
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _test() async {
    final key = _controller.text.trim();
    if (key.isEmpty) {
      setState(() { _message = 'कनेक्शन टेस्ट करने के लिए API Key डालें।'; _success = false; }); return;
    }
    setState(() { _busy = true; _message = 'Gemini से कनेक्शन जाँचा जा रहा है...'; });
    try {
      final answer = await GeminiApiService.instance.generateWithKey(key, 'Reply with exactly: GEMINI_CONNECTION_OK');
      await GeminiApiService.instance.saveApiKey(key);
      if (!mounted) return;
      setState(() { _saved = true; _controller.clear(); _message = 'कनेक्शन सफल। Gemini का जवाब: ' + answer; _success = true; });
    } catch (e) {
      if (mounted) setState(() { _message = e.toString(); _success = false; });
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('API Key हटाएँ?'),
      content: const Text('इस डिवाइस से सेव की गई Gemini API Key हट जाएगी।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('रद्द करें')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('हटाएँ')),
      ],
    ));
    if (ok == true) {
      await GeminiApiService.instance.deleteApiKey();
      if (mounted) setState(() { _saved = false; _message = 'API Key हटा दी गई।'; _success = true; });
    }
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('GEMINI API SETTINGS')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.smart_toy_rounded, color: AppTheme.emerald, size: 28), SizedBox(width: 10), Expanded(child: Text('Gemini API कनेक्शन', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)))]),
          const SizedBox(height: 12),
          const Text('डिफॉल्ट मॉडल: ' + AiProviderDefaults.requestedDefaultModelId),
          const SizedBox(height: 8),
          Row(children: [Icon(_saved ? Icons.check_circle : Icons.info_outline, color: _saved ? AppTheme.emerald : Colors.orange), const SizedBox(width: 8), Text(_saved ? 'इस डिवाइस में API Key सेव है' : 'API Key अभी सेव नहीं है')]),
        ]))),
        const SizedBox(height: 14),
        TextField(controller: _controller, obscureText: !_showKey, autocorrect: false, enableSuggestions: false,
          decoration: InputDecoration(labelText: 'Gemini API Key', hintText: 'अपनी API Key यहाँ डालें', prefixIcon: const Icon(Icons.key_rounded),
            suffixIcon: IconButton(onPressed: () => setState(() => _showKey = !_showKey), icon: Icon(_showKey ? Icons.visibility_off : Icons.visibility)))),
        const SizedBox(height: 12),
        ElevatedButton.icon(onPressed: _busy ? null : _test, icon: const Icon(Icons.wifi_tethering_rounded), label: const Text('कनेक्शन टेस्ट करें और सेव करें')),
        OutlinedButton.icon(onPressed: _busy ? null : _save, icon: const Icon(Icons.save_outlined), label: const Text('बिना टेस्ट किए सेव करें')),
        if (_saved) TextButton.icon(onPressed: _busy ? null : _remove, icon: const Icon(Icons.delete_outline), label: const Text('सेव की गई API Key हटाएँ')),
        if (_busy) const Padding(padding: EdgeInsets.all(14), child: Center(child: CircularProgressIndicator())),
        if (_message != null) Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(_message!, style: TextStyle(color: _success ? AppTheme.emerald : Colors.red.shade700)))),
        const SizedBox(height: 12),
        const Card(child: Padding(padding: EdgeInsets.all(14), child: Text(
          'सुरक्षा सूचना: API Key Android Secure Storage में सेव होगी, लेकिन मोबाइल ऐप में उपयोग होने वाली Key पूरी तरह छिपी नहीं रह सकती। इसे केवल अपने निजी उपयोग के लिए रखें, खर्च/कोटा सीमित करें और Key किसी से साझा न करें।',
          style: TextStyle(fontSize: 12, height: 1.5),
        ))),
      ],
    ),
  );
}
