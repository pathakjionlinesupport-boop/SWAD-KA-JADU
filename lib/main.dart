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
  const ChatEntry({required this.sender, required this.text,
      required this.model, required this.badge, this.isError = false});
}

class DraftItem {
  final String id, titleHi, titleEn, summaryHi, summaryEn, targetArea;
  final String reasonBenefitHi, reasonBenefitEn, impactHi, impactEn;
  final String costType, estCost, riskHi, riskEn, previewHi, previewEn;
  final DraftStatus status;
  final bool isLogoConcept;
  const DraftItem({required this.id, required this.titleHi,
      required this.titleEn, required this.summaryHi,
      required this.summaryEn, required this.targetArea,
      required this.reasonBenefitHi, required this.reasonBenefitEn,
      required this.impactHi, required this.impactEn,
      required this.costType, required this.estCost,
      required this.riskHi, required this.riskEn,
      required this.previewHi, required this.previewEn,
      this.status = DraftStatus.pending, this.isLogoConcept = false});
  DraftItem copyWith({DraftStatus? status, String? previewHi,
      String? previewEn}) =>
      DraftItem(id: id, titleHi: titleHi, titleEn: titleEn,
          summaryHi: summaryHi, summaryEn: summaryEn,
          targetArea: targetArea, reasonBenefitHi: reasonBenefitHi,
          reasonBenefitEn: reasonBenefitEn, impactHi: impactHi,
          impactEn: impactEn, costType: costType, estCost: estCost,
          riskHi: riskHi, riskEn: riskEn,
          previewHi: previewHi ?? this.previewHi,
          previewEn: previewEn ?? this.previewEn,
          status: status ?? this.status, isLogoConcept: isLogoConcept);
}class SwadApp extends StatefulWidget {
  const SwadApp({super.key});
  @override
  State<SwadApp> createState() => _SwadAppState();
}

