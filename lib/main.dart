import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

void main() => runApp(const SwadKaJaduApp());

class SwadKaJaduApp extends StatefulWidget {
  const SwadKaJaduApp({super.key});
  @override
  State<SwadKaJaduApp> createState() => _SwadKaJaduAppState();
}

class _SwadKaJaduAppState extends State<SwadKaJaduApp> {
  final List<String> _modelSlots = List.filled(5, 'gemini-3.5-flash-lite');
  int _activeSlot = 0;
  final TextEditingController _chatInputController = TextEditingController();
  final TextEditingController _keyController = TextEditingController();
  String _status = 'तैयार (मॉडल: gemini-3.5-flash-lite)';
  String _reply = 'यहाँ उत्तर दिखेगा।';
  bool _loading = false;

  @override
  void dispose() {
    _chatInputController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _sendChat({bool askSug = false}) async {
    final key = _keyController.text.trim();
    final model = _modelSlots[_activeSlot];
    final prompt = _chatInputController.text.trim();

    if (key.isEmpty || prompt.isEmpty) {
      setState(() => _status = 'कृपया API Key और संदेश लिखें।');
      return;
    }

    final finalPrompt = askSug
        ? '$prompt\nकृपया सुझाव और बेहतर विकल्प भी दें।'
        : prompt;

    setState(() {
      _loading = true;
      _status = 'भेजा जा रहा है ($model)...';
    });

    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key',
      );
      final client = HttpClient();
      final req = await client.postUrl(uri);
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      req.add(utf8.encode(jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': 'केवल हिंदी में उत्तर दें:\n$finalPrompt'}
            ]
          }
        ]
      })));
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      client.close();

      if (res.statusCode != 200) {
        throw 'HTTP ${res.statusCode}';
      }

      final data = jsonDecode(body) as Map<String, dynamic>;
      final parts =
          (data['candidates'] as List).first['content']['parts'] as List;
      setState(() {
        _reply = parts.map((p) => p['text'] ?? '').join('\n').trim();
        _status = 'सफल ($model)';
      });
    } catch (e) {
      setState(() => _status = 'त्रुटि: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'स्वाद का जादू',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      home: Scaffold(
        appBar: AppBar(title: const Text('स्वाद का जादू')),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            DropdownButtonFormField<int>(
              value: _activeSlot,
              items: List.generate(
                5,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text('स्लॉट #${i + 1}: ${_modelSlots[i]}'),
                ),
              ),
              onChanged: (v) {
                if (v != null) setState(() => _activeSlot = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _keyController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Gemini API Key',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _chatInputController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'अपना संदेश लिखें',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ActionChip(
                  label: const Text('भेजें'),
                  onPressed: _loading ? null : () => _sendChat(askSug: false),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  label: const Text('सुझाव सहित भेजें'),
                  onPressed: _loading ? null : () => _sendChat(askSug: true),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(_status, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(_reply),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
