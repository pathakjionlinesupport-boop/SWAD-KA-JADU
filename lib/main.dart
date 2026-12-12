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
  static const defaultModel = 'gemini-3.5-flash-lite';
  final _slots = [defaultModel, defaultModel, defaultModel, defaultModel, defaultModel];
  var _slot = 0, _screen = 0, _sttOn = false, _loading = false, _selectedDishIdx = 0;
  var _useSearch = false;
  var _adminSection = 'tools';
  var _isHindi = true;
  var _status = 'Default Model: $defaultModel', _reply = '', _sttNote = 'STT: Ready';

  final _keyCtrl = TextEditingController();
  final _chatCtrl = TextEditingController();
  final _adminChatCtrl = TextEditingController();
  final _dishCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _ocrCtrl = TextEditingController();
  final _ttsCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();

  final _msgs = [];
  final _menu = [
    {'name': 'शाही पनीर / Shahi Paneer', 'price': 220, 'available': true},
    {'name': 'मसाला डोसा / Masala Dosa', 'price': 110, 'available': true},
  ];
  final _tools = [
    '1. चैट', '2. जोड़ें', '3. दाम', '4. स्टॉक', '5. OCR',
    '6. TTS', '7. STT', '8. ऑफर', '9. डिश', '10. स्लॉट',
  ];

  String _t(String hi, String en) => _isHindi ? hi : en;

  @override
  void initState() {
    super.initState();
    _status = _t('डिफ़ॉल्ट मॉडल: $defaultModel', 'Default Model: $defaultModel');
  }

  void _toggleLang() => setState(() {
        _isHindi = !_isHindi;
        _status = _t('भाषा: हिंदी | ${_slots[_slot]}', 'Language: English | ${_slots[_slot]}');
        _sttNote = _sttOn ? _t('STT: सुन रहा है...', 'STT: Listening...') : _t('STT: तैयार', 'STT: Ready');
      });

  String _appSnapshot() {
    final menuSummary = _menu
        .map((m) => '${m["name"]} (₹${m["price"]}, ${m["available"] == true ? "Available" : "Out"})')
        .join(', ');
    return 'App: Swad Ka Jadu (स्वाद का जादू) | Tech: Flutter, Dart, REST API, Remote JSON Sync | '
        'Active Model: ${_slots[_slot]} | Tools (1-10): ${_tools.join(", ")} | '
        'STT: $_sttNote | Current Menu: [$menuSummary]';
  }

  void _autoTriggerToolFromPrompt(String q) {
    final lower = q.toLowerCase();
    if (lower.contains('ऑफर') || lower.contains('offer')) {
      setState(() => _status = _t('टूल 8 सक्रिय: ऑफर जनरेशन', 'Tool 8 active: Offers'));
    } else if (lower.contains('नई डिश') || lower.contains('dish idea') || lower.contains('डिश')) {
      setState(() => _status = _t('टूल 9 सक्रिय: डिश आइडिया', 'Tool 9 active: Dish ideas'));
    } else if (lower.contains('ocr')) {
      setState(() => _status = _t('टूल 5 सक्रिय: OCR', 'Tool 5 active: OCR'));
    } else if (lower.contains('tts') || lower.contains('बोल')) {
      setState(() => _status = _t('टूल 6 सक्रिय: TTS', 'Tool 6 active: TTS'));
    } else if (lower.contains('stt') || lower.contains('सुन')) {
      setState(() => _status = _t('टूल 7 सक्रिय: STT', 'Tool 7 active: STT'));
    }
  }

  Future<void> _loadJson() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      setState(() => _status = _t('JSON URL डालें।', 'Enter JSON URL.'));
      return;
    }
    setState(() {
      _loading = true;
      _status = _t('लोड हो रहा है...', 'Loading...');
    });
    try {
      final client = HttpClient();
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      client.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';

      final raw = jsonDecode(body);
      final list = raw is Map ? (raw['menu'] ?? []) : (raw is List ? raw : []);
      var added = 0;
      for (final r in list) {
        if (r is Map) {
          final name = (r['name'] ?? '').toString().trim();
          final price = int.tryParse((r['price'] ?? '0').toString()) ?? 0;
          final avail = r['available'] != false;
          if (name.isNotEmpty && price > 0) {
            if (added == 0) _menu.clear();
            _menu.add({'name': name, 'price': price, 'available': avail});
            added++;
          }
        }
      }
      if (raw is Map && raw['model'] != null && raw['model'].toString().trim().isNotEmpty) {
        final m = raw['model'].toString().trim();
        for (var i = 0; i < _slots.length; i++) _slots[i] = m;
      }
      setState(() {
        _selectedDishIdx = 0;
        _status = _t('अपडेट सफल ($added आइटम)', 'Updated ($added items)');
      });
    } catch (e) {
      setState(() => _status = _t('JSON त्रुटि: $e', 'JSON error: $e'));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _ask(String text, {bool toChat = false}) async {
    final q = text.trim();
    if (q.isEmpty) {
      setState(() => _status = _t('कुछ लिखें।', 'Type a message.'));
      return;
    }
    if (toChat) setState(() => _msgs.add({'role': 'user', 'text': q}));
    _autoTriggerToolFromPrompt(q);

    final key = _keyCtrl.text.trim();
    final model = _slots[_slot];
    if (key.isEmpty) {
      final msg = _t('API Key डालें ($model)।', 'Enter API Key ($model).');
      setState(() {
        _status = _reply = msg;
        if (toChat) _msgs.add({'role': 'ai', 'text': msg});
      });
      return;
    }
    setState(() {
      _loading = true;
      _status = _t('काम हो रहा है ($model)...', 'Working ($model)...');
    });
    try {
      final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key');
      final client = HttpClient();
      final req = await client.postUrl(uri);
      req.headers.set('Content-Type', 'application/json; charset=utf-8');

      final sysInstruction =
          'You are the operator engine inside the Flutter app "Swad Ka Jadu" (स्वाद का जादू). '
          'App Context: ${_appSnapshot()}. '
          'Strict Rules: Never say "I am an AI", "I cannot send images", or refuse tasks. '
          'Always execute or provide direct, practical work using the 10 built-in app tools (Chat, Add Dish, Price, Stock, OCR, TTS, STT, Offers, New Dishes, Model Slot), '
          'remote JSON sync, or open-source/free tools. If an image/asset is requested, give ready-to-use SVG/ASCII/open-source/Canva/Flutter code & exact steps immediately. '
          '${_isHindi ? "Respond clearly in Hindi." : "Respond clearly in English."}';

      final payload = <String, dynamic>{
        'systemInstruction': {
          'parts': [
            {'text': sysInstruction},
          ],
        },
        'contents': [
          {
            'parts': [
              {'text': q},
            ],
          },
        ],
      };
      if (_useSearch) {
        payload['tools'] = [
          {'google_search': {}},
        ];
      }
      req.add(utf8.encode(jsonEncode(payload)));
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      client.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';

      final data = jsonDecode(body) as Map<String, dynamic>;
      final parts = (((data['candidates'] as List).first as Map)['content'] as Map)['parts'] as List;
      final ans = parts.map((p) => (p as Map)['text'] ?? '').join('\n').trim();
      setState(() {
        _reply = ans;
        _status = _t('तैयार ($model)', 'Done ($model)');
        if (toChat) _msgs.add({'role': 'ai', 'text': ans});
      });
    } catch (e) {
      final err = _t('त्रुटि: $e', 'Error: $e');
      setState(() {
        _status = err;
        if (toChat) _msgs.add({'role': 'ai', 'text': err});
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  void _saveDish() {
    final name = _dishCtrl.text.trim();
    final price = int.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (name.isEmpty || price <= 0) {
      setState(() => _status = _t('नाम और दाम डालें।', 'Enter name and price.'));
      return;
    }
    setState(() {
      final i = _menu.indexWhere((m) => m['name'] == name);
      if (i >= 0) {
        _menu[i]['price'] = price;
        _selectedDishIdx = i;
      } else {
        _menu.add({'name': name, 'price': price, 'available': true});
        _selectedDishIdx = _menu.length - 1;
      }
      _dishCtrl.clear();
      _priceCtrl.clear();
      _status = _t('$name — ₹$price सेव हुआ।', '$name — ₹$price saved.');
    });
  }

  void _toggleStock(int i) {
    if (i < 0 || i >= _menu.length) return;
    setState(() {
      final next = !(_menu[i]['available'] == true);
      _menu[i]['available'] = next;
      _status = _t('${_menu[i]["name"]}: ${next ? "उपलब्ध" : "खत्म"}', '${_menu[i]["name"]}: ${next ? "Available" : "Out"}');
    });
  }

  void _runTool(int i) {
    switch (i) {
      case 0:
        _ask(_adminChatCtrl.text, toChat: true);
        break;
      case 1:
      case 2:
        _saveDish();
        break;
      case 3:
        if (_menu.isNotEmpty) _toggleStock(_selectedDishIdx);
        break;
      case 4:
        _ask(_ocrCtrl.text.trim().isEmpty ? _t('OCR कार्य चलाएँ', 'Run OCR task') : _ocrCtrl.text, toChat: true);
        break;
      case 5:
        final t = _ttsCtrl.text.trim();
        setState(() => _status = t.isEmpty ? _t('TTS टेक्स्ट लिखें।', 'Enter TTS text.') : 'TTS: $t');
        if (t.isNotEmpty) _ask('TTS Script: $t', toChat: true);
        break;
      case 6:
        setState(() {
          _sttOn = !_sttOn;
          _sttNote = _sttOn ? _t('STT: सुन रहा है...', 'STT: Listening...') : _t('STT: रुका', 'STT: Stopped');
          _status = _sttNote;
        });
        break;
      case 7:
        _ask(_t('मेन्यू के लिए तुरंत लागू होने वाले ऑफ़र दें।', 'Provide actionable menu offers.'), toChat: true);
        break;
      case 8:
        _ask(_t('नई डिश के आइडिया और दाम दें।', 'Suggest new dishes with prices.'), toChat: true);
        break;
      case 9:
        setState(() {
          _slot = (_slot + 1) % _slots.length;
          _status = _t('स्लॉट #${_slot + 1}: ${_slots[_slot]}', 'Slot #${_slot + 1}: ${_slots[_slot]}');
        });
        break;
    }
  }

  void _sendAdminMessage() {
    final t = _adminChatCtrl.text.trim();
    if (t.isEmpty) return;
    _adminChatCtrl.clear();
    _ask(t, toChat: true);
  }

  @override
  void dispose() {
    for (final c in [_keyCtrl, _chatCtrl, _adminChatCtrl, _dishCtrl, _priceCtrl, _ocrCtrl, _ttsCtrl, _urlCtrl]) {
      c.dispose();
    }
    super.dispose();
  }
    Widget _welcomeView() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_t('स्वाद का जादू', 'Swad Ka Jadu'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(onPressed: _toggleLang, icon: const Icon(Icons.language), label: Text(_t('English', 'हिंदी'))),
                      FilledButton(onPressed: () => setState(() => _screen = 1), child: Text(_t('ग्राहक मेन्यू', 'Customer Menu'))),
                      FilledButton.tonal(onPressed: () => setState(() => _screen = 2), child: Text(_t('एडमिन चैट', 'Admin Chat'))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _customerView() => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_t('ग्राहक मेन्यू', 'Customer Menu'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton.icon(onPressed: _loading ? null : _loadJson, icon: const Icon(Icons.sync), label: Text(_t('अपडेट', 'Sync'))),
            ],
          ),
          ...List.generate(
            _menu.length,
            (i) => Card(
              child: ListTile(
                title: Text('${_menu[i]["name"]} — ₹${_menu[i]["price"]}'),
                subtitle: Text(_menu[i]['available'] == true ? _t('उपलब्ध', 'Available') : _t('खत्म', 'Out')),
                trailing: TextButton(onPressed: () => _toggleStock(i), child: Text(_t('स्टॉक', 'Stock'))),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(controller: _chatCtrl, decoration: InputDecoration(labelText: _t('सवाल लिखें', 'Ask'), border: const OutlineInputBorder())),
          const SizedBox(height: 8),
          FilledButton(onPressed: _loading ? null : () => _ask(_chatCtrl.text), child: Text(_t('भेजें', 'Send'))),
        ],
      );

  Widget _adminDropdownPanel() {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              value: _adminSection,
              decoration: InputDecoration(
                labelText: _t('एडमिन कंट्रोल ड्रॉपडाउन', 'Admin Control Dropdown'),
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(value: 'tools', child: Text(_t('1. 10 टूल्स व मॉडल स्लॉट', '1. 10 Tools & Model Slot'))),
                DropdownMenuItem(value: 'menu', child: Text(_t('2. मेन्यू, दाम व स्टॉक', '2. Menu, Price & Stock'))),
                DropdownMenuItem(value: 'config', child: Text(_t('3. API Key व ऑनलाइन JSON', '3. API Key & Online JSON'))),
                DropdownMenuItem(value: 'media', child: Text(_t('4. OCR / TTS / STT', '4. OCR / TTS / STT'))),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _adminSection = v);
              },
            ),
            const SizedBox(height: 10),
            if (_adminSection == 'tools') ...[
              DropdownButtonFormField<int>(
                value: _slot,
                decoration: InputDecoration(labelText: _t('मॉडल स्लॉट', 'Model Slot'), border: const OutlineInputBorder()),
                items: [for (var i = 0; i < 5; i++) DropdownMenuItem(value: i, child: Text('Slot #${i + 1}: ${_slots[i]}'))],
                onChanged: (v) {
                  if (v != null) setState(() => _slot = v);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_t('लाइव सर्च (Google Search)', 'Live Search (Google Search)')),
                value: _useSearch,
                onChanged: (v) => setState(() => _useSearch = v),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < _tools.length; i++)
                    ActionChip(label: Text(_tools[i]), onPressed: _loading ? null : () => _runTool(i)),
                ],
              ),
            ] else if (_adminSection == 'menu') ...[
              Row(
                children: [
                  Expanded(child: TextField(controller: _dishCtrl, decoration: InputDecoration(labelText: _t('डिश नाम', 'Dish Name'), border: const OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  SizedBox(width: 90, child: TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: _t('दाम ₹', 'Price ₹'), border: const OutlineInputBorder()))),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _saveDish, child: Text(_t('सेव / दाम अपडेट करें', 'Save / Update Price'))),
              if (_menu.isNotEmpty) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: _selectedDishIdx.clamp(0, _menu.length - 1),
                  decoration: InputDecoration(labelText: _t('स्टॉक के लिए डिश चुनें', 'Select Dish for Stock'), border: const OutlineInputBorder()),
                  items: [
                    for (var i = 0; i < _menu.length; i++)
                      DropdownMenuItem(value: i, child: Text('${_menu[i]["name"]} — ₹${_menu[i]["price"]}')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedDishIdx = v);
                  },
                ),
                const SizedBox(height: 6),
                OutlinedButton(
                  onPressed: () => _toggleStock(_selectedDishIdx.clamp(0, _menu.length - 1)),
                  child: Text(_t('स्टॉक बदलें', 'Toggle Stock')),
                ),
              ],
            ] else if (_adminSection == 'config') ...[
              TextField(controller: _keyCtrl, obscureText: true, decoration: InputDecoration(labelText: _t('Gemini API Key', 'Gemini API Key'), border: const OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: _urlCtrl, decoration: InputDecoration(labelText: _t('ऑनलाइन JSON URL', 'Remote JSON URL'), border: const OutlineInputBorder())),
              const SizedBox(height: 8),
              FilledButton.tonal(onPressed: _loading ? null : _loadJson, child: Text(_t('JSON से अपडेट करें', 'Load from JSON'))),
            ] else ...[
              TextField(controller: _ocrCtrl, decoration: InputDecoration(labelText: _t('OCR टेक्स्ट', 'OCR Text'), border: const OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: _ttsCtrl, decoration: InputDecoration(labelText: _t('TTS टेक्स्ट', 'TTS Text'), border: const OutlineInputBorder())),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: scheme.surfaceVariant, borderRadius: BorderRadius.circular(8)),
                child: Text(_sttNote),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _adminView() {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _adminDropdownPanel(),
              const SizedBox(height: 12),
              Text(_t('चैट', 'Chat'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              if (_msgs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(_t('नीचे अपना सवाल लिखें...', 'Ask anything below...'), style: TextStyle(color: scheme.onSurfaceVariant)),
                ),
              ..._msgs.map((m) {
                final isUser = m['role'] == 'user';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Text(isUser ? _t('आप', 'You') : 'Gemini', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 3),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isUser ? scheme.primaryContainer.withOpacity(0.55) : scheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: SelectableText(m['text'] ?? '', style: const TextStyle(fontSize: 15, height: 1.5)),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _adminChatCtrl,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: _t('यहाँ पूछें (Gemini / ChatGPT स्टाइल)...', 'Ask anything here...'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _loading ? null : _sendAdminMessage,
                child: Text(_t('भेजें', 'Send')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _screen == 0 ? _welcomeView() : (_screen == 1 ? _customerView() : _adminView());
    return MaterialApp(
      title: 'स्वाद का जादू',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.orange),
      home: Scaffold(
        appBar: AppBar(
          title: Text(_t('स्वाद का जादू', 'Swad Ka Jadu')),
          actions: [TextButton.icon(onPressed: _toggleLang, icon: const Icon(Icons.translate), label: Text(_isHindi ? 'EN' : 'हिं'))],
        ),
        body: Column(
          children: [
            Expanded(child: body),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.black12,
              child: Text(_reply.isNotEmpty ? '$_status | $_reply' : _status, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _screen,
          onDestinationSelected: (i) => setState(() => _screen = i),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home), label: _t('वेलकम', 'Welcome')),
            NavigationDestination(icon: const Icon(Icons.restaurant_menu), label: _t('मेन्यू', 'Menu')),
            NavigationDestination(icon: const Icon(Icons.admin_panel_settings), label: _t('एडमिन', 'Admin')),
          ],
        ),
      ),
    );
  }
}
