import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const SwadApp());

enum Screen {
  welcome, home, cats, menu, search, details, cart, summary,
  profile, history, support, adminHub, adminDrafts, adminSettings,
}

enum DraftStatus { pending, accepted, rejected, optionRequested }

class Dish {
  final String id, cat, hi, en, descHi, descEn;
  final int price;
  final IconData icon;
  final Color bg;
  final double rating;
  const Dish(this.id, this.cat, this.hi, this.en, this.price, this.descHi,
      this.descEn, this.icon, this.bg, {this.rating = 4.5});
  String name(bool h) => h ? hi : en;
  String desc(bool h) => h ? descHi : descEn;
}

class ChatEntry {
  final String sender, text, model, badge;
  final bool isError;
  const ChatEntry({required this.sender, required this.text, required this.model,
      required this.badge, this.isError = false});
}

class DraftItem {
  final String id, titleHi, titleEn, summaryHi, summaryEn, targetArea;
  final String reasonBenefitHi, reasonBenefitEn, impactHi, impactEn;
  final String costType, estCost, riskHi, riskEn, previewHi, previewEn;
  final DraftStatus status;
  final bool isLogoConcept;
  const DraftItem({required this.id, required this.titleHi, required this.titleEn,
      required this.summaryHi, required this.summaryEn, required this.targetArea,
      required this.reasonBenefitHi, required this.reasonBenefitEn,
      required this.impactHi, required this.impactEn, required this.costType,
      required this.estCost, required this.riskHi, required this.riskEn,
      required this.previewHi, required this.previewEn,
      this.status = DraftStatus.pending, this.isLogoConcept = false});
  DraftItem copyWith({DraftStatus? status, String? previewHi, String? previewEn}) =>
      DraftItem(id: id, titleHi: titleHi, titleEn: titleEn, summaryHi: summaryHi,
          summaryEn: summaryEn, targetArea: targetArea,
          reasonBenefitHi: reasonBenefitHi, reasonBenefitEn: reasonBenefitEn,
          impactHi: impactHi, impactEn: impactEn, costType: costType,
          estCost: estCost, riskHi: riskHi, riskEn: riskEn,
          previewHi: previewHi ?? this.previewHi,
          previewEn: previewEn ?? this.previewEn,
          status: status ?? this.status, isLogoConcept: isLogoConcept);
}class SwadApp extends StatefulWidget {
  const SwadApp({super.key});
  @override
  State<SwadApp> createState() => _SwadAppState();
}

class _SwadAppState extends State<SwadApp> {
  static const _bg = Color(0xFFF8F4EC);
  static const _surface = Colors.white;
  static const _maroon = Color(0xFF5A1226);
  static const _maroonDark = Color(0xFF360815);
  static const _maroonLight = Color(0xFF7A1C35);
  static const _green = Color(0xFF14532D);
  static const _gold = Color(0xFFC8963E);
  static const _goldSoft = Color(0xFFF6ECD4);
  static const _ink = Color(0xFF1E1715);
  static const _muted = Color(0xFF665B56);
  static const _line = Color(0xFFE6DDD0);

  static const String _defaultModel = 'gemini-3.5-flash-lite';
  static const List<String> _models = [_defaultModel];

  bool _hi = true, _obscureApiKey = true, _isSendingAi = false;
  Screen _scr = Screen.welcome;
  String _cat = 'all', _dishId = '1', _q = '', _selectedModel = _defaultModel;
  String _savedApiKey = '', _apiStatusText = 'API Key not saved';
  int _secretTapCount = 0, _draftCounter = 1;
  
  final Map<String, int> _cart = {'1': 1, '5': 1};
  final Set<String> _favorites = {};
  
  final TextEditingController _ctrl = TextEditingController();
  final TextEditingController _chatCtrl = TextEditingController();
  final TextEditingController _apiKeyCtrl = TextEditingController();
  final List<ChatEntry> _chatLog = [];
  
  final List<DraftItem> _drafts = [
    const DraftItem(
      id: 'DRF-01', titleHi: 'होम बैनर में मौसमी शाकाहारी हाइलाइट',
      titleEn: 'Seasonal Veg Highlight on Home Banner',
      summaryHi: 'होम स्क्रीन पर ताज़ा शाकाहारी व्यंजन हाइलाइट कार्ड का लेआउट प्रस्ताव।',
      summaryEn: 'Proposed layout note for seasonal vegetarian dish highlight on Home.',
      targetArea: 'Home Screen / UI Layout',
      reasonBenefitHi: 'ग्राहक को मुख्य शाकाहारी विकल्प जल्दी दिखेंगे।',
      reasonBenefitEn: 'Helps customers spot featured veg dishes quickly.',
      impactHi: 'होम स्क्रीन पर दृश्य स्पष्टता बढ़ सकती है।',
      impactEn: 'May improve visual clarity on Home screen.',
      costType: 'Free / Open Source', estCost: '₹0',
      riskHi: 'बिना Owner मंजूरी के कोई बदलाव लागू नहीं होगा।',
      riskEn: 'No change applies without explicit Owner approval.',
      previewHi: 'Preview: स्वागत बैनर के नीचे मौसमी शाकाहारी कार्ड का स्थान।',
      previewEn: 'Preview: Reserved seasonal veg card slot below hero card.',
    ),
  ];

  static const _cats = [
    ['all', 'सभी शाकाहारी', 'All Veg'],
    ['breakfast', 'भारतीय नाश्ता', 'Indian Breakfast'],
    ['meals', 'भारतीय भोजन', 'Indian Meals'],
    ['fast', 'फास्ट फूड', 'Fast Food'],
    ['snacks', 'स्नैक्स', 'Snacks'],
    ['chinese', 'चाइनीज', 'Chinese'],
    ['south', 'साउथ इंडियन', 'South Indian'],
  ];

