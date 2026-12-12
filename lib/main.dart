// ================= भाग 1: IMPORTS & ENTRY POINT =================
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

void main() => runApp(const SwadKaJaduApp());

// ================= भाग 2: ROOT WIDGET & THEME =================
class SwadKaJaduApp extends StatefulWidget {
  const SwadKaJaduApp({super.key});
  @override
  State<SwadKaJaduApp> createState() => _SwadKaJaduAppState();
}

// ================= भाग 3: STATE, MODEL SLOTS & CONTROLLERS =================
class _SwadKaJaduAppState extends State<SwadKaJaduApp> {
  static const String defaultGeminiModel = 'gemini-3.5-flash-lite';
  final List<String> _modelSlots = [
    defaultGeminiModel,
    defaultGeminiModel,
    defaultGeminiModel,
    defaultGeminiModel,
    defaultGeminiModel,
  ];
  int _activeSlot = 0;
  int _tabIndex = 0;

  final TextEditingController _keyCtrl = TextEditingController();
  final TextEditingController _chatCtrl = TextEditingController();
  final TextEditingController _dishNameCtrl = TextEditingController();
  final TextEditingController _dishPriceCtrl = TextEditingController();
  final TextEditingController _ocrTextCtrl = TextEditingController();
  final TextEditingController _ttsTextCtrl = TextEditingController();

  String _status = 'डिफ़ॉल्ट मॉडल: $defaultGeminiModel';
  String _reply = 'यहाँ Gemini का उत्तर दिखेगा।';
  bool _loading = false;
  bool _sttListening = false;
  String _sttNote = 'STT स्टेटस: तैयार';

  final List> _menuItems = [
    {'name': 'शाही पनीर', 'price': 220, 'available': true},
    {'name': 'मसाला डोसा', 'price': 110, 'available': true},
  ];

  final List<String> _tools = [
    '1. Gemini चैट',
    '2. मेन्यू मैनेजर',
    '3. प्राइस सेटिंग',
    '4. स्टॉक टॉगल',
    '5. OCR स्कैन (टेक्स्ट)',
    '6. TTS बोलें',
    '7. STT सुनें',
    '8. ऑफर जनरेटर',
    '9. डिश आइडिया',
    '10. मॉडल स्लॉट्स',
  ];

  // ================= भाग 4: LIFECYCLE & CLEANUP =================
  @override
  void dispose() {
    _keyCtrl.dispose();
    _chatCtrl.dispose();
    _dishNameCtrl.dispose();
    _dishPriceCtrl.dispose();
    _ocrTextCtrl.dispose();
    _ttsTextCtrl.dispose();
    super.dispose();
  }

