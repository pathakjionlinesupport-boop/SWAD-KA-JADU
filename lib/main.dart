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
  var _openSettings = false, _isHindi = true, _status = 'Default Model: $defModel', _reply = '';
  var _sttNote = 'Mic/STT: Not connected', _logoLabel = 'स्वाद का जादू (डिफ़ॉल्ट)';
  var _offerText = 'आज का विशेष ऑफ़र: ताज़ा गरमा-गरम स्वाद';

  final _keyCtrl = TextEditingController(), _chatCtrl = TextEditingController();
  final _adminCtrl = TextEditingController(), _dishCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(), _photoCtrl = TextEditingController();
  final _offerCtrl = TextEditingController(), _ocrCtrl = TextEditingController();
  final _ttsCtrl = TextEditingController(), _urlCtrl = TextEditingController();

  final _msgs = [], _drafts = [], _traceLogs = [], _undoStack = [];
  final _palettes = [
    [Color(0xFFFF6D00), Color(0xFFFFF3E0)],
    [Color(0xFF1565C0), Color(0xFFE3F2FD)],
    [Color(0xFF2E7D32), Color(0xFFE8F5E9)],
    [Color(0xFFAD1457), Color(0xFFFCE4EC)],
    [Color(0xFF4A148C), Color(0xFFF3E5F5)],
  ];
  final _menu = [
    {'name': 'शाही पनीर / Shahi Paneer', 'price': 220, 'available': true, 'photo': 'पनीर / Paneer'},
    {'name': 'मसाला डोसा / Masala Dosa', 'price': 110, 'available': true, 'photo': 'डोसा / Dosa'},
  ];
  final _tools = ['1. चैट', '2. जोड़ें', '3. दाम', '4. स्टॉक', '5. OCR', '6. TTS', '7. माइक', '8. ऑफर', '9. डिश', '10. स्लॉट'];

  String _t(String hi, String en) => _isHindi ? hi : en;

  @override
  void initState() {
    super.initState();
    _offerCtrl.text = _offerText;
    _status = _t('डिफ़ॉल्ट मॉडल: $defModel', 'Default Model: $defModel');
    _sttNote = _t('माइक/STT: जुड़ा नहीं है', 'Mic/STT: Not connected');
  }

  void _recordTrace(String tag, String info) {
    final n = DateTime.now();
    final ts = '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}:${n.second.toString().padLeft(2, '0')}';
    _traceLogs.insert(0, '[$ts] [$tag] $info');
    if (_traceLogs.length > 40) _traceLogs.removeLast();
  }

  void _saveUndo(String label) {
    _undoStack.add({
      'label': label,
      'menu': _menu.map((x) => Map<String, Object>.from(x)).toList(),
      'offer': _offerText,
      'logo': _logoLabel,
      'isHindi': _isHindi,
      'search': _useSearch,
    });
    if (_undoStack.length > 20) _undoStack.removeAt(0);
    _recordTrace('SNAP', label);
  }

  String _undoLast() {
    if (_undoStack.isEmpty) return _t('अंडू के लिए कोई बदलाव नहीं है।', 'Nothing to undo.');
    final s = Map<String, dynamic>.from(_undoStack.removeLast() as Map);
    setState(() {
      _menu..clear()..addAll(((s['menu'] as List?) ?? []).map((e) => Map<String, Object>.from(e as Map)));
      _offerText = '${s['offer'] ?? _offerText}';
      _offerCtrl.text = _offerText;
      _logoLabel = '${s['logo'] ?? _logoLabel}';
      _isHindi = s['isHindi'] == true;
      _useSearch = s['search'] == true;
      _dishIdx = _menu.isEmpty ? 0 : _dishIdx.clamp(0, _menu.length - 1);
    });
    _recordTrace('UNDO', '${s['label']}');
    return _t('अंडू पूरा: "${s['label']}" वापस बदला गया।', 'Undo done: "${s['label']}" reverted.');
  }

  String _traceSummary() => _traceLogs.isEmpty ? _t('अभी कोई ट्रेस लॉग नहीं है।', 'No trace logs yet.') : _traceLogs.take(12).join('\n');
    Widget _logoBadge(String title, Color accent) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: accent, width: 1.5)),
        child: Row(children: [
          CircleAvatar(radius: 24, backgroundColor: accent, child: const Icon(Icons.restaurant, color: Colors.white)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: accent)),
            Text(_t('स्वाद का जादू • लोगो', 'Swad Ka Jadu • Logo'), style: const TextStyle(fontSize: 12)),
          ])),
        ]),
      );

  Widget _welcomeView() => ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_t('स्वाद का जादू', 'Swad Ka Jadu'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('${_t("लोगो", "Logo")}: $_logoLabel'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(onPressed: _toggleLang, icon: const Icon(Icons.language), label: Text(_t('English', 'हिंदी'))),
            FilledButton(onPressed: () => setState(() => _screen = 1), child: Text(_t('मेन्यू', 'Menu'))),
            FilledButton.tonal(onPressed: () => setState(() => _screen = 2), child: Text(_t('एडमिन', 'Admin'))),
          ]),
        ]))),
      ]);

  Widget _customerView() => ListView(padding: const EdgeInsets.all(12), children: [
        Card(color: Theme.of(context).colorScheme.secondaryContainer, child: Padding(padding: const EdgeInsets.all(10), child: Text(_offerText))),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_t('ग्राहक मेन्यू', 'Menu'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          TextButton.icon(onPressed: _loading ? null : _loadJson, icon: const Icon(Icons.sync), label: Text(_t('अपडेट', 'Sync'))),
        ]),
        ...List.generate(_menu.length, (i) {
          final avail = _menu[i]['available'] == true;
          return Card(child: ListTile(
            leading: const Icon(Icons.fastfood),
            title: Text('${_menu[i]["name"]} — ₹${_menu[i]["price"]}'),
            subtitle: Text('${_menu[i]["photo"] ?? ""} • ${avail ? _t("चालू", "On") : _t("बंद", "Off")}'),
            trailing: TextButton(onPressed: () => _toggleStock(i), child: Text(avail ? _t('बंद करें', 'Off') : _t('चालू करें', 'On'))),
          ));
        }),
        const SizedBox(height: 8),
        TextField(controller: _chatCtrl, decoration: InputDecoration(labelText: _t('सवाल लिखें', 'Ask'), border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        FilledButton(onPressed: _loading ? null : () => _ask(_chatCtrl.text), child: Text(_t('भेजें', 'Send'))),
      ]);

  Widget _settingsScreen() {
    final safeIdx = _menu.isEmpty ? 0 : _dishIdx.clamp(0, _menu.length - 1);
    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(child: ListTile(leading: const Icon(Icons.settings), title: Text(_t('सेटिंग्स', 'Settings')), trailing: TextButton(onPressed: () => setState(() => _openSettings = false), child: Text(_t('वापस', 'Back'))))),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_t('आइटम कंट्रोल', 'Item Controls'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(controller: _dishCtrl, decoration: InputDecoration(labelText: _t('आइटम नाम', 'Item Name'), border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: _t('दाम ₹', 'Price ₹'), border: const OutlineInputBorder()))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: _photoCtrl, decoration: InputDecoration(labelText: _t('फोटो/टैग', 'Photo/Tag'), border: const OutlineInputBorder()))),
        ]),
        const SizedBox(height: 8),
        FilledButton(onPressed: _saveDish, child: Text(_t('जोड़ें / सेव करें', 'Add / Save'))),
        if (_menu.isNotEmpty) ...[
          const Divider(height: 16),
          DropdownButtonFormField<int>(value: safeIdx, items: [for (var i = 0; i < _menu.length; i++) DropdownMenuItem(value: i, child: Text('${_menu[i]["name"]} (₹${_menu[i]["price"]})'))], onChanged: (v) { if (v != null) setState(() => _dishIdx = v); }),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            FilledButton.tonal(onPressed: _updateSelectedDish, child: Text(_t('अपडेट', 'Update'))),
            OutlinedButton(onPressed: () => _toggleStock(safeIdx), child: Text(_menu[safeIdx]['available'] == true ? _t('बंद करें', 'Off') : _t('चालू करें', 'On'))),
            TextButton(onPressed: () => _deleteDish(safeIdx), child: Text(_t('हटाएं', 'Delete'))),
          ]),
        ],
      ]))),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(controller: _offerCtrl, decoration: InputDecoration(labelText: _t('ऑफ़र संदेश', 'Offer'), border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        FilledButton.tonal(onPressed: _saveOffer, child: Text(_t('ऑफ़र सेव', 'Save Offer'))),
        const Divider(height: 16),
        DropdownButtonFormField<int>(value: _slot, items: [for (var i = 0; i < 5; i++) DropdownMenuItem(value: i, child: Text('Slot #${i + 1}: ${_slots[i]}'))], onChanged: (v) { if (v != null) setState(() => _slot = v); }),
        const SizedBox(height: 8),
        TextField(controller: _keyCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Gemini API Key', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: _urlCtrl, decoration: InputDecoration(labelText: _t('JSON URL', 'JSON URL'), border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        FilledButton.tonal(onPressed: _loading ? null : _loadJson, child: Text(_t('JSON सिंक', 'Sync JSON'))),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(_t('लाइव सर्च', 'Live Search')), value: _useSearch, onChanged: (v) => setState(() => _useSearch = v)),
        TextField(controller: _ocrCtrl, decoration: const InputDecoration(labelText: 'OCR', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: _ttsCtrl, decoration: const InputDecoration(labelText: 'TTS', border: OutlineInputBorder())),
        const SizedBox(height: 6),
        Text(_sttNote),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [for (var i = 0; i < _tools.length; i++) ActionChip(label: Text(_tools[i]), onPressed: _loading ? null : () => _runTool(i))]),
        const Divider(height: 16),
        Wrap(spacing: 8, children: [
          OutlinedButton.icon(onPressed: () { final m = _undoLast(); setState(() => _status = m); }, icon: const Icon(Icons.undo), label: Text(_t('अंडू', 'Undo'))),
          OutlinedButton.icon(onPressed: () { final tr = _traceSummary(); setState(() { _reply = tr; _status = _t('ट्रेस तैयार', 'Trace ready'); }); }, icon: const Icon(Icons.history), label: Text(_t('ट्रेस', 'Trace'))),
          OutlinedButton.icon(onPressed: () { final m = _trySmartChatEngine('चैट साफ़') ?? ''; setState(() => _status = m); }, icon: const Icon(Icons.delete_sweep), label: Text(_t('चैट साफ़', 'Clear'))),
        ]),
      ]))),
    ]);
  }

  Widget _draftBox() => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${_t("ड्राफ्ट बॉक्स (271903)", "Draft Box (271903)")} • ${_drafts.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ...List.generate(_drafts.length, (i) {
          final d = _drafts[i], p = _palettes[(d['pal'] as int) % _palettes.length];
          return Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: p[1], borderRadius: BorderRadius.circular(10), border: Border.all(color: p[0], width: 1.5)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${d["type"]} — ${d["cmd"]} [${d["state"]}]', style: TextStyle(fontWeight: FontWeight.bold, color: p[0])),
              Text(d['style'] ?? '', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              _logoBadge('${d["cmd"] ?? ""}', p[0]),
              const SizedBox(height: 6),
              SelectableText(d['body'] ?? '', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                FilledButton(onPressed: _loading ? null : () => _acceptDraft(i), child: Text(_t('एक्सेप्ट', 'Accept'))),
                OutlinedButton(onPressed: _loading ? null : () => _rejectDraft(i), child: Text(_t('रिजेक्ट', 'Reject'))),
                FilledButton.tonal(onPressed: _loading ? null : () => _anotherDraft(i), child: Text(_t('अनदर ऑप्शन', 'Another Option'))),
              ]),
              Row(children: [
                Expanded(child: Text(d['tip'] ?? '', style: const TextStyle(fontSize: 12))),
                TextButton(onPressed: _loading ? null : () => _applyTip(i), child: Text(_t('अप्लाई', 'Apply'))),
              ]),
            ]),
          );
        }),
      ])));

  Widget _adminView() {
    if (_openSettings) return _settingsScreen();
    final sc = Theme.of(context).colorScheme;
    return Column(children: [
      Expanded(child: ListView(padding: const EdgeInsets.all(12), children: [
        _draftBox(),
        const SizedBox(height: 10),
        ..._msgs.map((m) {
          final u = m['role'] == 'user';
          return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(crossAxisAlignment: u ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
            Text(u ? _t('आप', 'You') : 'Gemini', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            Container(width: double.infinity, margin: const EdgeInsets.only(top: 3), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: u ? sc.primaryContainer.withOpacity(0.55) : sc.surfaceVariant, borderRadius: BorderRadius.circular(10), border: Border.all(color: sc.outlineVariant)), child: SelectableText(m['text'] ?? '')),
          ]));
        }),
      ])),
      Container(padding: const EdgeInsets.fromLTRB(12, 8, 12, 10), decoration: BoxDecoration(color: sc.surface, border: Border(top: BorderSide(color: sc.outlineVariant))), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: TextField(controller: _adminCtrl, minLines: 2, maxLines: 5, decoration: InputDecoration(hintText: _t('यहाँ पूछें...', 'Ask here...'), border: const OutlineInputBorder()))),
        const SizedBox(width: 6),
        IconButton.filledTonal(onPressed: _onMic, icon: const Icon(Icons.mic_off)),
        const SizedBox(width: 6),
        FilledButton(onPressed: _loading ? null : () { final t = _adminCtrl.text.trim(); if (t.isNotEmpty) { _adminCtrl.clear(); _ask(t, toChat: true); } }, child: Text(_t('भेजें', 'Send'))),
      ])),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final body = _screen == 0 ? _welcomeView() : (_screen == 1 ? _customerView() : _adminView());
    return MaterialApp(
      title: 'स्वाद का जादू',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.orange),
      home: Scaffold(
        appBar: AppBar(title: Text(_t('स्वाद का जादू', 'Swad Ka Jadu')), actions: [
          if (_screen == 2) IconButton(onPressed: () => setState(() => _openSettings = !_openSettings), icon: const Icon(Icons.settings)),
          TextButton.icon(onPressed: _toggleLang, icon: const Icon(Icons.translate), label: Text(_isHindi ? 'EN' : 'हिं')),
        ]),
        body: Column(children: [
          Expanded(child: body),
          Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), color: Colors.black12, child: Text(_reply.isNotEmpty ? '$_status | $_reply' : _status, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
        ]),
        bottomNavigationBar: NavigationBar(selectedIndex: _screen, onDestinationSelected: (i) => setState(() { _screen = i; if (i != 2) _openSettings = false; }), destinations: [
          NavigationDestination(icon: const Icon(Icons.home), label: _t('वेलकम', 'Welcome')),
          NavigationDestination(icon: const Icon(Icons.restaurant_menu), label: _t('मेन्यू', 'Menu')),
          NavigationDestination(icon: const Icon(Icons.admin_panel_settings), label: _t('एडमिन', 'Admin')),
        ]),
      ),
    );
  }
}
