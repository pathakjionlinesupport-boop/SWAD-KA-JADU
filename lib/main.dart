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
  static const defModel = 'gemini-3.5-flash-lite', draftId = '271903';
  final _slots = [defModel, defModel, defModel, defModel, defModel];
  var _slot = 0, _screen = 0, _loading = false, _dishIdx = 0, _varNo = 1, _useSearch = false;
  var _sec = 'tools', _isHindi = true, _status = 'Default Model: $defModel', _reply = '';
  var _sttNote = 'Mic/STT: Not connected', _logoLabel = 'स्वाद का जादू (डिफ़ॉल्ट)';

  final _keyCtrl = TextEditingController(), _chatCtrl = TextEditingController();
  final _adminCtrl = TextEditingController(), _dishCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(), _ocrCtrl = TextEditingController();
  final _ttsCtrl = TextEditingController(), _urlCtrl = TextEditingController();

  final _msgs = [];
  final _drafts = [];
  final _palettes = [
    [Color(0xFFFF6D00), Color(0xFFFFF3E0)],
    [Color(0xFF1565C0), Color(0xFFE3F2FD)],
    [Color(0xFF2E7D32), Color(0xFFE8F5E9)],
    [Color(0xFFAD1457), Color(0xFFFCE4EC)],
    [Color(0xFF4A148C), Color(0xFFF3E5F5)],
  ];
  final _menu = [
    {'name': 'शाही पनीर / Shahi Paneer', 'price': 220, 'available': true},
    {'name': 'मसाला डोसा / Masala Dosa', 'price': 110, 'available': true},
  ];
  final _tools = ['1. चैट', '2. जोड़ें', '3. दाम', '4. स्टॉक', '5. OCR', '6. TTS', '7. माइक', '8. ऑफर', '9. डिश', '10. स्लॉट'];

  String _t(String hi, String en) => _isHindi ? hi : en;

  @override
  void initState() {
    super.initState();
    _status = _t('डिफ़ॉल्ट मॉडल: $defModel', 'Default Model: $defModel');
    _sttNote = _t('माइक/STT: जुड़ा नहीं है', 'Mic/STT: Not connected');
  }

  void _toggleLang() => setState(() {
        _isHindi = !_isHindi;
        _status = _t('भाषा: हिंदी | ${_slots[_slot]}', 'Language: English | ${_slots[_slot]}');
        _sttNote = _t('माइक/STT: जुड़ा नहीं है', 'Mic/STT: Not connected');
      });

  void _onMic() => setState(() {
        _sttNote = _t('माइक/STT जुड़ा नहीं है — टेक्स्ट लिखें।', 'Mic/STT not connected — type text.');
        _status = _sttNote;
      });

  String _cleanText(String s) => s
      .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
      .replaceAll(RegExp(r'[`<>]'), '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  String _draftType(String c) {
    final l = c.toLowerCase();
    if (l.contains('लोगो') || l.contains('logo')) return 'LOGO';
    if (l.contains('बैनर') || l.contains('banner')) return 'BANNER';
    if (l.contains('खाने') || l.contains('food') || l.contains('डिश')) return 'FOOD_PHOTO';
    if (l.contains('फोटो') || l.contains('photo') || l.contains('इमेज')) return 'PHOTO';
    if (l.contains('टेम्पलेट') || l.contains('template')) return 'TEMPLATE';
    return 'TEXT';
  }

  String _styleInfo(int v, int p) {
    final s = [
      _t('रंग: केसरिया-स्वर्ण | डिज़ाइन: सर्कल | लेआउट: सेंटर', 'Colors: Saffron-Gold | Circle | Center'),
      _t('रंग: नीला-सिल्वर | डिज़ाइन: बैज | लेआउट: वर्टिकल', 'Colors: Blue-Silver | Badge | Vertical'),
      _t('रंग: हरा-क्रीम | डिज़ाइन: फ्रेम | लेआउट: ग्रिड', 'Colors: Green-Cream | Frame | Grid'),
      _t('रंग: गुलाबी-रोज़ | डिज़ाइन: रिबन | लेआउट: हेडर', 'Colors: Rose-Blush | Ribbon | Header'),
      _t('रंग: बैंगनी-लैवेंडर | डिज़ाइन: ज्योमेट्रिक | लेआउट: स्प्लिट', 'Colors: Plum-Lavender | Geometric | Split'),
    ];
    return '${_t("विकल्प", "Option")} #$v • ${s[p % s.length]}';
  }

  String _tipInfo(String type) => type == 'LOGO'
      ? _t('सुझाव: आइकॉन व नाम का स्पष्ट संतुलन रखें।', 'Tip: Keep clear icon-to-title balance.')
      : _t('सुझाव: मुख्य संदेश साफ व छोटा रखें।', 'Tip: Keep main message clear & concise.');
    Future<String> _makeDraftBody(String cmd, String type, String st) async {
    final key = _keyCtrl.text.trim(), m = _slots[_slot];
    if (key.isEmpty) return _t('सहायक ड्राफ्ट ($st): "$cmd" तैयार है।', 'Assistant draft ($st): "$cmd" ready.');
    try {
      final cli = HttpClient();
      final req = await cli.postUrl(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$key'));
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      req.add(utf8.encode(jsonEncode({
        'contents': [{'parts': [{'text': 'Plain text draft (no code) for $type "$cmd" ($st). ${_isHindi ? "Hindi" : "English"}.'}]}]
      })));
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      cli.close();
      if (res.statusCode == 200) {
        final d = jsonDecode(body) as Map<String, dynamic>;
        final parts = (((d['candidates'] as List).first as Map)['content'] as Map)['parts'] as List;
        final txt = _cleanText(parts.map((p) => (p as Map)['text'] ?? '').join('\n'));
        if (txt.isNotEmpty) return txt;
      }
    } catch (_) {}
    return _t('सहायक ड्राफ्ट ($st): "$cmd" सेव किया गया।', 'Assistant draft ($st): "$cmd" saved.');
  }

  Future<void> _runDraftCommands(String raw) async {
    final items = raw.split(RegExp(r'[\n;,]+')).map((e) => e.trim()).where((e) => e.contains(draftId)).toList();
    if (items.isEmpty) return;
    setState(() {
      _loading = true;
      _status = _t('ID 271903 मान्य — ड्राफ्ट बन रहा है...', 'ID 271903 valid — creating draft...');
    });
    for (final line in items) {
      final cmd = line.replaceAll(draftId, '').trim();
      final type = _draftType(cmd.isEmpty ? line : cmd);
      final p = _varNo % _palettes.length, st = _styleInfo(_varNo, p);
      final body = await _makeDraftBody(cmd.isEmpty ? line : cmd, type, st);
      _drafts.insert(0, {
        'cmd': cmd.isEmpty ? line : cmd, 'type': type, 'body': body,
        'style': st, 'tip': _tipInfo(type), 'state': 'PENDING', 'var': _varNo, 'pal': p,
      });
      _varNo++;
    }
    setState(() {
      _loading = false;
      _status = _t('${items.length} ड्राफ्ट सेव हुए।', '${items.length} draft(s) saved.');
    });
  }

  void _acceptDraft(int i) => setState(() {
        _drafts[i]['state'] = 'ACCEPTED';
        if (_drafts[i]['type'] == 'LOGO') _logoLabel = '${_drafts[i]["cmd"]} (${_drafts[i]["style"]})';
        _status = _t('ड्राफ्ट एक्सेप्ट व लागू हुआ।', 'Draft accepted & applied.');
      });

  void _rejectDraft(int i) => setState(() {
        _drafts[i]['state'] = 'REJECTED';
        _status = _t('ड्राफ्ट रिजेक्ट किया गया।', 'Draft rejected.');
      });

  Future<void> _anotherDraft(int i) async {
    final d = _drafts[i], nv = (d['var'] as int) + 1, np = ((d['pal'] as int) + 1) % _palettes.length;
    final st = _styleInfo(nv, np);
    setState(() {
      _loading = true;
      _status = _t('नया विकल्प #$nv बन रहा है...', 'Creating option #$nv...');
    });
    final body = await _makeDraftBody(d['cmd'], d['type'], st);
    setState(() {
      d['var'] = nv;
      d['pal'] = np;
      d['style'] = st;
      d['body'] = body;
      d['tip'] = _tipInfo(d['type']);
      d['state'] = 'PENDING';
      _loading = false;
      _status = _t('विकल्प #$nv सेव हुआ।', 'Option #$nv saved.');
    });
  }

  void _applyTip(int i) => setState(() {
        _drafts[i]['body'] = '${_drafts[i]["body"]}\n\n${_drafts[i]["tip"]}';
        _drafts[i]['state'] = 'TIP_APPLIED';
        _status = _t('सुझाव अप्लाई हुआ।', 'Suggestion applied.');
      });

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
      final cli = HttpClient();
      final req = await cli.getUrl(Uri.parse(url));
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      cli.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final raw = jsonDecode(body);
      final list = raw is Map ? (raw['menu'] ?? []) : (raw is List ? raw : []);
      var n = 0;
      for (final r in list) {
        if (r is Map) {
          final name = (r['name'] ?? '').toString().trim(), pr = int.tryParse('${r["price"] ?? 0}') ?? 0;
          if (name.isNotEmpty && pr > 0) {
            if (n == 0) _menu.clear();
            _menu.add({'name': name, 'price': pr, 'available': r['available'] != false});
            n++;
          }
        }
      }
      if (raw is Map && '${raw["model"] ?? ""}'.trim().isNotEmpty) {
        for (var i = 0; i < _slots.length; i++) _slots[i] = '${raw["model"]}'.trim();
      }
      setState(() => _status = _t('अपडेट सफल ($n आइटम)', 'Updated ($n items)'));
    } catch (e) {
      setState(() => _status = _t('JSON त्रुटि: $e', 'JSON error: $e'));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _ask(String text, {bool toChat = false}) async {
    final q = text.trim();
    if (q.isEmpty) return;
    if (toChat) setState(() => _msgs.add({'role': 'user', 'text': q}));
    if (q.contains(draftId)) {
      await _runDraftCommands(q);
      final msg = _t('आईडी 271903 के अनुसार ड्राफ्ट बॉक्स में सेव कर दिया गया है।', 'Saved in Draft Box under ID 271903.');
      setState(() {
        _reply = msg;
        if (toChat) _msgs.add({'role': 'ai', 'text': msg});
      });
      return;
    }
    final key = _keyCtrl.text.trim(), m = _slots[_slot];
    if (key.isEmpty) {
      final msg = _t('API Key डालें ($m)।', 'Enter API Key ($m).');
      setState(() {
        _status = _reply = msg;
        if (toChat) _msgs.add({'role': 'ai', 'text': msg});
      });
      return;
    }
    setState(() {
      _loading = true;
      _status = _t('जवाब आ रहा है ($m)...', 'Replying ($m)...');
    });
    try {
      final cli = HttpClient();
      final req = await cli.postUrl(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$key'));
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      final sys = 'App: Swad Ka Jadu (Flutter, $_sttNote, Logo: $_logoLabel). '
          'Strict rule: NEVER output code, tags, or backticks; give clean plain text only; never say "I am an AI". '
          '${_isHindi ? "Reply in Hindi." : "Reply in English."}';
      final pay = <String, dynamic>{
        'systemInstruction': {'parts': [{'text': sys}]},
        'contents': [{'parts': [{'text': q}]}],
      };
      if (_useSearch) pay['tools'] = [{'google_search': {}}];
      req.add(utf8.encode(jsonEncode(pay)));
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      cli.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final d = jsonDecode(body) as Map<String, dynamic>;
      final parts = (((d['candidates'] as List).first as Map)['content'] as Map)['parts'] as List;
      final ans = _cleanText(parts.map((p) => (p as Map)['text'] ?? '').join('\n'));
      setState(() {
        _reply = ans;
        _status = _t('तैयार ($m)', 'Done ($m)');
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
    final name = _dishCtrl.text.trim(), pr = int.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (name.isEmpty || pr <= 0) return;
    setState(() {
      final i = _menu.indexWhere((m) => m['name'] == name);
      if (i >= 0) _menu[i]['price'] = pr; else _menu.add({'name': name, 'price': pr, 'available': true});
      _dishCtrl.clear();
      _priceCtrl.clear();
      _status = _t('$name — ₹$pr सेव हुआ।', '$name — ₹$pr saved.');
    });
  }

  void _toggleStock(int i) => setState(() {
        final next = !(_menu[i]['available'] == true);
        _menu[i]['available'] = next;
        _status = _t('${_menu[i]["name"]}: ${next ? "उपलब्ध" : "खत्म"}', '${_menu[i]["name"]}: ${next ? "Available" : "Out"}');
      });

  void _runTool(int i) {
    switch (i) {
      case 0: _ask(_adminCtrl.text, toChat: true); break;
      case 1: case 2: _saveDish(); break;
      case 3: if (_menu.isNotEmpty) _toggleStock(_dishIdx.clamp(0, _menu.length - 1)); break;
      case 4: _ask(_ocrCtrl.text.trim().isEmpty ? _t('OCR के बारे में बताएं', 'Explain OCR') : _ocrCtrl.text, toChat: true); break;
      case 5: setState(() => _status = _ttsCtrl.text.trim().isEmpty ? _t('TTS टेक्स्ट लिखें।', 'Enter TTS text.') : 'TTS: ${_ttsCtrl.text.trim()}'); break;
      case 6: _onMic(); break;
      case 7: _ask(_t('अच्छे ऑफ़र आइडिया बताएं।', 'Suggest menu offers.'), toChat: true); break;
      case 8: _ask(_t('नई डिश के आइडिया बताएं।', 'Suggest new dishes.'), toChat: true); break;
      case 9: setState(() { _slot = (_slot + 1) % _slots.length; _status = 'Slot #${_slot + 1}: ${_slots[_slot]}'; }); break;
    }
  }

  @override
  void dispose() {
    for (final c in [_keyCtrl, _chatCtrl, _adminCtrl, _dishCtrl, _priceCtrl, _ocrCtrl, _ttsCtrl, _urlCtrl]) c.dispose();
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
                  const SizedBox(height: 6),
                  Text('${_t("लोगो", "Logo")}: $_logoLabel', style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(onPressed: _toggleLang, icon: const Icon(Icons.language), label: Text(_t('English', 'हिंदी'))),
                      FilledButton(onPressed: () => setState(() => _screen = 1), child: Text(_t('मेन्यू', 'Menu'))),
                      FilledButton.tonal(onPressed: () => setState(() => _screen = 2), child: Text(_t('एडमिन', 'Admin'))),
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
              Text(_t('ग्राहक मेन्यू', 'Menu'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton.icon(onPressed: _loading ? null : _loadJson, icon: const Icon(Icons.sync), label: Text(_t('अपडेट', 'Sync'))),
            ],
          ),
          ...List.generate(_menu.length, (i) => Card(child: ListTile(
            title: Text('${_menu[i]["name"]} — ₹${_menu[i]["price"]}'),
            subtitle: Text(_menu[i]['available'] == true ? _t('उपलब्ध', 'Available') : _t('खत्म', 'Out')),
            trailing: TextButton(onPressed: () => _toggleStock(i), child: Text(_t('स्टॉक', 'Stock'))),
          ))),
          const SizedBox(height: 8),
          TextField(controller: _chatCtrl, decoration: InputDecoration(labelText: _t('सवाल लिखें', 'Ask'), border: const OutlineInputBorder())),
          const SizedBox(height: 8),
          FilledButton(onPressed: _loading ? null : () => _ask(_chatCtrl.text), child: Text(_t('भेजें', 'Send'))),
        ],
      );

  Widget _draftBox() => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${_t("ड्राफ्ट बॉक्स (271903)", "Draft Box (271903)")} • ${_drafts.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ...List.generate(_drafts.length, (i) {
                final d = _drafts[i], p = _palettes[(d['pal'] as int) % _palettes.length];
                return Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: p[1], borderRadius: BorderRadius.circular(10), border: Border.all(color: p[0], width: 1.5)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${d["type"]} — ${d["cmd"]} [${d["state"]}]', style: TextStyle(fontWeight: FontWeight.bold, color: p[0])),
                      Text(d['style'] ?? '', style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 4),
                      SelectableText(d['body'] ?? '', style: const TextStyle(fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        FilledButton(onPressed: _loading ? null : () => _acceptDraft(i), child: Text(_t('एक्सेप्ट', 'Accept'))),
                        OutlinedButton(onPressed: _loading ? null : () => _rejectDraft(i), child: Text(_t('रिजेक्ट', 'Reject'))),
                        FilledButton.tonal(onPressed: _loading ? null : () => _anotherDraft(i), child: Text(_t('अनदर ऑप्शन', 'Another Option'))),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        Expanded(child: Text(d['tip'] ?? '', style: const TextStyle(fontSize: 12))),
                        TextButton(onPressed: _loading ? null : () => _applyTip(i), child: Text(_t('अप्लाई', 'Apply'))),
                      ]),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      );

  Widget _adminPanel() => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                value: _sec,
                decoration: InputDecoration(labelText: _t('एडमिन ड्रॉपडाउन', 'Admin Dropdown'), border: const OutlineInputBorder()),
                items: [
                  DropdownMenuItem(value: 'tools', child: Text(_t('1. 10 टूल्स व स्लॉट', '1. 10 Tools & Slot'))),
                  DropdownMenuItem(value: 'menu', child: Text(_t('2. मेन्यू व स्टॉक', '2. Menu & Stock'))),
                  DropdownMenuItem(value: 'cfg', child: Text(_t('3. API Key व JSON', '3. API Key & JSON'))),
                  DropdownMenuItem(value: 'io', child: Text(_t('4. OCR / TTS / माइक', '4. OCR / TTS / Mic'))),
                ],
                onChanged: (v) { if (v != null) setState(() => _sec = v); },
              ),
              const SizedBox(height: 8),
              if (_sec == 'tools') ...[
                DropdownButtonFormField<int>(
                  value: _slot,
                  items: [for (var i = 0; i < 5; i++) DropdownMenuItem(value: i, child: Text('Slot #${i + 1}: ${_slots[i]}'))],
                  onChanged: (v) { if (v != null) setState(() => _slot = v); },
                ),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(_t('लाइव सर्च', 'Live Search')), value: _useSearch, onChanged: (v) => setState(() => _useSearch = v)),
                Wrap(spacing: 6, runSpacing: 6, children: [for (var i = 0; i < _tools.length; i++) ActionChip(label: Text(_tools[i]), onPressed: _loading ? null : () => _runTool(i))]),
              ] else if (_sec == 'menu') ...[
                Row(children: [
                  Expanded(child: TextField(controller: _dishCtrl, decoration: InputDecoration(labelText: _t('डिश', 'Dish'), border: const OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  SizedBox(width: 90, child: TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: _t('दाम ₹', 'Price ₹'), border: const OutlineInputBorder()))),
                ]),
                const SizedBox(height: 8),
                FilledButton(onPressed: _saveDish, child: Text(_t('सेव करें', 'Save'))),
                if (_menu.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: _dishIdx.clamp(0, _menu.length - 1),
                    items: [for (var i = 0; i < _menu.length; i++) DropdownMenuItem(value: i, child: Text('${_menu[i]["name"]}'))],
                    onChanged: (v) { if (v != null) setState(() => _dishIdx = v); },
                  ),
                  OutlinedButton(onPressed: () => _toggleStock(_dishIdx.clamp(0, _menu.length - 1)), child: Text(_t('स्टॉक बदलें', 'Toggle Stock'))),
                ],
              ] else if (_sec == 'cfg') ...[
                TextField(controller: _keyCtrl, obscureText: true, decoration: InputDecoration(labelText: 'Gemini API Key', border: const OutlineInputBorder())),
                const SizedBox(height: 8),
                TextField(controller: _urlCtrl, decoration: InputDecoration(labelText: _t('JSON URL', 'JSON URL'), border: const OutlineInputBorder())),
                const SizedBox(height: 8),
                FilledButton.tonal(onPressed: _loading ? null : _loadJson, child: Text(_t('JSON अपडेट', 'Sync JSON'))),
              ] else ...[
                TextField(controller: _ocrCtrl, decoration: InputDecoration(labelText: 'OCR', border: const OutlineInputBorder())),
                const SizedBox(height: 8),
                TextField(controller: _ttsCtrl, decoration: InputDecoration(labelText: 'TTS', border: const OutlineInputBorder())),
                const SizedBox(height: 6),
                Text(_sttNote),
              ],
            ],
          ),
        ),
      );

  Widget _adminView() {
    final sc = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _adminPanel(),
              const SizedBox(height: 8),
              _draftBox(),
              const SizedBox(height: 10),
              ..._msgs.map((m) {
                final u = m['role'] == 'user';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    crossAxisAlignment: u ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Text(u ? _t('आप', 'You') : 'Gemini', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 3),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: u ? sc.primaryContainer.withOpacity(0.55) : sc.surfaceVariant, borderRadius: BorderRadius.circular(10), border: Border.all(color: sc.outlineVariant)),
                        child: SelectableText(m['text'] ?? '', style: const TextStyle(fontSize: 14, height: 1.45)),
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
          decoration: BoxDecoration(color: sc.surface, border: Border(top: BorderSide(color: sc.outlineVariant))),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: TextField(controller: _adminCtrl, minLines: 2, maxLines: 5, decoration: InputDecoration(hintText: _t('यहाँ पूछें...', 'Ask here...'), border: const OutlineInputBorder()))),
              const SizedBox(width: 6),
              IconButton.filledTonal(onPressed: _onMic, icon: const Icon(Icons.mic_off)),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: _loading ? null : () {
                  final t = _adminCtrl.text.trim();
                  if (t.isNotEmpty) { _adminCtrl.clear(); _ask(t, toChat: true); }
                },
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
