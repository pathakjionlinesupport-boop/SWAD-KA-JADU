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

// ================= भाग 3: STATE, CHAT THREAD, MODEL SLOTS & CONTROLLERS =================
class _SwadKaJaduAppState extends State<SwadKaJaduApp> {
  static const defaultGeminiModel = 'gemini-3.5-flash-lite';
  final _modelSlots = [
    defaultGeminiModel,
    defaultGeminiModel,
    defaultGeminiModel,
    defaultGeminiModel,
    defaultGeminiModel,
  ];
  var _activeSlot = 0;

  // 0 = Welcome Screen, 1 = Customer Menu, 2 = Admin AI Panel
  var _screenIndex = 0;
  // true = Hindi, false = English
  var _isHindi = true;

  final _keyCtrl = TextEditingController();
  final _chatCtrl = TextEditingController();
  final _adminChatCtrl = TextEditingController();
  final _dishNameCtrl = TextEditingController();
  final _dishPriceCtrl = TextEditingController();
  final _ocrTextCtrl = TextEditingController();
  final _ttsTextCtrl = TextEditingController();

  var _status = 'Default Model: $defaultGeminiModel';
  var _reply = '';
  var _loading = false;
  var _sttListening = false;
  var _sttNote = 'STT: Ready';

  // {'role': 'user' | 'ai', 'text': '...'}
  final _chatMessages = >[];

  final _menuItems = [
    {'name': 'शाही पनीर / Shahi Paneer', 'price': 220, 'available': true},
    {'name': 'मसाला डोसा / Masala Dosa', 'price': 110, 'available': true},
  ];

  final _tools = [
    '1. Gemini चैट',
    '2. मेन्यू जोड़ें',
    '3. दाम बदलें',
    '4. स्टॉक बदलें',
    '5. OCR स्कैन',
    '6. TTS बोलें',
    '7. STT सुनें',
    '8. ऑफर आइडिया',
    '9. डिश आइडिया',
    '10. मॉडल स्लॉट',
  ];

  String _t(String hi, String en) => _isHindi ? hi : en;

  // ================= भाग 4: LIFECYCLE & LANGUAGE TOGGLE =================
  @override
  void initState() {
    super.initState();
    _status = _t(
      'डिफ़ॉल्ट मॉडल: $defaultGeminiModel',
      'Default Model: $defaultGeminiModel',
    );
  }

  void _toggleLanguage() {
    setState(() {
      _isHindi = !_isHindi;
      _status = _t(
        'भाषा हिंदी हुई | मॉडल: ${_modelSlots[_activeSlot]}',
        'Language: English | Model: ${_modelSlots[_activeSlot]}',
      );
      _sttNote = _sttListening
          ? _t('STT: सुन रहा है...', 'STT: Listening...')
          : _t('STT: तैयार', 'STT: Ready');
    });
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _chatCtrl.dispose();
    _adminChatCtrl.dispose();
    _dishNameCtrl.dispose();
    _dishPriceCtrl.dispose();
    _ocrTextCtrl.dispose();
    _ttsTextCtrl.dispose();
    super.dispose();
  }

