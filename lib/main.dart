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
  var _sttNote = 'Mic/STT: Not connected', _logoLabel = 'स्वाद का जादू';
  var _offerText = 'आज का विशेष ऑफ़र: ताज़ा गरमा-गरम स्वाद';
  var _slogan = 'पारंपरिक स्वाद, शाही अंदाज़ में', _welcomeBtn = 'शुरू करें';
  var _loginHeader = 'स्वागत है!', _loginBtn = 'लॉगइन करें / साइन अप';
  var _searchHint = 'अपनी पसंद का खाना खोजें', _searchQuery = '', _selectedCat = 'सभी';
  var _deliveryFee = 40, _discountAmt = 0, _addressText = '';
  var _paymentMode = 'UPI', _checkoutBtn = 'ऑर्डर प्लेस करें', _lastReceipt = '';

  final _keyCtrl = TextEditingController(), _chatCtrl = TextEditingController();
  final _adminCtrl = TextEditingController(), _dishCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(), _photoCtrl = TextEditingController();
  final _offerCtrl = TextEditingController(), _ocrCtrl = TextEditingController();
  final _ttsCtrl = TextEditingController(), _urlCtrl = TextEditingController();
  final _userIdCtrl = TextEditingController(), _passCtrl = TextEditingController();
  final _addrCtrl = TextEditingController(), _searchCtrl = TextEditingController();

  final _msgs = [], _drafts = [], _traceLogs = [], _undoStack = [], _permHistory = [], _cart = [];
  final _categories = ['सभी', 'शाही थाली', 'स्टार्टर्स', 'मुख्य भोजन', 'मिठाइयां'];
  final _palettes = [
    [Color(0xFFFF6D00), Color(0xFFFFF3E0)], [Color(0xFF1565C0), Color(0xFFE3F2FD)],
    [Color(0xFF2E7D32), Color(0xFFE8F5E9)], [Color(0xFFAD1457), Color(0xFFFCE4EC)],
    [Color(0xFF4A148C), Color(0xFFF3E5F5)],
  ];
  final _menu = [
    {'name': 'शाही पनीर / Shahi Paneer', 'price': 220, 'available': true, 'photo': 'पनीर / Paneer', 'cat': 'मुख्य भोजन'},
    {'name': 'मसाला डोसा / Masala Dosa', 'price': 110, 'available': true, 'photo': 'डोसा / Dosa', 'cat': 'स्टार्टर्स'},
    {'name': 'शाही थाली / Shahi Thali', 'price': 290, 'available': true, 'photo': 'थाली / Thali', 'cat': 'शाही थाली'},
    {'name': 'गुलाब जामुन / Gulab Jamun', 'price': 80, 'available': true, 'photo': 'मिठाई / Sweet', 'cat': 'मिठाइयां'},
  ];
  final _tools = ['1. चैट', '2. जोड़ें', '3. दाम', '4. स्टॉक', '5. OCR', '6. TTS', '7. माइक', '8. ऑफर', '9. डिश', '10. स्लॉट'];

  String _t(String hi, String en) => _isHindi ? hi : en;
  File _keyFile() => File('${Directory.systemTemp.path}/swad_api_key.txt');

  Future<void> _saveApiKeyLocal(String val) async {
    final k = val.trim();
    try {
      final f = _keyFile();
      if (k.isEmpty) { if (await f.exists()) await f.delete(); }
      else { await f.writeAsString(k, flush: true); }
    } catch (_) {}
  }

  Future<void> _loadSavedApiKey() async {
    try {
      final f = _keyFile();
      if (await f.exists()) {
        final saved = (await f.readAsString()).trim();
        if (saved.isNotEmpty && mounted) setState(() => _keyCtrl.text = saved);
      }
    } catch (_) {}
  }
    @override
  void initState() {
    super.initState();
    _offerCtrl.text = _offerText; _addrCtrl.text = _addressText;
    _status = _t('डिफ़ॉल्ट मॉडल: $defModel', 'Default Model: $defModel');
    _sttNote = _t('माइक/STT: जुड़ा नहीं है', 'Mic/STT: Not connected');
    _keyCtrl.addListener(() => _saveApiKeyLocal(_keyCtrl.text));
    _loadSavedApiKey();
  }

  String _nowTs() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}:${n.second.toString().padLeft(2, '0')}';
  }

  void _savePermLog(String entry) {
    _permHistory.insert(0, '[${_nowTs()}] $entry');
    if (_permHistory.length > 100) _permHistory.removeLast();
  }

  void _clearPermHistory() => setState(() {
        _permHistory.clear();
        _status = _t('परमानेंट हिस्ट्री डिलीट की गई।', 'Permanent history deleted.');
      });

  void _recordTrace(String tag, String info) {
    _traceLogs.insert(0, '[${_nowTs()}] [$tag] $info');
    if (_traceLogs.length > 50) _traceLogs.removeLast();
  }

  void _saveUndo(String label) {
    _undoStack.add({
      'label': label, 'menu': _menu.map((x) => Map<String, Object>.from(x)).toList(),
      'cart': _cart.map((x) => Map<String, dynamic>.from(x as Map)).toList(),
      'offer': _offerText, 'logo': _logoLabel, 'slogan': _slogan, 'welcomeBtn': _welcomeBtn,
      'loginHeader': _loginHeader, 'loginBtn': _loginBtn, 'searchHint': _searchHint,
      'deliveryFee': _deliveryFee, 'discountAmt': _discountAmt, 'addressText': _addressText,
      'paymentMode': _paymentMode, 'checkoutBtn': _checkoutBtn, 'isHindi': _isHindi, 'search': _useSearch,
    });
    if (_undoStack.length > 25) _undoStack.removeAt(0);
    _recordTrace('SNAP', label);
  }

  String _undoLast() {
    if (_undoStack.isEmpty) return _t('अंडू के लिए कोई बदलाव नहीं है।', 'Nothing to undo.');
    final s = Map<String, dynamic>.from(_undoStack.removeLast() as Map);
    setState(() {
      _menu..clear()..addAll(((s['menu'] as List?) ?? []).map((e) => Map<String, Object>.from(e as Map)));
      _cart..clear()..addAll(((s['cart'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)));
      _offerText = '${s['offer'] ?? _offerText}'; _offerCtrl.text = _offerText;
      _logoLabel = '${s['logo'] ?? _logoLabel}'; _slogan = '${s['slogan'] ?? _slogan}';
      _welcomeBtn = '${s['welcomeBtn'] ?? _welcomeBtn}'; _loginHeader = '${s['loginHeader'] ?? _loginHeader}';
      _loginBtn = '${s['loginBtn'] ?? _loginBtn}'; _searchHint = '${s['searchHint'] ?? _searchHint}';
      _deliveryFee = (s['deliveryFee'] as int?) ?? _deliveryFee; _discountAmt = (s['discountAmt'] as int?) ?? _discountAmt;
      _addressText = '${s['addressText'] ?? _addressText}'; _addrCtrl.text = _addressText;
      _paymentMode = '${s['paymentMode'] ?? _paymentMode}'; _checkoutBtn = '${s['checkoutBtn'] ?? _checkoutBtn}';
      _isHindi = s['isHindi'] == true; _useSearch = s['search'] == true;
      _dishIdx = _menu.isEmpty ? 0 : _dishIdx.clamp(0, _menu.length - 1);
    });
    _recordTrace('UNDO', '${s['label']}');
    _savePermLog('UNDO: ${s['label']}');
    return _t('अंडू पूरा: "${s['label']}" वापस बदला गया।', 'Undo done: "${s['label']}" reverted.');
  }

  String _traceSummary() => _traceLogs.isEmpty ? _t('अभी कोई ट्रेस लॉग नहीं है।', 'No trace logs yet.') : _traceLogs.take(12).join('\n');

  void _toggleLang() => setState(() {
        _isHindi = !_isHindi;
        _status = _t('भाषा: हिंदी | ${_slots[_slot]}', 'Language: English | ${_slots[_slot]}');
      });

  void _onMic() => setState(() {
        _sttNote = _t('माइक/STT जुड़ा नहीं है — टेक्स्ट लिखें।', 'Mic/STT not connected — type text.');
        _status = _sttNote;
      });

  String _cleanText(String s) => s.replaceAll(RegExp(r'```[\s\S]*?```'), ' ').replaceAll(RegExp(r'[*_`#<>]+'), '').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    String _draftTitle(String raw) {
    final c = raw.replaceAll(draftId, '').replaceAll(RegExp(r'\b(का|की|के|नया|बनाएं|बनाओ|करें|करो|और|logo|create|make)\b', caseSensitive: false), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return c.isEmpty ? 'स्वाद का जादू' : c;
  }

  String _draftType(String c) {
    final l = c.toLowerCase();
    if (l.contains('बैनर') || l.contains('banner')) return 'BANNER';
    if (l.contains('खाने') || l.contains('food') || l.contains('डिश')) return 'FOOD_PHOTO';
    if (l.contains('फोटो') || l.contains('photo')) return 'PHOTO';
    return 'LOGO';
  }

  String _styleInfo(int v, int p) {
    final s = [
      _t('रंग: केसरिया-स्वर्ण | सर्कल | सेंटर', 'Colors: Saffron-Gold | Circle | Center'),
      _t('रंग: नीला-सिल्वर | शील्ड | वर्टिकल', 'Colors: Blue-Silver | Shield | Vertical'),
      _t('रंग: हरा-क्रीम | फ्रेम | ग्रिड', 'Colors: Green-Cream | Frame | Grid'),
      _t('रंग: गुलाबी-रोज़ | रिबन | हेडर', 'Colors: Rose-Blush | Ribbon | Header'),
      _t('रंग: बैंगनी-लैवेंडर | स्टार | स्प्लिट', 'Colors: Plum-Lavender | Star | Split'),
    ];
    return '${_t("विकल्प", "Option")} #$v • ${s[p % s.length]}';
  }

  String _tipInfo(String type) => type == 'LOGO' ? _t('सुझाव: लोगो आइकॉन व नाम स्पष्ट रखें।', 'Tip: Keep logo clear.') : _t('सुझाव: मुख्य संदेश साफ रखें।', 'Tip: Keep message clear.');

  String _apiErr(int code) => code == 429
      ? _t('लिमिट (HTTP 429): कुछ देर रुकें या स्लॉट बदलें।', 'Rate limit (HTTP 429): wait or switch slot.')
      : _t('त्रुटि: HTTP $code', 'Error: HTTP $code');

  void _addToCart(Map<String, Object> item) {
    _saveUndo('Cart + ${item["name"]}');
    setState(() {
      final idx = _cart.indexWhere((c) => (c as Map)['name'] == item['name']);
      if (idx >= 0) { final m = _cart[idx] as Map; m['qty'] = ((m['qty'] as int?) ?? 1) + 1; }
      else { _cart.add({'name': item['name'], 'price': item['price'], 'qty': 1}); }
      _status = _t('कार्ट में जुड़ा: ${item["name"]}', 'Added to cart: ${item["name"]}');
    });
    _recordTrace('CART_ADD', '${item["name"]}');
    _savePermLog('CART + ${item["name"]}');
  }

  void _changeCartQty(int i, int delta) {
    if (i < 0 || i >= _cart.length) return;
    _saveUndo('Cart Qty');
    setState(() {
      final m = _cart[i] as Map, next = ((m['qty'] as int?) ?? 1) + delta;
      if (next <= 0) _cart.removeAt(i); else m['qty'] = next;
    });
    _savePermLog('CART QTY $delta');
  }

  void _placeOrder() {
    final sub = _cart.fold<int>(0, (sum, x) { final m = x as Map; return sum + (((m['price'] as int?) ?? 0) * ((m['qty'] as int?) ?? 1)); });
    final total = (_cart.isEmpty ? 0 : sub + _deliveryFee - _discountAmt).clamp(0, 999999);
    final addr = _addressText.trim().isEmpty ? _t('पता दर्ज नहीं किया गया', 'No address entered') : _addressText.trim();
    _saveUndo('Order');
    setState(() {
      _lastReceipt = '${_t("ऑर्डर कन्फ़र्म", "Order Confirmed")} • $_paymentMode • ₹$total\n${_t("पता", "Address")}: $addr';
      _cart.clear();
      _status = _t('ऑर्डर प्लेस हुआ ($_paymentMode)', 'Order placed ($_paymentMode)');
    });
    _savePermLog('ORDER: $_paymentMode ₹$total');
  }
    String? _trySmartChatEngine(String input) {
    final t = input.trim(), l = t.toLowerCase();
    if (l == 'अंडू' || l == 'undo') return _undoLast();
    if (l == 'ट्रेस' || l == 'trace') return _traceSummary();
    if (l == 'की डिलीट' || l == 'delete key') { setState(() => _keyCtrl.clear()); _saveApiKeyLocal(''); _savePermLog('API KEY DELETED'); return _t('सेव्ड API Key हटा दी गई।', 'Saved API Key deleted.'); }
    if (l.startsWith('एपीआई की:') || l.startsWith('api key:')) {
      final kv = t.split(':').skip(1).join(':').trim();
      if (kv.isNotEmpty) { setState(() => _keyCtrl.text = kv); _saveApiKeyLocal(kv); _savePermLog('API KEY SAVED'); return _t('API Key सेव हो गई — अब बार-बार डालने की ज़रूरत नहीं।', 'API Key saved permanently.'); }
    }
    if (l == 'चैट साफ़' || l == 'चैट साफ' || l == 'clear chat') { setState(() { _msgs.clear(); _reply = ''; }); _recordTrace('CHAT', 'Cleared'); _savePermLog('CHAT CLEARED (Perm kept)'); return _t('चैट साफ़ हुई (परमानेंट हिस्ट्री सुरक्षित है)।', 'Chat cleared (permanent history kept).'); }
    if (l.contains('वेलकम') || l == 'welcome') { setState(() { _screen = 0; _openSettings = false; }); _savePermLog('CMD: Welcome'); return _t('वेलकम स्क्रीन खोली गई।', 'Opened Welcome screen.'); }
    if (l.contains('लॉगइन') || l == 'login') { setState(() { _screen = 1; _openSettings = false; }); _savePermLog('CMD: Login'); return _t('लॉगइन स्क्रीन खोली गई।', 'Opened Login screen.'); }
    if (l == 'मुख्य मेनू' || l == 'मेनू' || l == 'मेन्यू' || l == 'menu' || l == 'home') { setState(() { _screen = 2; _searchQuery = ''; _searchCtrl.clear(); _openSettings = false; }); _savePermLog('CMD: Menu'); return _t('मुख्य मेनू खोला गया।', 'Opened Main Menu.'); }
    if (l.contains('कार्ट') || l == 'cart') { setState(() { _screen = 3; _openSettings = false; }); _savePermLog('CMD: Cart'); return _t('कार्ट स्क्रीन खोली गई।', 'Opened Cart screen.'); }
    if (l.contains('पता') || l.contains('पेमेंट') || l.contains('address') || l.contains('payment')) { setState(() { _screen = 4; _openSettings = false; }); _savePermLog('CMD: Address/Pay'); return _t('पता और पेमेंट स्क्रीन खोली गई।', 'Opened Address & Payment screen.'); }
    if (l.contains('एडमिन') || l == 'admin') { setState(() { _screen = 5; _openSettings = false; }); _savePermLog('CMD: Admin'); return _t('एडमिन स्क्रीन खोली गई।', 'Opened Admin screen.'); }
    if (l.startsWith('स्लोगन:') || l.startsWith('slogan:')) { final v = t.split(':').skip(1).join(':').trim(); if (v.isNotEmpty) { _saveUndo('Slogan'); setState(() => _slogan = v); _savePermLog('SLOGAN: $v'); return _t('स्लोगन बदला गया: $v', 'Slogan updated: $v'); } }
    if (l.startsWith('वेलकम बटन:') || l.startsWith('लॉगइन हेडर:') || l.startsWith('पेमेंट:')) {
      final parts = t.split(':'), k = parts.first.trim().toLowerCase(), v = parts.skip(1).join(':').trim();
      if (v.isNotEmpty) { _saveUndo('Screen Text'); setState(() { if (k.contains('वेलकम')) _welcomeBtn = v; else if (k.contains('लॉगइन')) _loginHeader = v; else if (k.contains('पेमेंट')) _paymentMode = v; }); _savePermLog('EDIT $k: $v'); return _t('अपडेट हुआ: $v', 'Updated: $v'); }
    }
    if (l.startsWith('डिलीट पता') || l == 'कार्ट खाली करो' || l == 'clear cart') { _saveUndo('Clear/Delete'); setState(() { if (l.startsWith('डिलीट पता')) { _addressText = ''; _addrCtrl.clear(); } else _cart.clear(); }); _savePermLog('DEL: $t'); return _t('कार्रवाई पूरी हुई।', 'Action completed.'); }
    if (l.startsWith('कार्ट में डालें:') || l.startsWith('add to cart:')) {
      final namePart = t.split(':').skip(1).join(':').trim().toLowerCase();
      final hit = _menu.firstWhere((m) => '${m["name"]}'.toLowerCase().contains(namePart), orElse: () => {});
      if (hit.isNotEmpty) { _addToCart(hit); return _t('${hit["name"]} कार्ट में डाला गया।', '${hit["name"]} added to cart.'); }
    }
    final feeM = RegExp(r'^(?:डिलीवरी|छूट|delivery|discount)\s*[:\-]?\s*(\d+)$', caseSensitive: false).firstMatch(t);
    if (feeM != null) { final val = int.tryParse(feeM.group(1)!) ?? 0; _saveUndo('Billing'); setState(() { if (l.contains('छूट') || l.contains('discount')) _discountAmt = val; else _deliveryFee = val; }); _savePermLog('BILL: $t'); return _t('बिल अपडेट: ₹$val', 'Billing updated: ₹$val'); }
    if (l == 'हिंदी करो' || l == 'hindi') { _saveUndo('Language HI'); setState(() => _isHindi = true); _savePermLog('LANG: HI'); return 'भाषा हिंदी कर दी गई है।'; }
    if (l == 'english' || l == 'अंग्रेजी करो') { _saveUndo('Language EN'); setState(() => _isHindi = false); _savePermLog('LANG: EN'); return 'Language set to English.'; }
    if (l == 'सर्च चालू' || l == 'search on') { _saveUndo('Search ON'); setState(() => _useSearch = true); _savePermLog('SEARCH: ON'); return _t('लाइव सर्च चालू किया गया।', 'Live search on.'); }
    if (l == 'सर्च बंद' || l == 'search off') { _saveUndo('Search OFF'); setState(() => _useSearch = false); _savePermLog('SEARCH: OFF'); return _t('लाइव सर्च बंद किया गया।', 'Live search off.'); }
    if (l.startsWith('ऑफ़र:') || l.startsWith('ऑफर:') || l.startsWith('offer:')) { final v = t.split(':').skip(1).join(':').trim(); if (v.isNotEmpty) { _saveUndo('Offer'); setState(() { _offerText = v; _offerCtrl.text = v; }); _savePermLog('OFFER: $v'); return _t('ऑफ़र अपडेट हुआ: $v', 'Offer updated: $v'); } }
    if (l == 'सब चालू करो' || l == 'all on') { _saveUndo('All ON'); setState(() { for (final x in _menu) x['available'] = true; }); _savePermLog('ALL ON'); return _t('सभी आइटम चालू किए गए।', 'All items on.'); }
    if (l == 'सब बंद करो' || l == 'all off') { _saveUndo('All OFF'); setState(() { for (final x in _menu) x['available'] = false; }); _savePermLog('ALL OFF'); return _t('सभी आइटम बंद किए गए।', 'All items off.'); }
    final addM = RegExp(r'^(?:नई\s*डिश|जोड़ो|add\s*dish)\s*[:\-]?\s*(.+?)\s+(\d+)$', caseSensitive: false).firstMatch(t);
    if (addM != null) {
      final name = addM.group(1)!.trim(), pr = int.tryParse(addM.group(2)!) ?? 0;
      if (name.isNotEmpty && pr > 0) {
        _saveUndo('Add $name');
        setState(() { _menu.add({'name': name, 'price': pr, 'available': true, 'photo': name, 'cat': 'मुख्य भोजन'}); _dishIdx = _menu.length - 1; _searchQuery = ''; _searchCtrl.clear(); _selectedCat = 'सभी'; });
        _savePermLog('ADD: $name ₹$pr');
        return _t('नई डिश जुड़ी: $name (₹$pr)', 'Added: $name (₹$pr)');
      }
    }
    final delM = RegExp(r'^(?:हटाओ|डिलीट|delete|remove)\s*[:\-]?\s*(.+)$', caseSensitive: false).firstMatch(t);
    if (delM != null) {
      final target = delM.group(1)!.trim().toLowerCase(), idx = _menu.indexWhere((x) => '${x["name"]}'.toLowerCase().contains(target));
      if (idx >= 0) { final rem = '${_menu[idx]["name"]}'; _saveUndo('Delete $rem'); setState(() { _menu.removeAt(idx); _dishIdx = _menu.isEmpty ? 0 : _dishIdx.clamp(0, _menu.length - 1); }); _savePermLog('DEL: $rem'); return _t('$rem हटाया गया।', '$rem removed.'); }
    }
    final stM = RegExp(r'^(.+?)\s+(बंद\s*करो|चालू\s*करो|off|on)$', caseSensitive: false).firstMatch(t);
    if (stM != null) {
      final target = stM.group(1)!.trim().toLowerCase(), act = stM.group(2)!.toLowerCase(), idx = _menu.indexWhere((x) => '${x["name"]}'.toLowerCase().contains(target));
      if (idx >= 0) { final on = act.contains('चालू') || act == 'on'; _saveUndo('Stock ${_menu[idx]["name"]}'); setState(() => _menu[idx]['available'] = on); _savePermLog('STOCK: ${_menu[idx]["name"]} -> $on'); return _t('${_menu[idx]["name"]} ${on ? "चालू" : "बंद"} हुआ।', '${_menu[idx]["name"]} ${on ? "ON" : "OFF"}.'); }
    }
    final pctM = RegExp(r'^(?:दाम|रेट|price)\s*(\d+)\s*%\s*(बढ़ाओ|घटाओ|increase|decrease)$', caseSensitive: false).firstMatch(t);
    if (pctM != null && _menu.isNotEmpty) {
      final pct = int.tryParse(pctM.group(1)!) ?? 0, up = pctM.group(2)!.toLowerCase().contains('बढ़ा') || pctM.group(2)!.toLowerCase().contains('inc');
      if (pct > 0) {
        _saveUndo('Bulk $pct%');
        setState(() { for (final x in _menu) { final cur = (x['price'] as int?) ?? 0, nxt = up ? (cur * (100 + pct) / 100).round() : (cur * (100 - pct) / 100).round(); x['price'] = nxt < 1 ? 1 : nxt; } });
        _savePermLog('BULK: $pct% up=$up');
        return _t('सभी दाम $pct% ${up ? "बढ़ाए" : "घटाए"} गए।', 'All prices ${up ? "increased" : "decreased"} by $pct%.');
      }
    }
    final prM = RegExp(r'^(.+?)\s+(\d+)\s*(?:करो|रुपये|rupees|price)?$', caseSensitive: false).firstMatch(t);
    if (prM != null) {
      final target = prM.group(1)!.trim().toLowerCase(), pr = int.tryParse(prM.group(2)!) ?? 0, idx = _menu.indexWhere((x) => '${x["name"]}'.toLowerCase().contains(target));
      if (pr > 0 && idx >= 0) { _saveUndo('Price ${_menu[idx]["name"]}'); setState(() => _menu[idx]['price'] = pr); _savePermLog('PRICE: ${_menu[idx]["name"]} -> ₹$pr'); return _t('${_menu[idx]["name"]} का दाम ₹$pr हुआ।', '${_menu[idx]["name"]} set to ₹$pr.'); }
    }
    return null;
    }
    String _recentChatContext() {
    if (_msgs.isEmpty) return '';
    final s = _msgs.length > 6 ? _msgs.length - 6 : 0;
    return _msgs.sublist(s).map((x) => '${(x as Map)["role"] == "user" ? "User" : "Assistant"}: ${x["text"]}').join('\n');
  }

  Future<String> _makeDraftBody(String cmd, String type, String st) async {
    final title = _draftTitle(cmd), key = _keyCtrl.text.trim(), m = _slots[_slot];
    final fb = _t('लोगो: $title\nशैली: $st\nडिज़ाइन तैयार है।', 'Logo: $title\nStyle: $st\nDesign ready.');
    if (key.isEmpty) return fb;
    try {
      final cli = HttpClient(), req = await cli.postUrl(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$key'));
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      req.add(utf8.encode(jsonEncode({'contents': [{'parts': [{'text': 'Short clean plain text (max 2 lines, no code/markdown) for $type "$title" ($st). ${_isHindi ? "Hindi" : "English"}.'}]}]})));
      final res = await req.close(), body = await utf8.decodeStream(res);
      cli.close();
      if (res.statusCode == 200) {
        final d = jsonDecode(body) as Map<String, dynamic>, parts = (((d['candidates'] as List).first as Map)['content'] as Map)['parts'] as List;
        final txt = _cleanText(parts.map((p) => (p as Map)['text'] ?? '').join('\n'));
        if (txt.isNotEmpty) return txt;
      } else if (res.statusCode == 429) return '$fb (${_t("लिमिट के कारण डिफ़ॉल्ट टेक्स्ट", "Default text due to limit")})';
    } catch (_) {}
    return fb;
  }

  Future<void> _runDraftCommands(String raw) async {
    final items = raw.split(RegExp(r'[\n;,]+')).map((e) => e.trim()).where((e) => e.contains(draftId)).toList();
    if (items.isEmpty) return;
    _saveUndo('Draft 271903');
    setState(() { _loading = true; _status = _t('ड्राफ्ट बन रहा है...', 'Creating draft...'); });
    for (final line in items) {
      final title = _draftTitle(line), type = _draftType(line), p = _varNo % _palettes.length, st = _styleInfo(_varNo, p);
      final body = await _makeDraftBody(title, type, st);
      _drafts.insert(0, {'cmd': title, 'type': type, 'body': body, 'style': st, 'tip': _tipInfo(type), 'state': 'PENDING', 'var': _varNo, 'pal': p});
      _savePermLog('DRAFT CREATED: $title');
      _varNo++;
    }
    setState(() { _loading = false; _status = _t('ड्राफ्ट सेव हुआ।', 'Draft saved.'); });
  }

  void _acceptDraft(int i) {
    _saveUndo('Accept Draft');
    final d = _drafts[i] as Map;
    setState(() { d['state'] = 'ACCEPTED'; if (d['type'] == 'LOGO') _logoLabel = '${d["cmd"]}'; _status = _t('एक्सेप्ट हुआ।', 'Accepted.'); });
    _savePermLog('DRAFT ACCEPTED: ${d["cmd"]}');
  }

  void _rejectDraft(int i) {
    _saveUndo('Reject Draft');
    final d = _drafts[i] as Map;
    setState(() { d['state'] = 'REJECTED'; _status = _t('रिजेक्ट हुआ।', 'Rejected.'); });
    _savePermLog('DRAFT REJECTED: ${d["cmd"]}');
  }

  Future<void> _anotherDraft(int i) async {
    final d = _drafts[i] as Map, nv = (d['var'] as int) + 1, np = ((d['pal'] as int) + 1) % _palettes.length, st = _styleInfo(nv, np);
    setState(() { _loading = true; _status = _t('विकल्प #$nv...', 'Option #$nv...'); });
    final body = await _makeDraftBody(d['cmd'], d['type'], st);
    setState(() {
      d..['var'] = nv..['pal'] = np..['style'] = st..['body'] = body..['tip'] = _tipInfo(d['type'])..['state'] = 'PENDING';
      _loading = false;
      _status = _t('विकल्प #$nv सेव हुआ।', 'Option #$nv saved.');
    });
    _savePermLog('ANOTHER OPTION #$nv: ${d["cmd"]}');
  }

  void _applyTip(int i) {
    _saveUndo('Apply Tip');
    final d = _drafts[i] as Map;
    setState(() { d['body'] = '${d["body"]}\n${d["tip"]}'; d['state'] = 'TIP_APPLIED'; _status = _t('सुझाव अप्लाई हुआ।', 'Applied.'); });
    _savePermLog('TIP APPLIED: ${d["cmd"]}');
  }

  void _saveDish() {
    final name = _dishCtrl.text.trim(), pr = int.tryParse(_priceCtrl.text.trim()) ?? 0, ph = _photoCtrl.text.trim().isEmpty ? name : _photoCtrl.text.trim();
    if (name.isEmpty || pr <= 0) { setState(() => _status = _t('नाम व सही दाम डालें।', 'Enter name & valid price.')); return; }
    _saveUndo('Save $name');
    setState(() {
      final i = _menu.indexWhere((m) => m['name'] == name);
      if (i >= 0) { _menu[i]['price'] = pr; _menu[i]['photo'] = ph; _dishIdx = i; }
      else { _menu.add({'name': name, 'price': pr, 'available': true, 'photo': ph, 'cat': 'मुख्य भोजन'}); _dishIdx = _menu.length - 1; }
      _dishCtrl.clear(); _priceCtrl.clear(); _photoCtrl.clear();
      _searchQuery = ''; _searchCtrl.clear(); _selectedCat = 'सभी';
      _status = _t('$name — ₹$pr सेव', '$name — ₹$pr saved');
    });
  }

  void _updateSelectedDish() {
    if (_menu.isEmpty) return;
    final idx = _dishIdx.clamp(0, _menu.length - 1), pr = int.tryParse(_priceCtrl.text.trim()) ?? (_menu[idx]['price'] as int), ph = _photoCtrl.text.trim();
    _saveUndo('Update ${_menu[idx]["name"]}');
    setState(() {
      if (pr > 0) _menu[idx]['price'] = pr;
      if (ph.isNotEmpty) _menu[idx]['photo'] = ph;
      _priceCtrl.clear(); _photoCtrl.clear();
      _status = _t('${_menu[idx]["name"]} अपडेट', '${_menu[idx]["name"]} updated');
    });
  }

  void _deleteDish(int i) {
    if (i < 0 || i >= _menu.length) return;
    final r = _menu[i]['name'];
    _saveUndo('Delete $r');
    setState(() { _menu.removeAt(i); _dishIdx = _menu.isEmpty ? 0 : _dishIdx.clamp(0, _menu.length - 1); _status = _t('$r हटाया गया', '$r deleted'); });
  }

  void _toggleStock(int i) {
    if (i < 0 || i >= _menu.length) return;
    _saveUndo('Stock ${_menu[i]["name"]}');
    setState(() {
      final next = !(_menu[i]['available'] == true);
      _menu[i]['available'] = next;
      _status = _t('${_menu[i]["name"]}: ${next ? "चालू" : "बंद"}', '${_menu[i]["name"]}: ${next ? "On" : "Off"}');
    });
  }

  void _saveOffer() {
    final txt = _offerCtrl.text.trim();
    if (txt.isEmpty) return;
    _saveUndo('Offer');
    setState(() { _offerText = txt; _status = _t('ऑफ़र सेव हुआ', 'Offer saved'); });
  }

  Future<void> _loadJson() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) { setState(() => _status = _t('JSON URL डालें।', 'Enter JSON URL.')); return; }
    _saveUndo('JSON Sync');
    setState(() { _loading = true; _status = _t('लोड हो रहा है...', 'Loading...'); });
    try {
      final cli = HttpClient(), req = await cli.getUrl(Uri.parse(url)), res = await req.close(), body = await utf8.decodeStream(res);
      cli.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final raw = jsonDecode(body), list = raw is Map ? (raw['menu'] ?? []) : (raw is List ? raw : []);
      var n = 0;
      for (final r in list) {
        if (r is Map) {
          final name = (r['name'] ?? '').toString().trim(), pr = int.tryParse('${r["price"] ?? 0}') ?? 0;
          if (name.isNotEmpty && pr > 0) {
            if (n == 0) _menu.clear();
            _menu.add({'name': name, 'price': pr, 'available': r['available'] != false, 'photo': (r['photo'] ?? name).toString(), 'cat': (r['cat'] ?? 'मुख्य भोजन').toString()});
            n++;
          }
        }
      }
      if (raw is Map && '${raw["model"] ?? ""}'.trim().isNotEmpty) { for (var i = 0; i < _slots.length; i++) _slots[i] = '${raw["model"]}'.trim(); }
      if (raw is Map && '${raw["offer"] ?? ""}'.trim().isNotEmpty) { _offerText = '${raw["offer"]}'.trim(); _offerCtrl.text = _offerText; }
      setState(() { _dishIdx = 0; _status = _t('अपडेट ($n)', 'Updated ($n)'); });
    } catch (e) { setState(() => _status = _t('JSON त्रुटि: $e', 'JSON error: $e')); }
    finally { setState(() => _loading = false); }
  }

  Future<void> _ask(String text, {bool toChat = false}) async {
    final q = text.trim();
    if (q.isEmpty) return;
    if (toChat) { setState(() => _msgs.add({'role': 'user', 'text': q})); _savePermLog('YOU: $q'); }
    if (q.contains(draftId)) {
      await _runDraftCommands(q);
      final msg = _t('ड्राफ्ट बॉक्स में सेव हुआ।', 'Saved in Draft Box.');
      setState(() { _reply = ''; _status = msg; if (toChat) _msgs.add({'role': 'ai', 'text': msg}); });
      _savePermLog('AI: $msg');
      return;
    }
    final cmdRes = _trySmartChatEngine(q);
    if (cmdRes != null) {
      setState(() { _reply = ''; _status = cmdRes; if (toChat) _msgs.add({'role': 'ai', 'text': cmdRes}); });
      _savePermLog('AI: $cmdRes');
      return;
    }
    final key = _keyCtrl.text.trim(), m = _slots[_slot];
    if (key.isEmpty) {
      final msg = _t('सेटिंग्स में API Key डालें या लिखें: एपीआई की: <KEY>', 'Enter API Key in Settings or type: api key: <KEY>');
      setState(() { _reply = ''; _status = msg; if (toChat) _msgs.add({'role': 'ai', 'text': msg}); });
      _savePermLog('AI: $msg');
      return;
    }
    setState(() { _loading = true; _reply = ''; _status = _t('जवाब आ रहा है...', 'Replying...'); });
    try {
      final cli = HttpClient(), req = await cli.postUrl(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$key'));
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      final h = _recentChatContext();
      final menuSnap = _menu.map((x) => '${x["name"]} (₹${x["price"]}, ${x["available"] == true ? "Available" : "Unavailable"})').join(', ');
      final sys = 'App: Swad Ka Jadu (Logo: $_logoLabel, Offer: $_offerText, Slogan: $_slogan, Menu: $menuSnap). Plain text only, no code/markdown. ${_isHindi ? "Reply in Hindi." : "Reply in English."}';
      final pay = <String, dynamic>{'systemInstruction': {'parts': [{'text': sys}]}, 'contents': [{'parts': [{'text': h.isEmpty ? q : 'Chat:\n$h\n\nNow:\n$q'}]}]};
      if (_useSearch) pay['tools'] = [{'google_search': {}}];
      req.add(utf8.encode(jsonEncode(pay)));
      final res = await req.close(), body = await utf8.decodeStream(res);
      cli.close();
      if (res.statusCode != 200) throw _apiErr(res.statusCode);
      final d = jsonDecode(body) as Map<String, dynamic>, parts = (((d['candidates'] as List).first as Map)['content'] as Map)['parts'] as List;
      final ans = _cleanText(parts.map((p) => (p as Map)['text'] ?? '').join('\n'));
      setState(() { _reply = ans; _status = _t('तैयार ($m)', 'Done ($m)'); if (toChat) _msgs.add({'role': 'ai', 'text': ans}); });
      if (toChat) _savePermLog('AI: $ans');
    } catch (e) {
      setState(() { _reply = ''; _status = '$e'; if (toChat) _msgs.add({'role': 'ai', 'text': '$e'}); });
      if (toChat) _savePermLog('ERR: $e');
    } finally { setState(() => _loading = false); }
  }

  void _runTool(int i) {
    switch (i) {
      case 0: _ask(_adminCtrl.text, toChat: true); break;
      case 1: case 2: _saveDish(); break;
      case 3: if (_menu.isNotEmpty) _toggleStock(_dishIdx.clamp(0, _menu.length - 1)); break;
      case 4: _ask(_ocrCtrl.text.trim().isEmpty ? _t('OCR बताएं', 'Explain OCR') : _ocrCtrl.text, toChat: true); break;
      case 5: setState(() => _status = _ttsCtrl.text.trim().isEmpty ? _t('TTS लिखें', 'Enter TTS') : 'TTS: ${_ttsCtrl.text.trim()}'); break;
      case 6: _onMic(); break;
      case 7: _ask(_t('ऑफ़र आइडिया दें', 'Offer ideas'), toChat: true); break;
      case 8: _ask(_t('नई डिश आइडिया दें', 'New dish ideas'), toChat: true); break;
      case 9: setState(() { _slot = (_slot + 1) % _slots.length; _status = 'Slot #${_slot + 1}: ${_slots[_slot]}'; }); break;
    }
  }

  @override
  void dispose() {
    for (final c in [_keyCtrl, _chatCtrl, _adminCtrl, _dishCtrl, _priceCtrl, _photoCtrl, _offerCtrl, _ocrCtrl, _ttsCtrl, _urlCtrl, _userIdCtrl, _passCtrl, _addrCtrl, _searchCtrl]) c.dispose();
    super.dispose();
  }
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
          _logoBadge(_logoLabel, Colors.deepOrange),
          const SizedBox(height: 12),
          Text(_t('स्वाद का जादू', 'Swad Ka Jadu'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(_slogan, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(onPressed: () => setState(() => _screen = 1), child: Text(_welcomeBtn)),
            OutlinedButton.icon(onPressed: _toggleLang, icon: const Icon(Icons.language), label: Text(_t('English', 'हिंदी'))),
            FilledButton.tonal(onPressed: () => setState(() => _screen = 2), child: Text(_t('मुख्य मेनू', 'Menu'))),
          ]),
        ]))),
      ]);

  Widget _loginView() => ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_loginHeader, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: _userIdCtrl, decoration: InputDecoration(labelText: _t('मोबाइल नंबर या ईमेल दर्ज करें', 'Mobile or Email'), border: const OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: _passCtrl, obscureText: true, decoration: InputDecoration(labelText: _t('ओटीपी / पासवर्ड दर्ज करें', 'OTP / Password'), border: const OutlineInputBorder())),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => setState(() { _screen = 2; _status = _t('लॉगइन सफल', 'Logged in'); }), child: Text(_loginBtn)),
        ]))),
      ]);

  FontWeight boldOrNormal() => FontWeight.bold;

  Widget _customerView() {
    final filtered = _menu.where((m) {
      final catOk = _selectedCat == 'सभी' || '${m["cat"] ?? ""}' == _selectedCat;
      final qOk = _searchQuery.isEmpty || '${m["name"]}'.toLowerCase().contains(_searchQuery.toLowerCase());
      return catOk && qOk;
    }).toList();
    final cartCount = _cart.fold<int>(0, (s, x) => s + (((x as Map)['qty'] as int?) ?? 1));
    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(color: Theme.of(context).colorScheme.secondaryContainer, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
        Expanded(child: Text(_offerText)),
        const SizedBox(width: 8),
        FilledButton.tonal(onPressed: () => setState(() => _screen = 3), child: Text('${_t("कार्ट", "Cart")} ($cartCount)')),
      ]))),
      const SizedBox(height: 8),
      TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() { _searchQuery = ''; _searchCtrl.clear(); })),
          labelText: _searchHint,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: _categories.map((c) => ChoiceChip(label: Text(c), selected: _selectedCat == c, onSelected: (_) => setState(() => _selectedCat = c))).toList()),
      const SizedBox(height: 8),
      ...filtered.map((m) {
        final avail = m['available'] == true;
        return Card(child: ListTile(
          leading: const Icon(Icons.fastfood),
          title: Text('${m["name"]} — ₹${m["price"]}'),
          subtitle: Text('${m["cat"] ?? ""} • ${m["photo"] ?? ""} • ${avail ? _t("चालू", "On") : _t("बंद", "Off")}'),
          trailing: FilledButton.tonal(onPressed: avail ? () => _addToCart(m) : null, child: Text(_t('कार्ट में डालें', 'Add'))),
        ));
      }),
      const SizedBox(height: 8),
      TextField(controller: _chatCtrl, decoration: InputDecoration(labelText: _t('सवाल लिखें', 'Ask'), border: const OutlineInputBorder())),
      const SizedBox(height: 8),
      FilledButton(onPressed: _loading ? null : () { final t = _chatCtrl.text.trim(); if (t.isNotEmpty) { _chatCtrl.clear(); _ask(t, toChat: true); } }, child: Text(_t('भेजें', 'Send'))),
    ]);
  }
    Widget _cartView() {
    final sub = _cart.fold<int>(0, (sum, x) { final m = x as Map; return sum + (((m['price'] as int?) ?? 0) * ((m['qty'] as int?) ?? 1)); });
    final total = (_cart.isEmpty ? 0 : sub + _deliveryFee - _discountAmt).clamp(0, 999999);
    return ListView(padding: const EdgeInsets.all(12), children: [
      Text(_t('ऐड टू कार्ट', 'Cart'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (_cart.isEmpty) Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(_t('कार्ट खाली है।', 'Cart is empty.'))))
      else ...List.generate(_cart.length, (i) {
        final c = _cart[i] as Map, qty = (c['qty'] as int?) ?? 1;
        return Card(child: ListTile(
          title: Text('${c["name"]}'),
          subtitle: Text('₹${c["price"]} x $qty = ₹${((c["price"] as int?) ?? 0) * qty}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: () => _changeCartQty(i, -1), icon: const Icon(Icons.remove)),
            Text('$qty'),
            IconButton(onPressed: () => _changeCartQty(i, 1), icon: const Icon(Icons.add)),
          ]),
        ));
      }),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${_t("कुल कीमत", "Subtotal")}: ₹$sub'),
        Text('${_t("डिलीवरी चार्ज", "Delivery")}: ₹$_deliveryFee'),
        Text('${_t("छूट", "Discount")}: ₹$_discountAmt'),
        const Divider(),
        Text('${_t("देय राशि", "Total")}: ₹$total', style: const TextStyle(fontWeight: FontWeight.bold)),
      ]))),
      const SizedBox(height: 8),
      FilledButton(onPressed: () => setState(() => _screen = 4), child: Text(_t('चेकआउट करें / पता दर्ज करें', 'Checkout / Address'))),
    ]);
  }

  Widget _checkoutView() => ListView(padding: const EdgeInsets.all(12), children: [
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_t('पता दर्ज करें', 'Delivery Address'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(controller: _addrCtrl, maxLines: 2, onChanged: (v) => _addressText = v, decoration: InputDecoration(labelText: _t('पता, मकान नं., लैंडमार्क व पिनकोड', 'Address & Pincode'), hintText: _t('मकान नं., लैंडमार्क, शहर, पिनकोड', 'House no., landmark, city, pincode'), border: const OutlineInputBorder())),
        ]))),
        const SizedBox(height: 8),
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_t('पेमेंट विकल्प', 'Payment Method'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: ['UPI', 'क्रेडिट/डेबिट कार्ड', 'नेट बैंकिंग', 'कैश ऑन डिलीवरी'].map((m) => ChoiceChip(label: Text(m), selected: _paymentMode == m, onSelected: (_) => setState(() => _paymentMode = m))).toList()),
          const SizedBox(height: 12),
          FilledButton(onPressed: _placeOrder, child: Text(_checkoutBtn)),
        ]))),
        if (_lastReceipt.isNotEmpty) ...[
          const SizedBox(height: 10),
          Card(color: Theme.of(context).colorScheme.primaryContainer, child: Padding(padding: const EdgeInsets.all(12), child: SelectableText(_lastReceipt, style: const TextStyle(fontWeight: FontWeight.w600)))),
        ],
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
        TextField(controller: _keyCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Gemini API Key (Auto-Saved)', border: OutlineInputBorder())),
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
          final d = _drafts[i] as Map, p = _palettes[(d['pal'] as int) % _palettes.length];
          return Container(
            margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(10),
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

  Widget _historyMenuBtn() => PopupMenuButton<String>(
        tooltip: _t('पूरी हिस्ट्री', 'Full History'),
        icon: const Icon(Icons.arrow_drop_down_circle_outlined),
        onSelected: (v) { if (v == 'DEL_PERM') _clearPermHistory(); },
        itemBuilder: (_) => [
          PopupMenuItem<String>(enabled: false, child: SizedBox(width: 280, child: Text(_permHistory.isEmpty ? _t('हिस्ट्री खाली है।', 'History is empty.') : _permHistory.take(25).join('\n'), style: const TextStyle(fontSize: 12, color: Colors.black87)))),
          const PopupMenuDivider(),
          PopupMenuItem<String>(value: 'DEL_PERM', child: Row(children: [const Icon(Icons.delete_forever, color: Colors.red, size: 18), const SizedBox(width: 6), Text(_t('हिस्ट्री डिलीट', 'Delete History'), style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))])),
        ],
      );

  Widget _adminView() {
    if (_openSettings) return _settingsScreen();
    final sc = Theme.of(context).colorScheme;
    return Column(children: [
      Expanded(child: ListView(padding: const EdgeInsets.all(12), children: [
        _draftBox(),
        const SizedBox(height: 10),
        ..._msgs.map((raw) {
          final m = raw as Map, u = m['role'] == 'user';
          return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(crossAxisAlignment: u ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
            Text(u ? _t('आप', 'You') : 'Gemini', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            Container(width: double.infinity, margin: const EdgeInsets.only(top: 3), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: u ? sc.primaryContainer.withOpacity(0.55) : sc.surfaceVariant, borderRadius: BorderRadius.circular(10), border: Border.all(color: sc.outlineVariant)), child: SelectableText(m['text'] ?? '')),
          ]));
        }),
      ])),
      Container(padding: const EdgeInsets.fromLTRB(12, 8, 12, 10), decoration: BoxDecoration(color: sc.surface, border: Border(top: BorderSide(color: sc.outlineVariant))), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: TextField(controller: _adminCtrl, minLines: 2, maxLines: 5, decoration: InputDecoration(hintText: _t('यहाँ पूछें...', 'Ask here...'), border: const OutlineInputBorder()))),
        const SizedBox(width: 4),
        _historyMenuBtn(),
        const SizedBox(width: 4),
        IconButton.filledTonal(onPressed: _onMic, icon: const Icon(Icons.mic_off)),
        const SizedBox(width: 6),
        FilledButton(onPressed: _loading ? null : () { final t = _adminCtrl.text.trim(); if (t.isNotEmpty) { _adminCtrl.clear(); _ask(t, toChat: true); } }, child: Text(_t('भेजें', 'Send'))),
      ])),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final body = _screen == 0 ? _welcomeView() : (_screen == 1 ? _loginView() : (_screen == 2 ? _customerView() : (_screen == 3 ? _cartView() : (_screen == 4 ? _checkoutView() : _adminView()))));
    final navIdx = _screen == 0 ? 0 : (_screen == 3 ? 2 : (_screen == 5 ? 3 : 1));
    return MaterialApp(
      title: 'स्वाद का जादू',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.orange),
      home: Scaffold(
        appBar: AppBar(title: Text(_t('स्वाद का जादू', 'Swad Ka Jadu')), actions: [
          if (_screen == 5) IconButton(onPressed: () => setState(() => _openSettings = !_openSettings), icon: const Icon(Icons.settings)),
          TextButton.icon(onPressed: _toggleLang, icon: const Icon(Icons.translate), label: Text(_isHindi ? 'EN' : 'हिं')),
        ]),
        body: Column(children: [
          Expanded(child: body),
          Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), color: Colors.black12, child: Text(_reply.isNotEmpty ? '$_status | $_reply' : _status, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: navIdx,
          onDestinationSelected: (i) => setState(() {
            _screen = i == 0 ? 0 : (i == 1 ? 2 : (i == 2 ? 3 : 5));
            _openSettings = false;
          }),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home), label: _t('वेलकम', 'Welcome')),
            NavigationDestination(icon: const Icon(Icons.restaurant_menu), label: _t('मेन्यू', 'Menu')),
            NavigationDestination(icon: const Icon(Icons.shopping_cart), label: _t('कार्ट', 'Cart')),
            NavigationDestination(icon: const Icon(Icons.admin_panel_settings), label: _t('एडमिन', 'Admin')),
          ],
        ),
      ),
    );
  }
}