  static const _dishes = [
    Dish('1', 'meals', 'शाही पनीर व बटर नान', 'Shahi Paneer & Butter Naan', 240,
        'शाही ग्रेवी में पनीर व नान।', 'Paneer curry with butter naan.', Icons.soup_kitchen, Color(0xFFF7E4C8), rating: 4.8),
    Dish('2', 'breakfast', 'आलू प्याज़ पराठा', 'Aloo Pyaz Paratha', 120,
        'दही व अचार के साथ गरम पराठा।', 'Spiced paratha with curd.', Icons.breakfast_dining, Color(0xFFF9EBD2), rating: 4.6),
    Dish('3', 'fast', 'क्रिस्पी वेज बर्गर', 'Crisp Veg Burger', 145,
        'करारी वेज पैटी व ताज़ा सलाद।', 'Crisp veg patty & greens.', Icons.lunch_dining, Color(0xFFF6ECCF), rating: 4.5),
    Dish('4', 'snacks', 'खस्ता समोसा (2 pcs)', 'Crispy Samosa (2 pcs)', 60,
        'चटनी के साथ सुनहरा समोसा।', 'Golden samosa with chutney.', Icons.bakery_dining, Color(0xFFEDE0D4), rating: 4.7),
    Dish('5', 'chinese', 'वेज हक्का नूडल्स', 'Veg Hakka Noodles', 160,
        'ताज़ा सब्ज़ियों संग नूडल्स।', 'Wok-tossed veg noodles.', Icons.ramen_dining, Color(0xFFE3E8F5), rating: 4.4),
    Dish('6', 'south', 'मसाला डोसा व सांबर', 'Masala Dosa & Sambar', 135,
        'करारा डोसा, सांबर व चटनी।', 'Crisp dosa with sambar.', Icons.restaurant, Color(0xFFDCEEE5), rating: 4.9),
  ];@override
  void initState() {
    super.initState();
    _loadSavedApiKey();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _chatCtrl.dispose();
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  File get _keyFile => File('${Directory.systemTemp.path}/skj_gemini_api_key.txt');

  Future<void> _loadSavedApiKey() async {
    try {
      if (await _keyFile.exists()) {
        final raw = (await _keyFile.readAsString()).trim();
        if (!mounted) return;
        setState(() {
          _savedApiKey = raw;
          _apiKeyCtrl.text = raw;
          _apiStatusText = raw.isEmpty
              ? _t('API Key सेव नहीं है', 'API Key not saved')
              : _t('API Key सेव है (तैयार)', 'API Key saved (Ready)');
        });
      } else if (mounted) {
        setState(() => _apiStatusText = _t('API Key सेव नहीं है', 'API Key not saved'));
      }
    } catch (e) {
      if (mounted) setState(() => _apiStatusText = '${_t("स्टोरेज त्रुटि", "Storage error")}: $e');
    }
  }

  Future<void> _saveApiKey() async {
    final key = _apiKeyCtrl.text.trim();
    if (key.isEmpty) {
      setState(() => _apiStatusText = _t('कृपया मान्य API Key डालें', 'Please enter a valid API Key'));
      return;
    }
    try {
      await _keyFile.writeAsString(key, flush: true);
      if (!mounted) return;
      setState(() {
        _savedApiKey = key;
        _obscureApiKey = true;
        _apiStatusText = _t('API Key सुरक्षित रूप से सेव हो गई', 'API Key saved locally');
      });
    } catch (e) {
      if (mounted) setState(() => _apiStatusText = '${_t("सेव करने में त्रुटि", "Save failed")}: $e');
    }
  }

  Future<void> _deleteApiKey() async {
    try {
      if (await _keyFile.exists()) await _keyFile.delete();
      if (!mounted) return;
      setState(() {
        _savedApiKey = '';
        _apiKeyCtrl.clear();
        _apiStatusText = _t('API Key हटा दी गई है', 'API Key deleted');
      });
    } catch (e) {
      if (mounted) setState(() => _apiStatusText = '${_t("हटाने में त्रुटि", "Delete failed")}: $e');
    }
  }

  String _t(String h, String e) => _hi ? h : e;
  String _catLabel(String id) {
    final c = _cats.firstWhere((x) => x[0] == id, orElse: () => _cats[0]);
    return _hi ? c[1] : c[2];
  }
  Dish _d(String id) => _dishes.firstWhere((x) => x.id == id, orElse: () => _dishes[0]);
  int get _cnt => _cart.values.fold(0, (a, b) => a + (b > 0 ? b : 0));
  int get _sub => _cart.entries.fold(0, (s, e) => s + (e.value > 0 ? _d(e.key).price * e.value : 0));
  bool get _isAdminScreen => _scr == Screen.adminHub || _scr == Screen.adminDrafts || _scr == Screen.adminSettings;

  void _qty(String id, int v) => setState(() {
        if (v <= 0) _cart.remove(id); else _cart[id] = v;
      });

  void _go(Screen s) => setState(() {
        _scr = s;
        if (s != Screen.menu) _secretTapCount = 0;
      });

  void _openCat(String id) => setState(() {
        _cat = id; _scr = Screen.menu; _secretTapCount = 0;
      });

  void _openDish(String id) => setState(() {
        _dishId = id; _scr = Screen.details; _secretTapCount = 0;
      });

  void _handleSecretMenuTap() => setState(() {
        _secretTapCount += 1;
        if (_secretTapCount >= 7) { _secretTapCount = 0; _scr = Screen.adminHub; }
      });

  bool _hasTrailingDraftCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (!trimmed.endsWith('271903')) return false;
    final before = trimmed.substring(0, trimmed.length - '271903'.length).trim();
    if (before.isEmpty) return false;
    return !RegExp(r'[0-9A-Za-z\u0966-\u096F]').hasMatch(before[before.length - 1]);
  }