  // ================= भाग 5: GEMINI API ENGINE (DEFAULT: gemini-3.5-flash-lite) =================
  Future<void> _callGemini(String promptText, {String? customModel}) async {
    final String apiKey = _keyCtrl.text.trim();
    final String model = customModel ?? _modelSlots[_activeSlot];
    if (apiKey.isEmpty || promptText.trim().isEmpty) {
      setState(() => _status = 'API Key और टेक्स्ट दर्ज करें ($model)');
      return;
    }
    setState(() {
      _loading = true;
      _status = 'भेजा जा रहा है ($model)...';
    });
    try {
      final Uri uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
      );
      final HttpClient client = HttpClient();
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      req.add(
        utf8.encode(
          jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': 'केवल हिंदी में उत्तर दें:\n$promptText'},
                ],
              },
            ],
          }),
        ),
      );
      final HttpClientResponse res = await req.close();
      final String body = await utf8.decodeStream(res);
      client.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final Map<String, dynamic> data = jsonDecode(body) as Map<String, dynamic>;
      final List<dynamic> candidates = data['candidates'] as List<dynamic>;
      final Map<String, dynamic> firstCandidate =
          candidates.first as Map<String, dynamic>;
      final Map<String, dynamic> content =
          firstCandidate['content'] as Map<String, dynamic>;
      final List<dynamic> parts = content['parts'] as List<dynamic>;
      setState(() {
        _reply = parts
            .map((dynamic p) => (p as Map<String, dynamic>)['text'] ?? '')
            .join('\n')
            .trim();
        _status = 'सफल ($model)';
      });
    } catch (e) {
      setState(() => _status = 'त्रुटि ($model): $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  // ================= भाग 6: MENU, PRICE & STOCK ACTIONS =================
  void _addOrUpdateDish() {
    final String name = _dishNameCtrl.text.trim();
    final int price = int.tryParse(_dishPriceCtrl.text.trim()) ?? 0;
    if (name.isEmpty || price <= 0) {
      setState(() => _status = 'सही डिश नाम और दाम डालें।');
      return;
    }
    setState(() {
      final int idx = _menuItems.indexWhere((m) => m['name'] == name);
      if (idx >= 0) {
        _menuItems[idx]['price'] = price;
        _status = '$name का दाम ₹$price अपडेट हुआ।';
      } else {
        _menuItems.add(<String, dynamic>{
          'name': name,
          'price': price,
          'available': true,
        });
        _status = '$name (₹$price) मेन्यू में जोड़ा गया।';
      }
      _dishNameCtrl.clear();
      _dishPriceCtrl.clear();
    });
  }

  // ================= भाग 7: OCR, TTS & STT MODULES =================
  void _runOcrSummary() {
    final String raw = _ocrTextCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() => _status = 'OCR के लिए मेन्यू/बिल टेक्स्ट डालें।');
      return;
    }
    _callGemini('इस OCR टेक्स्ट को साफ सूची और दाम में बदलें:\n$raw');
  }

  void _runTtsPreview() {
    final String text = _ttsTextCtrl.text.trim();
    setState(() {
      _status = text.isEmpty
          ? 'TTS के लिए टेक्स्ट लिखें।'
          : 'TTS तैयार: "$text"';
    });
  }

  void _toggleStt() {
    setState(() {
      _sttListening = !_sttListening;
      _sttNote = _sttListening
          ? 'STT स्टेटस: सुन रहा है...'
          : 'STT स्टेटस: रुका हुआ';
    });
  }

  // ================= भाग 8: AI ADMIN ORCHESTRATOR (10 TOOLS) =================
  void _runOrchestratorTool(int index) {
    final String menuSummary = _menuItems
        .map((m) {
          final bool avail = (m['available'] as bool?) ?? false;
          final String stateText = avail ? 'उपलब्ध' : 'स्टॉक खत्म';
          return '${m['name']} (₹${m['price']}, $stateText)';
        })
        .join(', ');
    switch (index) {
      case 0:
      case 1:
      case 2:
      case 3:
        _callGemini(
          'एडमिन ऑर्केस्ट्रेटर (${_tools[index]}): वर्तमान मेन्यू -> $menuSummary',
        );
        break;
      case 4:
        _runOcrSummary();
        break;
      case 5:
        _runTtsPreview();
        break;
      case 6:
        _toggleStt();
        break;
      case 7:
        _callGemini('इन डिश के लिए छोटा आकर्षक ऑफर लिखें: $menuSummary');
        break;
      case 8:
        _callGemini('रेस्तरां मेन्यू के लिए 3 नई लोकप्रिय डिश और दाम सुझाएँ।');
        break;
      case 9:
        setState(() {
          _status =
              'सक्रिय स्लॉट #${_activeSlot + 1}: ${_modelSlots[_activeSlot]}';
        });
        break;
    }
  }

  // ================= भाग 9: CUSTOMER MENU & ADMIN UI =================
  Widget _buildCustomerTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text(
          'ग्राहक मेन्यू',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ..._menuItems.map((item) {
          final bool avail = (item['available'] as bool?) ?? false;
          return Card(
            child: ListTile(
              title: Text('${item['name']} — ₹${item['price']}'),
              subtitle: Text(avail ? 'उपलब्ध' : 'स्टॉक खत्म'),
            ),
          );
        }),
        const SizedBox(height: 10),
        TextField(
          controller: _chatCtrl,
          decoration: const InputDecoration(
            labelText: 'ग्राहक प्रश्न / ऑर्डर सुझाव',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _loading ? null : () => _callGemini(_chatCtrl.text),
          child: const Text('Gemini से पूछें'),
        ),
      ],
    );
  }

  Widget _buildAdminTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        DropdownButtonFormField<int>(
          value: _activeSlot,
          items: List.generate(
            5,
            (int i) => DropdownMenuItem<int>(
              value: i,
              child: Text('स्लॉट #${i + 1}: ${_modelSlots[i]}'),
            ),
          ),
          onChanged: (int? v) {
            if (v != null) {
              setState(() {
                _activeSlot = v;
                _status = 'मॉडल: ${_modelSlots[v]}';
              });
            }
          },
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _keyCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Gemini API Key',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _dishNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'डिश नाम',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 95,
              child: TextField(
                controller: _dishPriceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'दाम ₹',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _addOrUpdateDish,
          child: const Text('मेन्यू सेव/अपडेट करें'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _ocrTextCtrl,
          decoration: const InputDecoration(
            labelText: 'OCR टेक्स्ट',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _ttsTextCtrl,
          decoration: const InputDecoration(
            labelText: 'TTS टेक्स्ट',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Text(_sttNote),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: List.generate(
            _tools.length,
            (int i) => ActionChip(
              label: Text(_tools[i]),
              onPressed: _loading ? null : () => _runOrchestratorTool(i),
            ),
          ),
        ),
      ],
    );
  }

  // ================= भाग 10: SCAFFOLD, NAVIGATION & OUTPUT CARD =================
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'स्वाद का जादू',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.orange),
      home: Scaffold(
        appBar: AppBar(title: const Text('स्वाद का जादू')),
        body: Column(
          children: [
            Expanded(
              child: _tabIndex == 0 ? _buildCustomerTab() : _buildAdminTab(),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.black12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _status,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(_reply, maxLines: 4, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (int i) => setState(() => _tabIndex = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.restaurant_menu),
              label: 'ग्राहक मेन्यू',
            ),
            NavigationDestination(
              icon: Icon(Icons.admin_panel_settings),
              label: 'एडमिन AI',
            ),
          ],
        ),
      ),
    );
  }
}