  // ================= भाग 5: GEMINI API ENGINE (NORMAL CHAT) =================
  Future<void> _callGemini(
    String promptText, {
    String? customModel,
    bool addToAdminThread = false,
  }) async {
    final apiKey = _keyCtrl.text.trim();
    final model = customModel ?? _modelSlots[_activeSlot];
    final cleanPrompt = promptText.trim();

    if (cleanPrompt.isEmpty) {
      setState(() {
        _status = _t('कुछ लिखें।', 'Type a message.');
      });
      return;
    }

    if (addToAdminThread) {
      setState(() {
        _chatMessages.add({'role': 'user', 'text': cleanPrompt});
      });
    }

    if (apiKey.isEmpty) {
      final msg = _t(
        'Gemini API Key डालें ($model)।',
        'Enter Gemini API Key ($model).',
      );
      setState(() {
        _status = msg;
        _reply = msg;
        if (addToAdminThread) {
          _chatMessages.add({'role': 'ai', 'text': msg});
        }
      });
      return;
    }

    setState(() {
      _loading = true;
      _status = _t('जवाब आ रहा है ($model)...', 'Replying ($model)...');
    });

    final langHint = _isHindi ? 'हिंदी में जवाब दें:\n' : 'Reply in English:\n';

    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
      );
      final client = HttpClient();
      final req = await client.postUrl(uri);
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      req.add(
        utf8.encode(
          jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': '$langHint$cleanPrompt'},
                ],
              },
            ],
          }),
        ),
      );
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      client.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';

      final data = jsonDecode(body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>;
      final first = candidates.first as Map<String, dynamic>;
      final content = first['content'] as Map<String, dynamic>;
      final parts = content['parts'] as List<dynamic>;
      final answerText = parts
          .map((p) => (p as Map<String, dynamic>)['text'] ?? '')
          .join('\n')
          .trim();

      setState(() {
        _reply = answerText;
        _status = _t('तैयार ($model)', 'Done ($model)');
        if (addToAdminThread) {
          _chatMessages.add({'role': 'ai', 'text': answerText});
        }
      });
    } catch (e) {
      final errText = _t('त्रुटि: $e', 'Error: $e');
      setState(() {
        _status = errText;
        if (addToAdminThread) {
          _chatMessages.add({'role': 'ai', 'text': errText});
        }
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  void _sendAdminChat() {
    final text = _adminChatCtrl.text.trim();
    if (text.isEmpty) return;
    _adminChatCtrl.clear();
    _callGemini(text, addToAdminThread: true);
  }

  // ================= भाग 6: MENU, PRICE & STOCK CONTROLS =================
  void _saveDish() {
    final name = _dishNameCtrl.text.trim();
    final price = int.tryParse(_dishPriceCtrl.text.trim()) ?? 0;
    if (name.isEmpty || price <= 0) {
      setState(() {
        _status = _t('डिश नाम और दाम डालें।', 'Enter dish name and price.');
      });
      return;
    }
    setState(() {
      final idx = _menuItems.indexWhere((m) => m['name'] == name);
      if (idx >= 0) {
        _menuItems[idx]['price'] = price;
        _status = _t('$name का दाम ₹$price अपडेट हुआ।', '$name price updated to ₹$price.');
      } else {
        _menuItems.add({'name': name, 'price': price, 'available': true});
        _status = _t('$name (₹$price) मेन्यू में जुड़ा।', '$name (₹$price) added to menu.');
      }
      _dishNameCtrl.clear();
      _dishPriceCtrl.clear();
    });
  }

  void _toggleDishStock(int index) {
    setState(() {
      final current = _menuItems[index]['available'] == true;
      _menuItems[index]['available'] = !current;
      _status = _t(
        '${_menuItems[index]['name']} स्टॉक: ${!current ? 'उपलब्ध' : 'स्टॉक खत्म'}',
        '${_menuItems[index]['name']} stock: ${!current ? 'Available' : 'Out of Stock'}',
      );
    });
  }

  // ================= भाग 7: OCR, TTS & STT MODULES =================
  void _runOcr() {
    final raw = _ocrTextCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() => _status = _t('OCR टेक्स्ट डालें।', 'Enter OCR text.'));
      return;
    }
    _callGemini(raw, addToAdminThread: true);
  }

  void _runTts() {
    final text = _ttsTextCtrl.text.trim();
    setState(() {
      _status = text.isEmpty
          ? _t('TTS टेक्स्ट लिखें।', 'Enter TTS text.')
          : _t('TTS तैयार: "$text"', 'TTS Ready: "$text"');
    });
  }

  void _runStt() {
    setState(() {
      _sttListening = !_sttListening;
      _sttNote = _sttListening
          ? _t('STT: सुन रहा है...', 'STT: Listening...')
          : _t('STT: रुका हुआ', 'STT: Stopped');
      _status = _sttNote;
    });
  }

  // ================= भाग 8: ADMIN TOOLS (10 TOOLS) =================
  void _runTool(int index) {
    switch (index) {
      case 0:
        _callGemini(_adminChatCtrl.text, addToAdminThread: true);
        break;
      case 1:
      case 2:
        _saveDish();
        break;
      case 3:
        if (_menuItems.isNotEmpty) _toggleDishStock(0);
        break;
      case 4:
        _runOcr();
        break;
      case 5:
        _runTts();
        break;
      case 6:
        _runStt();
        break;
      case 7:
        _callGemini(
          _t('रेस्तरां मेन्यू के लिए ऑफ़र आइडिया दें।', 'Give offer ideas for the restaurant menu.'),
          addToAdminThread: true,
        );
        break;
      case 8:
        _callGemini(
          _t('नई डिश के आइडिया दें।', 'Suggest new dish ideas.'),
          addToAdminThread: true,
        );
        break;
      case 9:
        setState(() {
          _activeSlot = (_activeSlot + 1) % _modelSlots.length;
          _status = _t(
            'स्लॉट #${_activeSlot + 1}: ${_modelSlots[_activeSlot]}',
            'Slot #${_activeSlot + 1}: ${_modelSlots[_activeSlot]}',
          );
        });
        break;
    }
  }

  // ================= भाग 9: WELCOME, CUSTOMER MENU & NORMAL CHAT ADMIN UI =================
  Widget _buildWelcomeScreen() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('स्वाद का जादू', 'Swad Ka Jadu'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _toggleLanguage,
                      icon: const Icon(Icons.language),
                      label: Text(_t('English', 'हिंदी')),
                    ),
                    FilledButton(
                      onPressed: () => setState(() => _screenIndex = 1),
                      child: Text(_t('ग्राहक मेन्यू', 'Customer Menu')),
                    ),
                    FilledButton.tonal(
                      onPressed: () => setState(() => _screenIndex = 2),
                      child: Text(_t('एडमिन चैट', 'Admin Chat')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerScreen() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          _t('ग्राहक मेन्यू', 'Customer Menu'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...List.generate(_menuItems.length, (i) {
          final item = _menuItems[i];
          final avail = item['available'] == true;
          return Card(
            child: ListTile(
              title: Text('${item['name']} — ₹${item['price']}'),
              subtitle: Text(avail ? _t('उपलब्ध', 'Available') : _t('स्टॉक खत्म', 'Out of Stock')),
              trailing: TextButton(
                onPressed: () => _toggleDishStock(i),
                child: Text(_t('स्टॉक', 'Stock')),
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        TextField(
          controller: _chatCtrl,
          decoration: InputDecoration(
            labelText: _t('सवाल लिखें', 'Ask a question'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _loading ? null : () => _callGemini(_chatCtrl.text),
          child: Text(_t('भेजें', 'Send')),
        ),
      ],
    );
  }

  Widget _buildAdminScreen() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        DropdownButtonFormField<int>(
          value: _activeSlot,
          items: [
            for (var i = 0; i < 5; i++)
              DropdownMenuItem(
                value: i,
                child: Text('Slot #${i + 1}: ${_modelSlots[i]}'),
              ),
          ],
          onChanged: (v) {
            if (v != null) {
              setState(() {
                _activeSlot = v;
                _status = _t('मॉडल: ${_modelSlots[v]}', 'Model: ${_modelSlots[v]}');
              });
            }
          },
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _keyCtrl,
          obscureText: true,
          decoration: InputDecoration(
            labelText: _t('Gemini API Key', 'Gemini API Key'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        // Clean Chat Stream Layout (like a normal chat conversation)
        ..._chatMessages.map((m) {
          final isUser = m['role'] == 'user';
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  isUser ? _t('आप', 'You') : 'Gemini',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser
                        ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.55)
                        : Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: SelectableText(
                    m['text'] ?? '',
                    style: const TextStyle(fontSize: 14, height: 1.45),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _adminChatCtrl,
                minLines: 1,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: _t('यहाँ मैसेज लिखें...', 'Write a message...'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _loading ? null : _sendAdminChat,
              child: Text(_t('भेजें', 'Send')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _dishNameCtrl,
                decoration: InputDecoration(
                  labelText: _t('डिश नाम', 'Dish Name'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 95,
              child: TextField(
                controller: _dishPriceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _t('दाम ₹', 'Price ₹'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _saveDish,
          child: Text(_t('मेन्यू सेव करें', 'Save Menu')),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _ocrTextCtrl,
          decoration: InputDecoration(
            labelText: _t('OCR टेक्स्ट', 'OCR Text'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _ttsTextCtrl,
          decoration: InputDecoration(
            labelText: _t('TTS टेक्स्ट', 'TTS Text'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 6),
        Text(_sttNote),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < _tools.length; i++)
              ActionChip(
                label: Text(_tools[i]),
                onPressed: _loading ? null : () => _runTool(i),
              ),
          ],
        ),
      ],
    );
  }

  // ================= भाग 10: SCAFFOLD, TOP LANGUAGE BAR & STATUS =================
  @override
  Widget build(BuildContext context) {
    Widget currentBody;
    if (_screenIndex == 0) {
      currentBody = _buildWelcomeScreen();
    } else if (_screenIndex == 1) {
      currentBody = _buildCustomerScreen();
    } else {
      currentBody = _buildAdminScreen();
    }

    return MaterialApp(
      title: 'स्वाद का जादू',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.orange),
      home: Scaffold(
        appBar: AppBar(
          title: Text(_t('स्वाद का जादू', 'Swad Ka Jadu')),
          actions: [
            TextButton.icon(
              onPressed: _toggleLanguage,
              icon: const Icon(Icons.translate),
              label: Text(_isHindi ? 'EN' : 'हिं'),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(child: currentBody),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.black12,
              child: Text(
                _reply.isNotEmpty ? '$_status | $_reply' : _status,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _screenIndex,
          onDestinationSelected: (i) => setState(() => _screenIndex = i),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home),
              label: _t('वेलकम', 'Welcome'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.restaurant_menu),
              label: _t('ग्राहक मेन्यू', 'Menu'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.admin_panel_settings),
              label: _t('एडमिन चैट', 'Admin Chat'),
            ),
          ],
        ),
      ),
    );
  }
}