  String _stripTrailingDraftCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (!_hasTrailingDraftCode(trimmed)) return trimmed;
    return trimmed.substring(0, trimmed.length - '271903'.length)
        .replaceFirst(RegExp(r'[\s\-–—:|/]+$'), '').trim();
  }

  bool _isLogoRequest(String commandText) {
    final lower = commandText.toLowerCase();
    return lower.contains('logo') || commandText.contains('लोगो') ||
        lower.contains('emblem') || lower.contains('monogram');
  }Future<String> _callGeminiApi({required String apiKey, required String model, required String prompt}) async {
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.postUrl(uri)
        ..headers.contentType = ContentType.json
        ..headers.set('x-goog-api-key', apiKey);
      req.add(utf8.encode(jsonEncode({
        'contents': [{'parts': [{'text': prompt}]}]
      })));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) throw HttpException('HTTP ${res.statusCode}: $body');
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final candidates = decoded['candidates'];
        if (candidates is List && candidates.isNotEmpty) {
          final parts = candidates.first['content']?['parts'];
          if (parts is List && parts.isNotEmpty && parts.first['text'] is String) {
            final text = (parts.first['text'] as String).trim();
            if (text.isNotEmpty) return text;
          }
        }
      }
      throw const FormatException('Empty response from Gemini');
    } finally {
      client.close(force: true);
    }
  }

  String _classifyError(Object err) {
    if (err is SocketException) {
      return _t('इंटरनेट कनेक्शन त्रुटि: कृपया अपना नेटवर्क जांचें।',
          'Internet error: Please check your network connection.');
    }
    if (err is HttpException) {
      final msg = err.message;
      if (msg.contains('400') || msg.contains('401') || msg.contains('403') || msg.contains('API_KEY')) {
        return _t('API Key या अनुरोध त्रुटि: Settings में API Key और मॉडल ($_selectedModel) जांचें।',
            'API Key or request error: Check API Key in Settings and model ($_selectedModel).');
      }
      if (msg.contains('404')) {
        return _t('मॉडल उपलब्ध नहीं मिला ($_selectedModel): कोई मनगढ़ंत मॉडल नहीं जोड़ा गया है।',
            'Model not found ($_selectedModel): No unverified model was substituted.');
      }
      return '${_t("API त्रुटि", "API Error")}: $msg';
    }
    return '${_t("त्रुटि", "Error")}: $err';
  }Future<void> _sendChatMessage() async {
    final raw = _chatCtrl.text.trim();
    if (raw.isEmpty || _isSendingAi) return;
    final shouldCreateDraft = _hasTrailingDraftCode(raw);
    final cleanCommand = shouldCreateDraft ? _stripTrailingDraftCode(raw) : raw;
    final logoRequested = shouldCreateDraft && _isLogoRequest(cleanCommand);
    setState(() {
      _chatLog.add(ChatEntry(sender: 'Owner', text: raw, model: _selectedModel,
          badge: shouldCreateDraft ? 'Draft Command' : 'Chat'));
      _chatCtrl.clear();
    });
    if (_savedApiKey.trim().isEmpty) {
      setState(() {
        _apiStatusText = _t('API Key सेव नहीं है', 'API Key not saved');
        _chatLog.add(ChatEntry(sender: 'System',
            text: _t('कृपया पहले Settings में जाकर Gemini API Key डालें और Save करें।',
                'Please open Settings and save your Gemini API Key first.'),
            model: _selectedModel, badge: 'Key Missing', isError: true));
      });
      return;
    }
    setState(() { _isSendingAi = true; _apiStatusText = _t('कनेक्ट हो रहा है...', 'Connecting...'); });
    try {
      final promptToSend = logoRequested
          ? 'Give only 3 short visual emblem layout ideas (max 40 words total, no recipe) for SWAD KA JADU pure veg brand.'
          : shouldCreateDraft
              ? 'Owner requested a draft proposal for SWAD-KA-JADU (Pure Veg app). Summarize this task clearly in concise points: $cleanCommand'
              : cleanCommand;
      final reply = await _callGeminiApi(apiKey: _savedApiKey, model: _selectedModel, prompt: promptToSend);
      if (!mounted) return;
      DraftItem? createdDraft;
      if (shouldCreateDraft) {
        _draftCounter += 1;
        final noteHi = logoRequested
            ? '\n[क्षमता सूचना: वर्तमान टेक्स्ट मॉडल ($_selectedModel) व बिना इमेज API के वास्तविक बाइनरी इमेज फ़ाइल उपलब्ध नहीं है; टेक्स्ट को अंतिम लोगो नहीं माना गया है। केवल UI आइकन/बैज कॉन्सेप्ट प्रीव्यू Draft Box में रखा गया है।]'
            : '';
        final noteEn = logoRequested
            ? '\n[Capability note: Real image/raster generation API is not attached to $_selectedModel; text is not presented as a final image file. UI emblem concept preview is queued in Draft Box.]'
            : '';
        createdDraft = DraftItem(
          id: 'DRF-0$_draftCounter',
          titleHi: logoRequested ? 'SWAD KA JADU लोगो कॉन्सेप्ट (UI Badge Preview)' : cleanCommand,
          titleEn: logoRequested ? 'SWAD KA JADU Logo Concept (UI Badge Preview)' : cleanCommand,
          summaryHi: '$reply$noteHi', summaryEn: '$reply$noteEn',
          targetArea: logoRequested ? 'Brand Emblem / UI Preview (Image API Not Attached)' : 'SWAD-KA-JADU App (Owner Review)',
          reasonBenefitHi: 'Owner के आदेश (271903) के अनुसार प्रस्ताव तैयार किया गया।',
          reasonBenefitEn: 'Draft prepared per Owner command ending with 271903.',
          impactHi: 'Owner की ACCEPT स्वीकृति मिलने तक कोई बदलाव लागू नहीं होगा।',
          impactEn: 'No change applies until Owner clicks ACCEPT.',
          costType: 'Free / Open Source', estCost: '₹0',
          riskHi: logoRequested ? 'वास्तविक इमेज जनरेशन क्षमता इस चरण में उपलब्ध नहीं है; टेक्स्ट को लोगो न मानें।' : 'बिना Owner अनुमति कोई बदलाव प्रकाशित नहीं होगा।',
          riskEn: logoRequested ? 'Real image generation is not available here; do not treat text as final logo.' : 'Nothing is published without Owner approval.',
          previewHi: logoRequested ? 'Emblem Concept: Royal Maroon + Deep Green + Gold Pure Veg Badge (UI Concept Only)' : reply,
          previewEn: logoRequested ? 'Emblem Concept: Royal Maroon + Deep Green + Gold Pure Veg Badge (UI Concept Only)' : reply,
          isLogoConcept: logoRequested,
        );
      }
      setState(() {
        _apiStatusText = _t('कनेक्टेड (Live)', 'Connected (Live)');
        if (createdDraft != null) _drafts.insert(0, createdDraft);
        _chatLog.add(ChatEntry(
          sender: _selectedModel,
          text: shouldCreateDraft
              ? (logoRequested
                  ? '${_t("सूचना: वर्तमान मॉडल ($_selectedModel) वास्तविक लोगो इमेज फ़ाइल नहीं बना सकता। UI कॉन्सेप्ट प्रीव्यू Draft Box में सेव किया गया है", "Notice: $_selectedModel cannot generate a real image file here; UI emblem preview saved to Draft Box")} (${createdDraft!.id}):\n$reply'
                  : '${_t("Draft Box में नया प्रस्ताव जोड़ा गया", "New proposal added to Draft Box")} (${createdDraft!.id}):\n$reply')
              : reply,
          model: _selectedModel,
          badge: logoRequested ? 'Logo Concept Draft' : (shouldCreateDraft ? 'Draft Created' : 'Live Reply'),
        ));
      });
    } catch (e) {
      if (!mounted) return;
      final friendly = _classifyError(e);
      setState(() {
        _apiStatusText = _t('कनेक्शन त्रुटि', 'Connection Error');
        _chatLog.add(ChatEntry(sender: 'System', text: friendly, model: _selectedModel, badge: 'Error', isError: true));
      });
    } finally {
      if (mounted) setState(() => _isSendingAi = false);
    }
  }

  void _setDraftStatus(String draftId, DraftStatus nextStatus) => setState(() {
        final idx = _drafts.indexWhere((d) => d.id == draftId);
        if (idx == -1) return;
        final item = _drafts[idx];
        _drafts[idx] = nextStatus == DraftStatus.optionRequested
            ? item.copyWith(status: nextStatus,
                previewHi: '${item.previewHi}\n[दूसरा विकल्प माँगा गया — Owner समीक्षा हेतु लंबित]',
                previewEn: '${item.previewEn}\n[Another option requested — Pending Owner review]')
            : item.copyWith(status: nextStatus);
      });

  int _tab() {
    if (_scr == Screen.cats) return 1;
    if (_scr == Screen.menu || _scr == Screen.search || _scr == Screen.details) return 2;
    if (_scr == Screen.cart || _scr == Screen.summary) return 3;
    if (_scr == Screen.profile || _scr == Screen.history || _scr == Screen.support) return 4;
    return 0;
  }@override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SWAD KA JADU',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: _bg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: _maroon,
            primary: _maroon,
            secondary: _green,
            surface: _surface,
          ),
        ),
        home: Scaffold(
          backgroundColor: _bg,
          appBar: _isAdminScreen ? _adminAppBar() : _customerAppBar(),
          body: SafeArea(child: _body()),
          bottomNavigationBar: _isAdminScreen ? null : _customerBottomNav(),
        ),
      );

  PreferredSizeWidget _customerAppBar() => AppBar(
        backgroundColor: _surface,
        foregroundColor: _ink,
        elevation: 1,
        surfaceTintColor: Colors.transparent,
        title: Row(children: [
          _brandMark(size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SWAD KA JADU',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: _maroon,
                  ),
                ),
                Text(
                  _t('स्वाद का जादू • शुद्ध शाकाहारी', 'स्वाद का जादू • Pure Veg'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: _maroon),
            onPressed: () => _go(Screen.search),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: _goldSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _gold.withOpacity(0.5)),
            ),
            child: TextButton(
              onPressed: () => setState(() => _hi = !_hi),
              child: Text(
                _hi ? 'EN' : 'हिंदी',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: _maroon,
                ),
              ),
            ),
          ),
        ],
      );

  PreferredSizeWidget _adminAppBar() => AppBar(
        backgroundColor: _maroonDark,
        foregroundColor: Colors.white,
        elevation: 2,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => _go(_scr == Screen.adminHub ? Screen.menu : Screen.adminHub),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text(
                'SWAD KA JADU',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _gold,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'OWNER',
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: _ink),
                ),
              ),
            ]),
            Text(
              _scr == Screen.adminDrafts
                  ? _t('ड्राफ्ट बॉक्स', 'Draft Box')
                  : _scr == Screen.adminSettings
                      ? _t('Admin Settings', 'Admin Settings')
                      : _t('Owner Control Center', 'Owner Control Center'),
              style: const TextStyle(fontSize: 11, color: Color(0xFFF3E2C1)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _t('ड्राफ्ट बॉक्स', 'Draft Box'),
            icon: const Icon(Icons.drafts_outlined, color: Color(0xFFF5D794)),
            onPressed: () => _go(Screen.adminDrafts),
          ),
          IconButton(
            tooltip: _t('सेटिंग्स', 'Settings'),
            icon: const Icon(Icons.settings_outlined, color: Color(0xFFF5D794)),
            onPressed: () => _go(Screen.adminSettings),
          ),
        ],
      );

  Widget _customerBottomNav() => NavigationBar(
        selectedIndex: _tab(),
        backgroundColor: _surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        indicatorColor: _goldSoft,
        onDestinationSelected: (i) => _go([
          Screen.home,
          Screen.cats,
          Screen.menu,
          Screen.cart,
          Screen.profile,
        ][i]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home, color: _maroon),
            label: _t('होम', 'Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view, color: _maroon),
            label: _t('श्रेणी', 'Cats'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.restaurant_menu_outlined),
            selectedIcon: const Icon(Icons.restaurant_menu, color: _maroon),
            label: _t('मेन्यू', 'Menu'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_bag_outlined),
            selectedIcon: const Icon(Icons.shopping_bag, color: _maroon),
            label: '${_t("कार्ट", "Cart")} ($_cnt)',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person, color: _maroon),
            label: _t('प्रोफाइल', 'Profile'),
          ),
        ],
      );

  Widget _body() => switch (_scr) {
        Screen.welcome => _welcome(),
        Screen.home => _home(),
        Screen.cats => _categories(),
        Screen.menu => _menu(),
        Screen.search => _search(),
        Screen.details => _details(),
        Screen.cart => _cartView(),
        Screen.summary => _summary(),
        Screen.profile => _profile(),
        Screen.history => _history(),
        Screen.support => _support(),
        Screen.adminHub => _adminHub(),
        Screen.adminDrafts => _adminDrafts(),
        Screen.adminSettings => _adminSettings(),
      };Widget _welcome() => ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_maroonDark, _maroon, Color(0xFF7A1C35)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _gold.withOpacity(0.55), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: _maroonDark.withOpacity(0.18),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _veg(),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _gold.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _gold.withOpacity(0.5)),
                ),
                child: Text(
                  _t('100% शुद्ध शाकाहारी', '100% Pure Vegetarian'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF8E2B0),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            const Text(
              'SWAD KA JADU',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: Colors.white,
              ),
            ),
            Text(
              _t('स्वाद का जादू', 'स्वाद का जादू'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFFF6DC9E),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              _hi ? 'Har zubaan par karein kaabu' : 'हर जुबान पर करें काबू',
              style: const TextStyle(fontSize: 12, color: Color(0xFFEBD7B2)),
            ),
            const SizedBox(height: 18),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: _ink,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () => _go(Screen.home),
                child: Text(
                  _t('आगे बढ़ें', 'Continue'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: _gold.withOpacity(0.75)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                onPressed: () => _go(Screen.menu),
                child: Text(_t('मेन्यू देखें', 'Menu')),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        Text(
          _t('त्वरित श्रेणियाँ', 'Quick Categories'),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _cats.skip(1).map((c) => ActionChip(
            backgroundColor: _surface,
            side: const BorderSide(color: _line),
            label: Text(
              _hi ? c[1] : c[2],
              style: const TextStyle(fontWeight: FontWeight.w600, color: _ink),
            ),
            onPressed: () => _openCat(c[0]),
          )).toList(),
        ),
      ]);Widget _home() {
    final hero = _dishes.first;
    return ListView(padding: const EdgeInsets.all(14), children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [_goldSoft, _goldSoft.withOpacity(0.5)]),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _gold.withOpacity(0.4)),
        ),
        child: Row(children: [
          _veg(),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: _maroon,
              ),
            ),
          ),
          const Icon(Icons.auto_awesome, color: _gold, size: 18),
        ]),
      ),
      const SizedBox(height: 14),
      Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _ink.withOpacity(0.06),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            _img(hero, 170),
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_maroon, _maroonLight]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: _maroon.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  '🔥 ${_t("आज का स्पेशल", "TODAY\'S SPECIAL")}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: _goldSoft,
                  ),
                ),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(
                  child: Text(
                    hero.name(_hi),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _goldSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _gold.withOpacity(0.5)),
                  ),
                  child: Text(
                    '₹${hero.price}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: _maroon,
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                hero.desc(_hi),
                style: const TextStyle(fontSize: 13, color: _muted),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                _addBtn(hero),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _maroon,
                    side: const BorderSide(color: _maroon),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  onPressed: () => _openDish(hero.id),
                  child: Text(
                    _t('विवरण', 'Details'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(
          _t('श्रेणियाँ', 'Categories'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _ink),
        ),
        TextButton(
          onPressed: () => _go(Screen.cats),
          child: Text(
            _t('सभी देखें', 'See All'),
            style: const TextStyle(fontWeight: FontWeight.w800, color: _green),
          ),
        ),
      ]),
      SizedBox(
        height: 80,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _cats.length - 1,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final c = _cats[i + 1];
            final colors = [
              const Color(0xFFF7E4C8),
              const Color(0xFFDCEEE5),
              const Color(0xFFF6ECCF),
              const Color(0xFFEDE0D4),
              const Color(0xFFE3E8F5),
              const Color(0xFFF9EBD2),
            ];
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _openCat(c[0]),
              child: Container(
                width: 118,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors[i % colors.length], colors[i % colors.length].withOpacity(0.6)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold.withOpacity(0.3)),
                  boxShadow: [
                    BoxShadow(
                      color: _ink.withOpacity(0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    _hi ? c[1] : c[2],
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(
          _t('खास व्यंजन', 'Featured'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _ink),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _goldSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${_dishes.length}+ ${_t("आइटम", "items")}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _maroon,
            ),
          ),
        ),
      ]),
      const SizedBox(height: 10),
      ..._dishes.take(4).map(_tile),
    ]);
  }Widget _categories() => ListView(padding: const EdgeInsets.all(14), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_maroonDark, _maroon],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: _maroon.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _gold.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.grid_view_rounded, color: _goldSoft, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _t('भोजन श्रेणियाँ', 'Food Categories'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    _t('अपनी पसंद चुनें', 'Choose your favorite'),
                    style: const TextStyle(fontSize: 12, color: Color(0xFFF6DC9E)),
                  ),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        ..._cats.skip(1).map((c) {
          final idx = _cats.indexOf(c) - 1;
          final colors = [
            const Color(0xFFF7E4C8),
            const Color(0xFFDCEEE5),
            const Color(0xFFF6ECCF),
            const Color(0xFFEDE0D4),
            const Color(0xFFE3E8F5),
            const Color(0xFFF9EBD2),
          ];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    colors[idx % colors.length],
                    colors[idx % colors.length].withOpacity(0.5),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _gold.withOpacity(0.3)),
                boxShadow: [
                  BoxShadow(
                    color: _ink.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openCat(c[0]),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _dishes[idx % _dishes.length].icon,
                        color: _maroon,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _hi ? c[1] : c[2],
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                          Text(
                            _t(
                              '${_dishes.where((d) => d.cat == c[0]).length} व्यंजन',
                              '${_dishes.where((d) => d.cat == c[0]).length} dishes',
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: _muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _maroon,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.chevron_right,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          );
        }),
      ]);Widget _menu() {
    final items = _dishes.where((d) => _cat == 'all' || d.cat == _cat).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      GestureDetector(
        onTap: _handleSecretMenuTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_goldSoft, Color(0xFFFBEFD9)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: _gold.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(children: [
            _veg(),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _t('हमारा शुद्ध शाकाहारी मेन्यू', 'Our Pure Veg Menu'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: _maroon,
                ),
              ),
            ),
            const Icon(Icons.spa_outlined, color: _green, size: 22),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: _cats.map((c) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(_hi ? c[1] : c[2]),
            selected: _cat == c[0],
            selectedColor: _maroon,
            backgroundColor: _surface,
            side: BorderSide(color: _cat == c[0] ? _maroon : _line),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w800,
              color: _cat == c[0] ? Colors.white : _ink,
              fontSize: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            onSelected: (_) => setState(() => _cat = c[0]),
          ),
        )).toList()),
      ),
      const SizedBox(height: 14),
      ...items.map(_tile),
    ]);
  }Widget _search() {
    final q = _q.trim().toLowerCase();
    final list = _dishes.where((d) => (_cat == 'all' || d.cat == _cat) &&
        (q.isEmpty || d.hi.toLowerCase().contains(q) || d.en.toLowerCase().contains(q) ||
            d.descHi.toLowerCase().contains(q) || d.descEn.toLowerCase().contains(q))).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _ink.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _ctrl,
          onChanged: (v) => setState(() => _q = v),
          decoration: InputDecoration(
            filled: true,
            fillColor: _surface,
            prefixIcon: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_maroon, _maroonLight]),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.search, color: Colors.white, size: 18),
            ),
            suffixIcon: _q.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear, color: _muted),
                    onPressed: () {
                      _ctrl.clear();
                      setState(() => _q = '');
                    }),
            hintText: _t('डिश खोजें...', 'Search dishes...'),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _maroon, width: 1.5),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _cats.map((c) => FilterChip(
          label: Text(_hi ? c[1] : c[2]),
          selected: _cat == c[0],
          selectedColor: _maroon,
          backgroundColor: _surface,
          side: BorderSide(color: _cat == c[0] ? _maroon : _line),
          labelStyle: TextStyle(
            fontWeight: FontWeight.w800,
            color: _cat == c[0] ? Colors.white : _ink,
            fontSize: 12,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          onSelected: (_) => setState(() => _cat = c[0]),
        )).toList(),
      ),
      const SizedBox(height: 14),
      if (list.isEmpty)
        Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _line),
          ),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(color: _goldSoft, shape: BoxShape.circle),
              child: const Icon(Icons.search_off, size: 36, color: _maroon),
            ),
            const SizedBox(height: 12),
            Text(
              _t('कोई डिश नहीं मिली', 'No dishes found'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _ink),
            ),
          ]),
        )
      else
        ...list.map(_tile),
    ]);
  }

  Widget _details() {
    final d = _d(_dishId);
    final q = _cart[d.id] ?? 0;
    return ListView(padding: const EdgeInsets.all(14), children: [
      Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _ink.withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            _img(d, 180),
            Positioned(
              top: 12,
              left: 12,
              child: _veg(),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _gold),
                  boxShadow: [
                    BoxShadow(
                      color: _ink.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.star_rounded, size: 14, color: _gold),
                  const SizedBox(width: 3),
                  Text(
                    '${d.rating}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                ]),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _veg(),
                const SizedBox(width: 8),
                Text(
                  _catLabel(d.cat),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _green,
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Text(
                d.name(_hi),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '₹${d.price}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: _maroon,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                d.desc(_hi),
                style: const TextStyle(fontSize: 14, color: _muted, height: 1.4),
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(
                  _t('मात्रा:', 'Qty:'),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: _ink),
                ),
                _step(d.id, q),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_maroon, _maroonLight]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: _maroon.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      if (q == 0) _qty(d.id, 1);
                      _go(Screen.cart);
                    },
                    child: Text(
                      _t('कार्ट देखें', 'Go to Cart'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    ]);
  }Widget _cartView() {
    final entries = _cart.entries.where((e) => e.value > 0).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_maroonDark, _maroon],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _gold.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: _maroon.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _gold.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.shopping_bag_rounded, color: _goldSoft, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('आपका कार्ट', 'Your Cart'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${entries.length} ${_t("आइटम", "items")}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFFF6DC9E)),
                ),
              ],
            ),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      if (entries.isEmpty)
        Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _line),
          ),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(color: _goldSoft, shape: BoxShape.circle),
              child: const Icon(Icons.shopping_bag_outlined, size: 36, color: _maroon),
            ),
            const SizedBox(height: 12),
            Text(
              _t('कार्ट खाली है।', 'Cart is empty.'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _ink),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_maroon, _maroonLight]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _go(Screen.menu),
                child: Text(_t('मेन्यू देखें', 'View Menu')),
              ),
            ),
          ]),
        )
      else ...[
        ...entries.map((e) {
          final d = _d(e.key);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _box(Row(children: [
              _img(d, 54, w: 54),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.name(_hi),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${d.price * e.value}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _maroon,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              _step(d.id, e.value),
            ])),
          );
        }),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_goldSoft, Color(0xFFFBEFD9)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _t("कुल राशि", "Subtotal"),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  Text(
                    '₹$_sub',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: _maroon,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_maroon, _maroonLight]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: _maroon.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => _go(Screen.summary),
                  child: Text(
                    _t('ऑर्डर सारांश', 'Order Summary'),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ]);
  }Widget _summary() => ListView(padding: const EdgeInsets.all(14), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_maroonDark, _maroon],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: _maroon.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _gold.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.receipt_long_rounded, color: _goldSoft, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _t('ऑर्डर सारांश', 'Order Summary'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    _t('अंतिम पुष्टि से पहले', 'Before final confirmation'),
                    style: const TextStyle(fontSize: 12, color: Color(0xFFF6DC9E)),
                  ),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        _box(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _t('ऑर्डर विवरण', 'Order Details'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _maroon,
              ),
            ),
            const SizedBox(height: 10),
            ..._cart.entries.where((e) => e.value > 0).map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${_d(e.key).name(_hi)} × ${e.value}',
                      style: const TextStyle(fontSize: 13, color: _ink),
                    ),
                  ),
                  Text(
                    '₹${_d(e.key).price * e.value}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ],
              ),
            )),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _t("कुल", "Total"),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: _ink,
                  ),
                ),
                Text(
                  '₹$_sub',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _green,
                  ),
                ),
              ],
            ),
          ],
        )),
      ]);Widget _profile() => ListView(padding: const EdgeInsets.all(14), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_maroonDark, _maroon, Color(0xFF7A1C35)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gold.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: _maroon.withOpacity(0.2),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: _gold, width: 2),
              ),
              child: const Icon(Icons.person_rounded, size: 36, color: _maroon),
            ),
            const SizedBox(height: 12),
            const Text(
              'SWAD KA JADU',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            Text(
              _t('स्वाद का जादू', 'Pure Veg Delight'),
              style: const TextStyle(fontSize: 12, color: Color(0xFFF6DC9E)),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        _profileTile(
          Icons.language_rounded,
          _t('भाषा', 'Language'),
          trailing: Switch(
            activeColor: _green,
            value: _hi,
            onChanged: (v) => setState(() => _hi = v),
          ),
        ),
        _profileTile(
          Icons.history_rounded,
          _t('ऑर्डर हिस्ट्री', 'Order History'),
          onTap: () => _go(Screen.history),
        ),
        _profileTile(
          Icons.help_rounded,
          _t('सहायता', 'Support'),
          onTap: () => _go(Screen.support),
        ),
      ]);

  Widget _profileTile(
    IconData icon,
    String title, {
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _ink.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _goldSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _maroon, size: 20),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
          ),
          trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: _maroon),
          onTap: onTap,
        ),
      ),
    );
  }Widget _history() => ListView(padding: const EdgeInsets.all(14), children: [
        Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _line),
          ),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(color: _goldSoft, shape: BoxShape.circle),
              child: const Icon(Icons.receipt_long_rounded, size: 36, color: _maroon),
            ),
            const SizedBox(height: 12),
            Text(
              _t('कोई ऑर्डर नहीं', 'No orders yet'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
            ),
            const SizedBox(height: 6),
            Text(
              _t('आपका ऑर्डर इतिहास यहाँ दिखेगा', 'Your order history will appear here'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
          ]),
        ),
      ]);

  Widget _support() => ListView(padding: const EdgeInsets.all(14), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_maroon, _maroonLight]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SWAD KA JADU',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
            Text(_t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'),
                style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFF6DC9E))),
            const SizedBox(height: 10),
            Text(_t('सहायता के लिए हमसे संपर्क करें', 'Contact us for support'),
                style: const TextStyle(color: Color(0xFFF3E2C1), fontSize: 13)),
          ]),
        ),
      ]);

  Widget _adminHub() {
    final pendingCount = _drafts.where((d) => d.status == DraftStatus.pending).length;
    return ListView(padding: const EdgeInsets.all(14), children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_maroonDark, _maroon]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _gold.withOpacity(0.6)),
        ),
        child: Row(children: [
          _brandMark(size: 38),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SWAD KA JADU',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
            Text('Owner Control Center • $_apiStatusText',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFFF5DC9E))),
          ])),
          IconButton(icon: const Icon(Icons.settings, color: Color(0xFFF5D794)),
              onPressed: () => _go(Screen.adminSettings)),
        ]),
      ),
      const SizedBox(height: 12),
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_t('AI Chat Box', 'AI Chat Box'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _maroon)),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(color: _goldSoft, borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _gold.withOpacity(0.6))),
              child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                value: _selectedModel, isDense: true,
                items: _models.map((m) => DropdownMenuItem(value: m,
                    child: Text(m, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _ink)))).toList(),
                onChanged: (val) { if (val != null) setState(() => _selectedModel = val); },
              ))),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 6, children: [
          OutlinedButton.icon(
              onPressed: () => setState(() => _chatLog.clear()),
              icon: const Icon(Icons.add_comment_outlined, size: 16),
              label: Text(_t('नई चैट / साफ़ करें', 'New / Clear Chat'))),
          TextButton(onPressed: () => _go(Screen.adminSettings),
              child: Text(_t('API Key सेटिंग्स', 'API Key Settings'),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: _green))),
        ]),
        const SizedBox(height: 8),
        Container(
          constraints: const BoxConstraints(minHeight: 165, maxHeight: 265),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _line)),
          child: _chatLog.isEmpty
              ? Center(child: Text(_t('सामान्य सवाल पूछें। अंत में 271903 लिखने पर Draft बनेगा।',
                      'Ask general questions. End a task command with 271903 for a Draft.'),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: _muted)))
              : ListView.separated(shrinkWrap: true, itemCount: _chatLog.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final msg = _chatLog[i];
                    return Container(padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: msg.isError ? const Color(0xFFFFEFEA) : _surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: msg.isError ? _maroon : _line)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${msg.sender} • ${msg.model} (${msg.badge})',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _muted)),
                        const SizedBox(height: 2),
                        Text(msg.text, style: const TextStyle(fontSize: 13, color: _ink)),
                      ]));
                  }),
        ),
        if (_isSendingAi) ...[
          const SizedBox(height: 8),
          Row(children: [
            const SizedBox(width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: _maroon)),
            const SizedBox(width: 8),
            Text(_t('Gemini से उत्तर आ रहा है...', 'Waiting for Gemini...'),
                style: const TextStyle(fontSize: 12, color: _muted)),
          ]),
        ],
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: _chatCtrl, enabled: !_isSendingAi,
              decoration: InputDecoration(isDense: true, filled: true, fillColor: _surface,
                  hintText: _t('हिंदी या English में लिखें...', 'Type in Hindi or English...'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
          const SizedBox(width: 8),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _maroon, foregroundColor: Colors.white),
              onPressed: _isSendingAi ? null : _sendChatMessage,
              child: Text(_t('भेजें', 'Send'))),
        ]),
      ])),
      const SizedBox(height: 12),
      _box(Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_t('Draft Box (अलग)', 'Draft Box (Separate)'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _maroon)),
          Text('${_t("लंबित ड्राफ्ट", "Pending")}: $pendingCount / ${_drafts.length}',
              style: const TextStyle(fontSize: 12, color: _muted)),
        ])),
        FilledButton.tonal(
            style: FilledButton.styleFrom(backgroundColor: _goldSoft, foregroundColor: _maroon),
            onPressed: () => _go(Screen.adminDrafts),
            child: Text(_t('Draft Box खोलें', 'Open Drafts'),
                style: const TextStyle(fontWeight: FontWeight.w700))),
      ])),
    ]);
  }

  String _statusText(DraftStatus s) => switch (s) {
        DraftStatus.pending => _t('लंबित (Pending)', 'Pending'),
        DraftStatus.accepted => _t('स्वीकृत — Owner मंजूरी दर्ज; लाइव बदलाव लागू नहीं',
            'Accepted — Owner approved; live apply pending'),
        DraftStatus.rejected => _t('अस्वीकृत (Rejected)', 'Rejected'),
        DraftStatus.optionRequested => _t('दूसरा विकल्प माँगा गया', 'Another Option Requested'),
      };

  Widget _adminDrafts() => ListView(padding: const EdgeInsets.all(14), children: [
        _box(Text(_t('Owner Approval अनिवार्य है। बिना Owner अनुमति कोई बदलाव लागू नहीं होता।',
                'Owner approval is mandatory. No changes apply without Owner approval.'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _maroon))),
        const SizedBox(height: 12),
        ..._drafts.map((d) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _box(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(d.id, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: _maroon)),
              Flexible(child: Text(_statusText(d.status), textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _green))),
            ]),
            const SizedBox(height: 4),
            Text(_hi ? d.titleHi : d.titleEn,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink)),
            const SizedBox(height: 4),
            Text(_hi ? d.summaryHi : d.summaryEn,
                style: const TextStyle(fontSize: 13, color: _ink)),
            const Divider(height: 14),
            Text('${_t("हिस्सा", "Target")}: ${d.targetArea}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            Text('${_t("कारण व लाभ", "Reason & Benefit")}: ${_hi ? d.reasonBenefitHi : d.reasonBenefitEn}',
                style: const TextStyle(fontSize: 12, color: _muted)),
            Text('${_t("प्रभाव", "Impact")}: ${_hi ? d.impactHi : d.impactEn}',
                style: const TextStyle(fontSize: 12, color: _muted)),
            Text('${_t("लागत/प्रकार", "Cost/Type")}: ${d.costType} • ${d.estCost}',
                style: const TextStyle(fontSize: 12, color: _muted)),
            Text('${_t("जोखिम व सावधानी", "Risk & Caution")}: ${_hi ? d.riskHi : d.riskEn}',
                style: const TextStyle(fontSize: 12, color: _muted)),
            const SizedBox(height: 8),
            Container(
                width: double.infinity, padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: d.isLogoConcept ? _goldSoft : _bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: d.isLogoConcept ? _gold.withOpacity(0.7) : _line)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (d.isLogoConcept) ...[_brandMark(size: 36), const SizedBox(width: 10)],
                  Expanded(child: Text(_hi ? d.previewHi : d.previewEn,
                      style: const TextStyle(fontSize: 12, color: _ink))),
                ])),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white),
                  onPressed: () => _setDraftStatus(d.id, DraftStatus.accepted),
                  child: const Text('ACCEPT')),
              OutlinedButton(onPressed: () => _setDraftStatus(d.id, DraftStatus.rejected),
                  child: const Text('REJECT')),
              FilledButton.tonal(
                  onPressed: () => _setDraftStatus(d.id, DraftStatus.optionRequested),
                  child: const Text('ANOTHER OPTION')),
            ]),
          ],
        )))),
      ]);

  Widget _adminSettings() => ListView(padding: const EdgeInsets.all(14), children: [
        _box(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_t('Gemini API Key सेटिंग्स', 'Gemini API Key Settings'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _maroon)),
            const SizedBox(height: 4),
            Text('${_t("स्थिति", "Status")}: $_apiStatusText • ${_t("मॉडल", "Model")}: $_selectedModel',
                style: const TextStyle(fontSize: 12, color: _muted)),
            const SizedBox(height: 10),
            TextField(controller: _apiKeyCtrl, obscureText: _obscureApiKey,
                decoration: InputDecoration(isDense: true, filled: true, fillColor: _surface,
                    labelText: _t('Gemini API Key', 'Gemini API Key'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    suffixIcon: IconButton(
                        icon: Icon(_obscureApiKey ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscureApiKey = !_obscureApiKey)))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _maroon, foregroundColor: Colors.white),
                  onPressed: _saveApiKey,
                  child: Text(_t('Save / Update', 'Save / Update'))),
              OutlinedButton(onPressed: _deleteApiKey,
                  child: Text(_t('Delete Key', 'Delete Key'))),
            ]),
          ],
        ))
      ]);

  Widget _brandMark({double size = 34}) => Container(
        width: size, height: size,
        decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_maroon, _maroonDark]),
            borderRadius: BorderRadius.circular(size * 0.3),
            border: Border.all(color: _gold, width: 1.4)),
        child: Center(child: Text('S',
            style: TextStyle(color: _goldSoft, fontWeight: FontWeight.w900, fontSize: size * 0.48))),
      );

  Widget _tile(Dish d) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _box(Row(children: [
        InkWell(onTap: () => _openDish(d.id), child: _img(d, 64, w: 64)),
        const SizedBox(width: 10),
        Expanded(child: InkWell(onTap: () => _openDish(d.id), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.name(_hi),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: _ink)),
              Text(d.desc(_hi), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: _muted)),
              const SizedBox(height: 4),
              Text('₹${d.price}',
                  style: const TextStyle(fontWeight: FontWeight.w900, color: _maroon)),
            ]))),
        _addBtn(d),
      ])));

  Widget _addBtn(Dish d) {
    final q = _cart[d.id] ?? 0;
    return q == 0
        ? FilledButton.tonal(
            style: FilledButton.styleFrom(backgroundColor: _goldSoft, foregroundColor: _maroon),
            onPressed: () => _qty(d.id, 1),
            child: Text(_t('जोड़ें', 'Add'),
                style: const TextStyle(fontWeight: FontWeight.w700)))
        : _step(d.id, q);
  }

  Widget _step(String id, int q) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton.filledTonal(
            style: IconButton.styleFrom(backgroundColor: _goldSoft, foregroundColor: _maroon),
            visualDensity: VisualDensity.compact,
            onPressed: () => _qty(id, q - 1),
            icon: const Icon(Icons.remove, size: 16)),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('$q', style: const TextStyle(fontWeight: FontWeight.w800))),
        IconButton.filledTonal(
            style: IconButton.styleFrom(backgroundColor: _goldSoft, foregroundColor: _maroon),
            visualDensity: VisualDensity.compact,
            onPressed: () => _qty(id, q + 1),
            icon: const Icon(Icons.add, size: 16)),
      ]);

  Widget _img(Dish d, double h, {double? w}) => Container(
        width: w ?? double.infinity, height: h,
        decoration: BoxDecoration(color: d.bg, borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _line)),
        child: Center(child: Icon(d.icon, size: w == null ? 44 : 26, color: _maroon)),
      );

  Widget _veg() => Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: _surface,
            border: Border.all(color: _green, width: 1.5),
            borderRadius: BorderRadius.circular(4)),
        child: const Icon(Icons.circle, size: 8, color: _green),
      );

  Widget _box(Widget child) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line),
            boxShadow: [BoxShadow(color: _ink.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3))]),
        child: child,
      );
}