class _SwadAppState extends State<SwadApp> {
  static const _bg = Color(0xFFF5F7F2);
  static const _surface = Colors.white;
  static const _maroon = Color(0xFF174A35);
  static const _maroonDark = Color(0xFF0D3022);
  static const _maroonLight = Color(0xFF286B4A);
  static const _green = Color(0xFF1F6B45);
  static const _gold = Color(0xFFD6A64F);
  static const _goldSoft = Color(0xFFF8EFD9);
  static const _ink = Color(0xFF18251E);
  static const _muted = Color(0xFF66736B);
  static const _line = Color(0xFFE0E8E1);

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
      id: 'DRF-01',
      titleHi: 'होम बैनर में मौसमी शाकाहारी हाइलाइट',
      titleEn: 'Seasonal Veg Highlight on Home Banner',
      summaryHi: 'होम स्क्रीन पर ताज़ा शाकाहारी व्यंजन हाइलाइट कार्ड का लेआउट प्रस्ताव।',
      summaryEn: 'Proposed layout note for seasonal vegetarian dish highlight on Home.',
      targetArea: 'Home Screen / UI Layout',
      reasonBenefitHi: 'ग्राहक को मुख्य शाकाहारी विकल्प जल्दी दिखेंगे।',
      reasonBenefitEn: 'Helps customers spot featured veg dishes quickly.',
      impactHi: 'होम स्क्रीन पर दृश्य स्पष्टता बढ़ सकती है।',
      impactEn: 'May improve visual clarity on Home screen.',
      costType: 'Free / Open Source',
      estCost: '₹0',      riskHi: 'बिना Owner मंजूरी के कोई बदलाव लागू नहीं होगा।',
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
  ];

  @override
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
  }  File get _keyFile =>
      File('${Directory.systemTemp.path}/skj_gemini_api_key.txt');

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
        setState(() => _apiStatusText =
            _t('API Key सेव नहीं है', 'API Key not saved'));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _apiStatusText =
            '${_t("स्टोरेज त्रुटि", "Storage error")}: $e');
      }
    }
  }

  Future<void> _saveApiKey() async {
    final key = _apiKeyCtrl.text.trim();
    if (key.isEmpty) {
      setState(() => _apiStatusText =
          _t('कृपया मान्य API Key डालें', 'Please enter a valid API Key'));
      return;
    }
    try {
      await _keyFile.writeAsString(key, flush: true);
      if (!mounted) return;
      setState(() {
        _savedApiKey = key;
        _obscureApiKey = true;
        _apiStatusText = _t(
            'API Key सुरक्षित रूप से सेव हो गई', 'API Key saved locally');
      });
    } catch (e) {
      if (mounted) {
        setState(() => _apiStatusText =
            '${_t("सेव करने में त्रुटि", "Save failed")}: $e');
      }
    }
  }  Future<void> _deleteApiKey() async {
    try {
      if (await _keyFile.exists()) await _keyFile.delete();
      if (!mounted) return;
      setState(() {
        _savedApiKey = '';
        _apiKeyCtrl.clear();
        _apiStatusText = _t('API Key हटा दी गई है', 'API Key deleted');
      });
    } catch (e) {
      if (mounted) {
        setState(() => _apiStatusText =
            '${_t("हटाने में त्रुटि", "Delete failed")}: $e');
      }
    }
  }

  String _t(String h, String e) => _hi ? h : e;

  String _catLabel(String id) {
    final c = _cats.firstWhere((x) => x[0] == id, orElse: () => _cats[0]);
    return _hi ? c[1] : c[2];
  }

  Dish _d(String id) =>
      _dishes.firstWhere((x) => x.id == id, orElse: () => _dishes[0]);

  int get _cnt => _cart.values.fold(0, (a, b) => a + (b > 0 ? b : 0));

  int get _sub => _cart.entries.fold(
      0, (s, e) => s + (e.value > 0 ? _d(e.key).price * e.value : 0));

  bool get _isAdminScreen =>
      _scr == Screen.adminHub ||
      _scr == Screen.adminDrafts ||
      _scr == Screen.adminSettings;

  void _qty(String id, int v) => setState(() {
        if (v <= 0) {
          _cart.remove(id);
        } else {
          _cart[id] = v;
        }
      });

  void _go(Screen s) => setState(() {
        _scr = s;
        if (s != Screen.menu) _secretTapCount = 0;
      });

  void _openCat(String id) => setState(() {
        _cat = id;
        _scr = Screen.menu;
        _secretTapCount = 0;
      });  void _openDish(String id) => setState(() {
        _dishId = id;
        _scr = Screen.details;
        _secretTapCount = 0;
      });

  void _handleSecretMenuTap() => setState(() {
        _secretTapCount += 1;
        if (_secretTapCount >= 7) {
          _secretTapCount = 0;
          _scr = Screen.adminHub;
        }
      });

  bool _hasTrailingDraftCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (!trimmed.endsWith('271903')) return false;
    final before =
        trimmed.substring(0, trimmed.length - '271903'.length).trim();
    if (before.isEmpty) return false;
    return !RegExp(r'[0-9A-Za-z\u0966-\u096F]')
        .hasMatch(before[before.length - 1]);
  }

  String _stripTrailingDraftCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (!_hasTrailingDraftCode(trimmed)) return trimmed;
    return trimmed
        .substring(0, trimmed.length - '271903'.length)
        .replaceFirst(RegExp(r'[\s\-–—:|/]+$'), '')
        .trim();
  }

  bool _isLogoRequest(String commandText) {
    final lower = commandText.toLowerCase();
    return lower.contains('logo') ||
        commandText.contains('लोगो') ||
        lower.contains('emblem') ||
        lower.contains('monogram');
  }

  Future<String> _callGeminiApi({
    required String apiKey,
    required String model,
    required String prompt,
  }) async {
    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.postUrl(uri)
        ..headers.contentType = ContentType.json
        ..headers.set('x-goog-api-key', apiKey);
      req.add(utf8.encode(jsonEncode({
        'contents': [
          {'parts': [{'text': prompt}]}
        ]
      })));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('HTTP ${res.statusCode}: $body');
      }        throw HttpException('HTTP ${res.statusCode}: $body');
      }
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final candidates = decoded['candidates'];
        if (candidates is List && candidates.isNotEmpty) {
          final parts = candidates.first['content']?['parts'];
          if (parts is List &&
              parts.isNotEmpty &&
              parts.first['text'] is String) {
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
      if (msg.contains('400') ||
          msg.contains('401') ||
          msg.contains('403') ||
          msg.contains('API_KEY')) {
        return _t(
            'API Key या अनुरोध त्रुटि: Settings में API Key और मॉडल ($_selectedModel) जांचें।',
            'API Key or request error: Check API Key in Settings and model ($_selectedModel).');
      }
      if (msg.contains('404')) {
        return _t(
            'मॉडल उपलब्ध नहीं मिला ($_selectedModel): कोई मनगढ़ंत मॉडल नहीं जोड़ा गया है।',
            'Model not found ($_selectedModel): No unverified model was substituted.');
      }
      return '${_t("API त्रुटि", "API Error")}: $msg';
    }
    return '${_t("त्रुटि", "Error")}: $err';
  }  Future<void> _sendChatMessage() async {
    final raw = _chatCtrl.text.trim();
    if (raw.isEmpty || _isSendingAi) return;
    final shouldCreateDraft = _hasTrailingDraftCode(raw);
    final cleanCommand =
        shouldCreateDraft ? _stripTrailingDraftCode(raw) : raw;
    final logoRequested =
        shouldCreateDraft && _isLogoRequest(cleanCommand);

    setState(() {
      _chatLog.add(ChatEntry(
          sender: 'Owner',
          text: raw,
          model: _selectedModel,
          badge: shouldCreateDraft ? 'Draft Command' : 'Chat'));
      _chatCtrl.clear();
    });

    if (_savedApiKey.trim().isEmpty) {
      setState(() {
        _apiStatusText = _t('API Key सेव नहीं है', 'API Key not saved');
        _chatLog.add(ChatEntry(
            sender: 'System',
            text: _t(
                'कृपया पहले Settings में जाकर Gemini API Key डालें और Save करें।',
                'Please open Settings and save your Gemini API Key first.'),
            model: _selectedModel,
            badge: 'Key Missing',
            isError: true));
      });
      return;
    }

    setState(() {
      _isSendingAi = true;
      _apiStatusText = _t('कनेक्ट हो रहा है...', 'Connecting...');
    });

    try {
      final promptToSend = logoRequested
          ? 'Give only 3 short visual emblem layout ideas (max 40 words total, no recipe) for SWAD KA JADU pure veg brand.'
          : shouldCreateDraft
              ? 'Owner requested a draft proposal for SWAD-KA-JADU (Pure Veg app). Summarize this task clearly in concise points: $cleanCommand'
              : cleanCommand;

      final reply = await _callGeminiApi(
          apiKey: _savedApiKey,
          model: _selectedModel,
          prompt: promptToSend);

      if (!mounted) return;
      DraftItem? createdDraft;

      if (shouldCreateDraft) {
        _draftCounter += 1;
        final noteHi = logoRequested
            ? '\n[क्षमता सूचना: वर्तमान टेक्स्ट मॉडल ($_selectedModel) व बिना इमेज API के वास्तविक बाइनरी इमेज फ़ाइल उपलब्ध नहीं है; टेक्स्ट को अंतिम लोगो नहीं माना गया है। केवल UI आइकन/बैज कॉन्सेप्ट प्रीव्यू Draft Box में रखा गया है।]'
            : '';
        final noteEn = logoRequested
            ? '\n[Capability note: Real image/raster generation API is not attached to $_selectedModel; text is not presented as a final image file. UI emblem concept preview is queued in Draft Box.]'
            : '';        createdDraft = DraftItem(
          id: 'DRF-0$_draftCounter',
          titleHi: logoRequested
              ? 'SWAD KA JADU लोगो कॉन्सेप्ट (UI Badge Preview)'
              : cleanCommand,
          titleEn: logoRequested
              ? 'SWAD KA JADU Logo Concept (UI Badge Preview)'
              : cleanCommand,
          summaryHi: '$reply$noteHi',
          summaryEn: '$reply$noteEn',
          targetArea: logoRequested
              ? 'Brand Emblem / UI Preview (Image API Not Attached)'
              : 'SWAD-KA-JADU App (Owner Review)',
          reasonBenefitHi:
              'Owner के आदेश (271903) के अनुसार प्रस्ताव तैयार किया गया।',
          reasonBenefitEn:
              'Draft prepared per Owner command ending with 271903.',
          impactHi:
              'Owner की ACCEPT स्वीकृति मिलने तक कोई बदलाव लागू नहीं होगा।',
          impactEn:
              'No change applies until Owner clicks ACCEPT.',
          costType: 'Free / Open Source',
          estCost: '₹0',
          riskHi: logoRequested
              ? 'वास्तविक इमेज जनरेशन क्षमता इस चरण में उपलब्ध नहीं है; टेक्स्ट को लोगो न मानें।'
              : 'बिना Owner अनुमति कोई बदलाव प्रकाशित नहीं होगा।',
          riskEn: logoRequested
              ? 'Real image generation is not available here; do not treat text as final logo.'
              : 'Nothing is published without Owner approval.',
          previewHi: logoRequested
              ? 'Emblem Concept: Royal Maroon + Deep Green + Gold Pure Veg Badge (UI Concept Only)'
              : reply,
          previewEn: logoRequested
              ? 'Emblem Concept: Royal Maroon + Deep Green + Gold Pure Veg Badge (UI Concept Only)'
              : reply,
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
          badge: logoRequested
              ? 'Logo Concept Draft'
              : (shouldCreateDraft ? 'Draft Created' : 'Live Reply'),
        ));
      });
    } catch (e) {
      if (!mounted) return;
      final friendly = _classifyError(e);
      setState(() {
        _apiStatusText = _t('कनेक्शन त्रुटि', 'Connection Error');
        _chatLog.add(ChatEntry(
            sender: 'System',
            text: friendly,
            model: _selectedModel,
            badge: 'Error',
            isError: true));
      });
    } finally {
      if (mounted) setState(() => _isSendingAi = false);
    }
  }  void _setDraftStatus(String draftId, DraftStatus nextStatus) =>
      setState(() {
        final idx = _drafts.indexWhere((d) => d.id == draftId);
        if (idx == -1) return;
        final item = _drafts[idx];
        _drafts[idx] = nextStatus == DraftStatus.optionRequested
            ? item.copyWith(
                status: nextStatus,
                previewHi:
                    '${item.previewHi}\n[दूसरा विकल्प माँगा गया — Owner समीक्षा हेतु लंबित]',
                previewEn:
                    '${item.previewEn}\n[Another option requested — Pending Owner review]')
            : item.copyWith(status: nextStatus);
      });

  int _tab() {
    if (_scr == Screen.cats) return 1;
    if (_scr == Screen.menu ||
        _scr == Screen.search ||
        _scr == Screen.details) return 2;
    if (_scr == Screen.cart || _scr == Screen.summary) return 3;
    if (_scr == Screen.profile ||
        _scr == Screen.history ||
        _scr == Screen.support) return 4;
    return 0;
  }

  @override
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
          bottomNavigationBar:
              _isAdminScreen ? null : _customerBottomNav(),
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
                  _t('स्वाद का जादू • शुद्ध शाकाहारी',
                      'स्वाद का जादू • Pure Veg'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
        ]),        actions: [
          IconButton(
            tooltip: _t('ड्राफ्ट बॉक्स', 'Draft Box'),
            onPressed: () => _go(Screen.adminDrafts),
            icon: const Icon(Icons.inbox_outlined, color: Colors.white),
          ),
          IconButton(
            tooltip: _t('सेटिंग्स', 'Settings'),
            onPressed: () => _go(Screen.adminSettings),
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
          ),
          const SizedBox(width: 4),
        ],
      );

  Widget _brandMark({double size = 44}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: _maroon,
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(color: _gold, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: _maroon.withOpacity(0.16),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(
          Icons.restaurant,
          color: _gold,
          size: size * 0.58,
        ),
      );

  Widget _body() {
    switch (_scr) {
      case Screen.welcome:
        return _welcomePage();
      case Screen.home:
        return _homePage();
      case Screen.cats:
        return _categoriesPage();
      case Screen.menu:
        return _menuPage();
      case Screen.search:
        return _searchPage();
      case Screen.details:
        return _detailsPage();
      case Screen.cart:
        return _cartPage();
      case Screen.summary:
        return _summaryPage();
      case Screen.profile:
        return _profilePage();
      case Screen.history:
        return _historyPage();
      case Screen.support:
        return _supportPage();
      case Screen.adminHub:
        return _adminHubPage();
      case Screen.adminDrafts:
        return _adminDraftsPage();
      case Screen.adminSettings:
        return _adminSettingsPage();
    }
  }        actions: [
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
          onPressed: () => _go(
              _scr == Screen.adminHub ? Screen.menu : Screen.adminHub),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text(
                'SWAD KA JADU',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _gold,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'OWNER',
                  style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: _ink),
                ),
              ),
            ]),
            Text(
              _scr == Screen.adminDrafts
                  ? _t('ड्राफ्ट बॉक्स', 'Draft Box')
                  : _scr == Screen.adminSettings
                      ? _t('Admin Settings', 'Admin Settings')
                      : _t('Owner Control Center', 'Owner Control Center'),
              style:
                  const TextStyle(fontSize: 11, color: Color(0xFFF3E2C1)),
            ),
          ],
        ),  Widget _customerBottomNav() => NavigationBar(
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
            selectedIcon:
                const Icon(Icons.restaurant_menu, color: _maroon),
            label: _t('मेन्यू', 'Menu'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_bag_outlined),
            selectedIcon:
                const Icon(Icons.shopping_bag, color: _maroon),
            label: '${_t("कार्ट", "Cart")} ($_cnt)',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person, color: _maroon),
            label: _t('प्रोफाइल', 'Profile'),
          ),
        ],
      );
