import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

void main() => runApp(const SwadApp());

enum Screen {
  welcome,
  home,
  cats,
  menu,
  search,
  details,
  cart,
  summary,
  profile,
  history,
  support,
  adminHub,
  adminDrafts,
  adminSettings,
}

enum DraftStatus { pending, accepted, rejected, optionRequested }

class Dish {
  final String id, cat, hi, en, descHi, descEn;
  final int price;
  final IconData icon;
  final Color bg;
  const Dish(this.id, this.cat, this.hi, this.en, this.price, this.descHi,
      this.descEn, this.icon, this.bg);
  String name(bool h) => h ? hi : en;
  String desc(bool h) => h ? descHi : descEn;
}

class ChatEntry {
  final String sender, text, model, badge;
  final bool isError;
  const ChatEntry({
    required this.sender,
    required this.text,
    required this.model,
    required this.badge,
    this.isError = false,
  });
}

class DraftItem {
  final String id, titleHi, titleEn, summaryHi, summaryEn, targetArea;
  final String reasonBenefitHi, reasonBenefitEn, impactHi, impactEn;
  final String costType, estCost, riskHi, riskEn, previewHi, previewEn;
  final DraftStatus status;

  const DraftItem({
    required this.id,
    required this.titleHi,
    required this.titleEn,
    required this.summaryHi,
    required this.summaryEn,
    required this.targetArea,
    required this.reasonBenefitHi,
    required this.reasonBenefitEn,
    required this.impactHi,
    required this.impactEn,
    required this.costType,
    required this.estCost,
    required this.riskHi,
    required this.riskEn,
    required this.previewHi,
    required this.previewEn,
    this.status = DraftStatus.pending,
  });

  DraftItem copyWith({
    DraftStatus? status,
    String? previewHi,
    String? previewEn,
  }) =>
      DraftItem(
        id: id,
        titleHi: titleHi,
        titleEn: titleEn,
        summaryHi: summaryHi,
        summaryEn: summaryEn,
        targetArea: targetArea,
        reasonBenefitHi: reasonBenefitHi,
        reasonBenefitEn: reasonBenefitEn,
        impactHi: impactHi,
        impactEn: impactEn,
        costType: costType,
        estCost: estCost,
        riskHi: riskHi,
        riskEn: riskEn,
        previewHi: previewHi ?? this.previewHi,
        previewEn: previewEn ?? this.previewEn,
        status: status ?? this.status,
      );
}

class SwadApp extends StatefulWidget {
  const SwadApp({super.key});
  @override
  State<SwadApp> createState() => _SwadAppState();
}

class _SwadAppState extends State<SwadApp> {
  static const _bg = Color(0xFFFAF7F2);
  static const _crimson = Color(0xFFB83B14);
  static const _gold = Color(0xFFD9822B);
  static const _green = Color(0xFF1B5E20);
  static const _ink = Color(0xFF1F1A17);
  static const _muted = Color(0xFF635952);
  static const _line = Color(0xFFE5DDD2);

  static const String _defaultModel = 'gemini-3.5-flash-lite';
  static const List<String> _models = [_defaultModel];

  bool _hi = true;
  Screen _scr = Screen.welcome;
  String _cat = 'all', _dishId = '1', _q = '';
  String _selectedModel = _defaultModel;
  int _secretTapCount = 0;

  String _savedApiKey = '';
  bool _obscureApiKey = true;
  bool _isSendingAi = false;
  String _apiStatusText = 'API Key not saved';
  int _draftCounter = 2;

  final Map<String, int> _cart = {'1': 1, '5': 1};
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
      estCost: '₹0',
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
        'शाही ग्रेवी में पनीर व नान।', 'Paneer curry with butter naan.',
        Icons.soup_kitchen, Color(0xFFF8D8B8)),
    Dish('2', 'breakfast', 'आलू प्याज़ पराठा', 'Aloo Pyaz Paratha', 120,
        'दही व अचार के साथ गरम पराठा।', 'Spiced paratha with curd.',
        Icons.breakfast_dining, Color(0xFFFCE4BE)),
    Dish('3', 'fast', 'क्रिस्पी वेज बर्गर', 'Crispy Veg Burger', 145,
        'करारी वेज पैटी व ताज़ा सलाद।', 'Crisp veg patty & greens.',
        Icons.lunch_dining, Color(0xFFFAEAAC)),
    Dish('4', 'snacks', 'खस्ता समोसा (2 pcs)', 'Crispy Samosa (2 pcs)', 60,
        'चटनी के साथ सुनहरा समोसा।', 'Golden samosa with chutney.',
        Icons.bakery_dining, Color(0xFFEBD7C8)),
    Dish('5', 'chinese', 'वेज हक्का नूडल्स', 'Veg Hakka Noodles', 160,
        'ताज़ा सब्ज़ियों संग नूडल्स।', 'Wok-tossed veg noodles.',
        Icons.ramen_dining, Color(0xFFD5DCF4)),
    Dish('6', 'south', 'मसाला डोसा व सांबर', 'Masala Dosa & Sambar', 135,
        'करारा डोसा, सांबर व चटनी।', 'Crisp dosa with sambar.',
        Icons.restaurant, Color(0xFFCBE8E2)),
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
  }

  File get _keyFile =>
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
        setState(() {
          _apiStatusText = _t('API Key सेव नहीं है', 'API Key not saved');
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _apiStatusText = '${_t("स्टोरेज त्रुटि", "Storage error")}: $e';
      });
    }
  }

  Future<void> _saveApiKey() async {
    final key = _apiKeyCtrl.text.trim();
    if (key.isEmpty) {
      setState(() {
        _apiStatusText =
            _t('कृपया मान्य API Key डालें', 'Please enter a valid API Key');
      });
      return;
    }
    try {
      await _keyFile.writeAsString(key, flush: true);
      if (!mounted) return;
      setState(() {
        _savedApiKey = key;
        _obscureApiKey = true;
        _apiStatusText =
            _t('API Key सुरक्षित रूप से सेव हो गई', 'API Key saved locally');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _apiStatusText = '${_t("सेव करने में त्रुटि", "Save failed")}: $e';
      });
    }
  }

  Future<void> _deleteApiKey() async {
    try {
      if (await _keyFile.exists()) {
        await _keyFile.delete();
      }
      if (!mounted) return;
      setState(() {
        _savedApiKey = '';
        _apiKeyCtrl.clear();
        _apiStatusText =
            _t('API Key हटा दी गई है', 'API Key deleted');
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _apiStatusText = '${_t("हटाने में त्रुटि", "Delete failed")}: $e';
      });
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
      });

  void _openDish(String id) => setState(() {
        _dishId = id;
        _scr = Screen.details;
        _secretTapCount = 0;
      });

  void _handleSecretMenuTap() {
    setState(() {
      _secretTapCount += 1;
      if (_secretTapCount >= 7) {
        _secretTapCount = 0;
        _scr = Screen.adminHub;
      }
    });
  }

  bool _hasTrailingDraftCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (!trimmed.endsWith('271903')) return false;
    final before = trimmed.substring(0, trimmed.length - '271903'.length).trim();
    if (before.isEmpty) return false;
    final lastChar = before[before.length - 1];
    return !RegExp(r'[0-9A-Za-z\u0966-\u096F]').hasMatch(lastChar);
  }

  String _stripTrailingDraftCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (!_hasTrailingDraftCode(trimmed)) return trimmed;
    return trimmed
        .substring(0, trimmed.length - '271903'.length)
        .replaceFirst(RegExp(r'[\s\-–—:|/]+$'), '')
        .trim();
  }

  Future<String> _callGeminiApi({
    required String apiKey,
    required String model,
    required String prompt,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.headers.set('x-goog-api-key', apiKey);
      req.add(utf8.encode(jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      })));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('HTTP ${res.statusCode}: $body');
      }
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final candidates = decoded['candidates'];
        if (candidates is List && candidates.isNotEmpty) {
          final content = candidates.first['content'];
          if (content is Map<String, dynamic>) {
            final parts = content['parts'];
            if (parts is List && parts.isNotEmpty) {
              final text = parts.first['text'];
              if (text is String && text.trim().isNotEmpty) {
                return text.trim();
              }
            }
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
      return _t(
        'इंटरनेट कनेक्शन त्रुटि: कृपया अपना नेटवर्क जांचें।',
        'Internet error: Please check your network connection.',
      );
    }
    if (err is HttpException) {
      final msg = err.message;
      if (msg.contains('400') || msg.contains('401') || msg.contains('403') || msg.contains('API_KEY')) {
        return _t(
          'API Key या अनुरोध त्रुटि: Settings में API Key और मॉडल ($ _selectedModel ) जांचें।',
          'API Key or request error: Check API Key in Settings and model ($_selectedModel).',
        );
      }
      if (msg.contains('404')) {
        return _t(
          'मॉडल उपलब्ध नहीं मिला ($_selectedModel): कोई मनगढ़ंत मॉडल नहीं जोड़ा गया है।',
          'Model not found ($_selectedModel): No unverified model was substituted.',
        );
      }
      return '${_t("API त्रुटि", "API Error")}: $msg';
    }
    return '${_t("त्रुटि", "Error")}: $err';
  }

  Future<void> _sendChatMessage() async {
    final raw = _chatCtrl.text.trim();
    if (raw.isEmpty || _isSendingAi) return;

    final shouldCreateDraft = _hasTrailingDraftCode(raw);
    final cleanCommand = shouldCreateDraft ? _stripTrailingDraftCode(raw) : raw;

    setState(() {
      _chatLog.add(ChatEntry(
        sender: 'Owner',
        text: raw,
        model: _selectedModel,
        badge: shouldCreateDraft ? 'Draft Command' : 'Chat',
      ));
      _chatCtrl.clear();
    });

    if (_savedApiKey.trim().isEmpty) {
      setState(() {
        _apiStatusText = _t('API Key सेव नहीं है', 'API Key not saved');
        _chatLog.add(ChatEntry(
          sender: 'System',
          text: _t(
            'कृपया पहले Settings में जाकर Gemini API Key डालें और Save करें।',
            'Please open Settings and save your Gemini API Key first.',
          ),
          model: _selectedModel,
          badge: 'Key Missing',
          isError: true,
        ));
      });
      return;
    }

    setState(() {
      _isSendingAi = true;
      _apiStatusText = _t('कनेक्ट हो रहा है...', 'Connecting...');
    });

    try {
      final promptToSend = shouldCreateDraft
          ? 'Owner requested a draft proposal for SWAD-KA-JADU (Pure Veg app). Summarize this task clearly in concise points: $cleanCommand'
          : cleanCommand;

      final reply = await _callGeminiApi(
        apiKey: _savedApiKey,
        model: _selectedModel,
        prompt: promptToSend,
      );

      if (!mounted) return;

      DraftItem? createdDraft;
      if (shouldCreateDraft) {
        _draftCounter += 1;
        createdDraft = DraftItem(
          id: 'DRF-0$_draftCounter',
          titleHi: cleanCommand,
          titleEn: cleanCommand,
          summaryHi: reply,
          summaryEn: reply,
          targetArea: 'SWAD-KA-JADU App (Owner Review)',
          reasonBenefitHi: 'Owner के आदेश (271903) के अनुसार प्रस्ताव तैयार किया गया।',
          reasonBenefitEn: 'Draft prepared per Owner command ending with 271903.',
          impactHi: 'Owner की ACCEPT स्वीकृति मिलने तक कोई बदलाव लागू नहीं होगा।',
          impactEn: 'No change applies until Owner clicks ACCEPT.',
          costType: 'Free / Open Source',
          estCost: '₹0',
          riskHi: 'बिना Owner अनुमति कोई बदलाव प्रकाशित नहीं होगा।',
          riskEn: 'Nothing is published without Owner approval.',
          previewHi: reply,
          previewEn: reply,
        );
      }

      setState(() {
        _apiStatusText = _t('कनेक्टेड (Live)', 'Connected (Live)');
        if (createdDraft != null) {
          _drafts.insert(0, createdDraft);
        }
        _chatLog.add(ChatEntry(
          sender: _selectedModel,
          text: shouldCreateDraft
              ? '${_t("Draft Box में नया प्रस्ताव जोड़ा गया", "New proposal added to Draft Box")} (${createdDraft!.id}):\n\n$reply'
              : reply,
          model: _selectedModel,
          badge: shouldCreateDraft ? 'Draft Created' : 'Live Reply',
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
          isError: true,
        ));
      });
    } finally {
      if (mounted) {
        setState(() => _isSendingAi = false);
      }
    }
  }

  void _setDraftStatus(String draftId, DraftStatus nextStatus) {
    setState(() {
      final idx = _drafts.indexWhere((d) => d.id == draftId);
      if (idx == -1) return;
      final item = _drafts[idx];
      if (nextStatus == DraftStatus.optionRequested) {
        _drafts[idx] = item.copyWith(
          status: DraftStatus.optionRequested,
          previewHi:
              '${item.previewHi}\n[दूसरा विकल्प माँगा गया — Owner समीक्षा हेतु लंबित]',
          previewEn:
              '${item.previewEn}\n[Another option requested — Pending Owner review]',
        );
      } else {
        _drafts[idx] = item.copyWith(status: nextStatus);
      }
    });
  }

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
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SWAD KA JADU',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _bg,
        colorScheme:
            ColorScheme.fromSeed(seedColor: _crimson, primary: _crimson),
      ),
      home: Scaffold(
        appBar: _isAdminScreen ? _adminAppBar() : _customerAppBar(),
        body: SafeArea(child: _body()),
        bottomNavigationBar: _isAdminScreen ? null : _customerBottomNav(),
      ),
    );
  }
    PreferredSizeWidget _customerAppBar() => AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SWAD KA JADU',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text(
                _t('स्वाद का जादू • शुद्ध शाकाहारी',
                    'स्वाद का जादू • Pure Veg'),
                style: const TextStyle(fontSize: 11, color: _muted)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _go(Screen.search),
          ),
          TextButton(
            onPressed: () => setState(() => _hi = !_hi),
            child: Text(_hi ? 'EN' : 'हिंदी',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: _crimson)),
          ),
        ],
      );

  PreferredSizeWidget _adminAppBar() => AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              _go(_scr == Screen.adminHub ? Screen.menu : Screen.adminHub),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SWAD KA JADU',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              _scr == Screen.adminDrafts
                  ? _t('ड्राफ्ट बॉक्स', 'Draft Box')
                  : _scr == Screen.adminSettings
                      ? _t('Admin Settings', 'Admin Settings')
                      : _t('Owner Control Center', 'Owner Control Center'),
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _t('ड्राफ्ट बॉक्स', 'Draft Box'),
            icon: const Icon(Icons.drafts_outlined),
            onPressed: () => _go(Screen.adminDrafts),
          ),
          IconButton(
            tooltip: _t('सेटिंग्स', 'Settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _go(Screen.adminSettings),
          ),
        ],
      );

  Widget _customerBottomNav() => NavigationBar(
        selectedIndex: _tab(),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFFBE7DF),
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
              label: _t('होम', 'Home')),
          NavigationDestination(
              icon: const Icon(Icons.grid_view),
              label: _t('श्रेणी', 'Cats')),
          NavigationDestination(
              icon: const Icon(Icons.restaurant_menu),
              label: _t('मेन्यू', 'Menu')),
          NavigationDestination(
              icon: const Icon(Icons.shopping_bag_outlined),
              label: '${_t("कार्ट", "Cart")} ($_cnt)'),
          NavigationDestination(
              icon: const Icon(Icons.person_outline),
              label: _t('प्रोफाइल', 'Profile')),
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
      };

  Widget _welcome() => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient:
                  const LinearGradient(colors: [Color(0xFF2B140A), _crimson]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _veg(),
                const SizedBox(height: 12),
                const Text('SWAD KA JADU',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                Text(_t('स्वाद का जादू', 'स्वाद का जादू'),
                    style: const TextStyle(
                        fontSize: 15, color: Color(0xFFFFDFB0))),
                const SizedBox(height: 8),
                Text(_t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'),
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                Text(_hi ? 'Har zubaan par karein kaabu' : 'हर जुबान पर करें काबू',
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFFF7E4C6))),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: _gold, foregroundColor: _ink),
                      onPressed: () => _go(Screen.home),
                      child: Text(_t('आगे बढ़ें', 'Continue'),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54)),
                      onPressed: () => _go(Screen.menu),
                      child: Text(_t('मेन्यू देखें', 'Menu')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _cats
                .skip(1)
                .map((c) => ActionChip(
                      label: Text(_hi ? c[1] : c[2]),
                      onPressed: () => _openCat(c[0]),
                    ))
                .toList(),
          ),
        ],
      );

  Widget _home() {
    final hero = _dishes.first;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(_t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'),
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: _muted)),
        const SizedBox(height: 8),
        _box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _img(hero, 140),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(hero.name(_hi),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  Text('₹${hero.price}',
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _crimson)),
                ],
              ),
              const SizedBox(height: 4),
              Text(hero.desc(_hi),
                  style: const TextStyle(fontSize: 13, color: _muted)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  _addBtn(hero),
                  OutlinedButton(
                    onPressed: () => _openDish(hero.id),
                    child: Text(_t('विवरण', 'Details')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_t('श्रेणियाँ', 'Categories'),
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold)),
            TextButton(
                onPressed: () => _go(Screen.cats),
                child: Text(_t('सभी', 'All'))),
          ],
        ),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _cats.length - 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = _cats[i + 1];
              return InkWell(
                onTap: () => _openCat(c[0]),
                child: Container(
                  width: 114,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _line),
                  ),
                  child: Center(
                    child: Text(_hi ? c[1] : c[2],
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Text(_t('खास व्यंजन', 'Featured'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ..._dishes.take(4).map(_tile),
      ],
    );
  }

  Widget _categories() => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text(_t('भोजन श्रेणियाँ', 'Food Categories'),
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ..._cats.skip(1).map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _box(
                    InkWell(
                      onTap: () => _openCat(c[0]),
                      child: Row(
                        children: [
                          _veg(),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(_hi ? c[1] : c[2],
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w700)),
                          ),
                          const Icon(Icons.chevron_right, color: _muted),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      );
    Widget _menu() {
    final items =
        _dishes.where((d) => _cat == 'all' || d.cat == _cat).toList();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        GestureDetector(
          onTap: _handleSecretMenuTap,
          child: _box(
            Row(
              children: [
                _veg(),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _t('हमारा शुद्ध शाकाहारी मेन्यू', 'Our Pure Veg Menu'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _cats
                .map((c) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_hi ? c[1] : c[2]),
                        selected: _cat == c[0],
                        selectedColor: const Color(0xFFFBE7DF),
                        onSelected: (_) => setState(() => _cat = c[0]),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        ...items.map(_tile),
      ],
    );
  }

  Widget _search() {
    final q = _q.trim().toLowerCase();
    final list = _dishes
        .where((d) =>
            (_cat == 'all' || d.cat == _cat) &&
            (q.isEmpty ||
                d.hi.toLowerCase().contains(q) ||
                d.en.toLowerCase().contains(q) ||
                d.descHi.toLowerCase().contains(q) ||
                d.descEn.toLowerCase().contains(q)))
        .toList();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
          controller: _ctrl,
          onChanged: (v) => setState(() => _q = v),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _q.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _ctrl.clear();
                      setState(() => _q = '');
                    },
                  ),
            hintText: _t('डिश खोजें...', 'Search dishes...'),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _cats
              .map((c) => FilterChip(
                    label: Text(_hi ? c[1] : c[2]),
                    selected: _cat == c[0],
                    selectedColor: const Color(0xFFFBE7DF),
                    onSelected: (_) => setState(() => _cat = c[0]),
                  ))
              .toList(),
        ),
        const SizedBox(height: 12),
        ...list.map(_tile),
      ],
    );
  }

  Widget _details() {
    final d = _d(_dishId);
    final q = _cart[d.id] ?? 0;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _img(d, 170),
              const SizedBox(height: 12),
              Row(children: [
                _veg(),
                const SizedBox(width: 8),
                Text(_catLabel(d.cat),
                    style: const TextStyle(fontSize: 12, color: _muted)),
              ]),
              const SizedBox(height: 6),
              Text(d.name(_hi),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
              Text('₹${d.price}',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _crimson)),
              const SizedBox(height: 8),
              Text(d.desc(_hi),
                  style: const TextStyle(fontSize: 14, color: _muted)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_t('मात्रा:', 'Qty:'),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  _step(d.id, q),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: _crimson, foregroundColor: Colors.white),
                onPressed: () {
                  if (q == 0) _qty(d.id, 1);
                  _go(Screen.cart);
                },
                child: Text(_t('कार्ट देखें', 'Go to Cart')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cartView() {
    final entries = _cart.entries.where((e) => e.value > 0).toList();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(_t('आपका कार्ट', 'Your Cart'),
            style:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          _box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_t('कार्ट खाली है।', 'Cart is empty.')),
                const SizedBox(height: 8),
                FilledButton(
                    onPressed: () => _go(Screen.menu),
                    child: Text(_t('मेन्यू', 'Menu'))),
              ],
            ),
          )
        else ...[
          ...entries.map((e) {
            final d = _d(e.key);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _box(
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.name(_hi),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          Text('₹${d.price * e.value}',
                              style: const TextStyle(color: _muted)),
                        ],
                      ),
                    ),
                    _step(d.id, e.value),
                  ],
                ),
              ),
            );
          }),
          _box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${_t("कुल राशि", "Subtotal")}: ₹$_sub',
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _crimson)),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: _crimson, foregroundColor: Colors.white),
                  onPressed: () => _go(Screen.summary),
                  child: Text(_t('ऑर्डर सारांश (UI)', 'Order Summary (UI)')),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _summary() => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_t('ऑर्डर सारांश (केवल UI)', 'Order Summary (UI)'),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._cart.entries.where((e) => e.value > 0).map((e) => Text(
                    '${_d(e.key).name(_hi)} × ${e.value} — ₹${_d(e.key).price * e.value}')),
                const Divider(height: 16),
                Text('${_t("कुल", "Total")}: ₹$_sub',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _crimson)),
              ],
            ),
          ),
        ],
      );

  Widget _profile() => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _box(
            Column(
              children: [
                ListTile(
                  title: Text(_t('भाषा', 'Language')),
                  trailing: Switch(
                      value: _hi, onChanged: (v) => setState(() => _hi = v)),
                ),
                ListTile(
                  title: Text(_t('ऑर्डर हिस्ट्री (UI)', 'Order History (UI)')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _go(Screen.history),
                ),
                ListTile(
                  title: Text(_t('सहायता (UI)', 'Support (UI)')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _go(Screen.support),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _history() => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _box(Text(_t(
            'नमूना ऑर्डर हिस्ट्री (UI Preview): कोई लाइव ऑर्डर नहीं।',
            'Sample Order History (UI Preview): No live orders.',
          )))
        ],
      );

  Widget _support() => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SWAD KA JADU',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text(_t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'),
                    style: const TextStyle(color: _crimson)),
                Text(
                    _t('सहायता सेक्शन (केवल UI)।',
                        'Support section (UI only).'),
                    style: const TextStyle(color: _muted)),
              ],
            ),
          ),
        ],
      );
    Widget _adminHub() {
    final pendingCount =
        _drafts.where((d) => d.status == DraftStatus.pending).length;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _box(
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SWAD KA JADU',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(
                      _t('Owner Control Center • $_apiStatusText',
                          'Owner Control Center • $_apiStatusText'),
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.settings, color: _crimson),
                onPressed: () => _go(Screen.adminSettings),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_t('AI Chat Box', 'AI Chat Box'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _line),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedModel,
                        isDense: true,
                        items: _models
                            .map((m) => DropdownMenuItem(
                                  value: m,
                                  child: Text(m,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700)),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedModel = val);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _chatLog.clear()),
                    icon: const Icon(Icons.add_comment_outlined, size: 16),
                    label: Text(_t('नई चैट / साफ़ करें', 'New / Clear Chat')),
                  ),
                  TextButton(
                    onPressed: () => _go(Screen.adminSettings),
                    child: Text(_t('API Key सेटिंग्स', 'API Key Settings')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(minHeight: 160, maxHeight: 260),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _line),
                ),
                child: _chatLog.isEmpty
                    ? Center(
                        child: Text(
                          _t(
                            'सामान्य सवाल पूछें। अंत में 271903 लिखने पर Draft बनेगा।',
                            'Ask general questions. End a task command with 271903 for a Draft.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: _muted),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _chatLog.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final msg = _chatLog[i];
                          return Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: msg.isError
                                  ? const Color(0xFFFFEFEA)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: msg.isError ? _crimson : _line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${msg.sender} • ${msg.model} (${msg.badge})',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: _muted),
                                ),
                                const SizedBox(height: 2),
                                Text(msg.text,
                                    style: const TextStyle(fontSize: 13)),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              if (_isSendingAi) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(_t('Gemini से उत्तर आ रहा है...', 'Waiting for Gemini...'),
                        style: const TextStyle(fontSize: 12, color: _muted)),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatCtrl,
                      enabled: !_isSendingAi,
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: Colors.white,
                        hintText: _t('हिंदी या English में लिखें...',
                            'Type in Hindi or English...'),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: _crimson,
                        foregroundColor: Colors.white),
                    onPressed: _isSendingAi ? null : _sendChatMessage,
                    child: Text(_t('भेजें', 'Send')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _box(
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_t('Draft Box (अलग)', 'Draft Box (Separate)'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      '${_t("लंबित ड्राफ्ट", "Pending")}: $pendingCount / ${_drafts.length}',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              FilledButton.tonal(
                onPressed: () => _go(Screen.adminDrafts),
                child: Text(_t('Draft Box खोलें', 'Open Drafts')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _statusText(DraftStatus s) => switch (s) {
        DraftStatus.pending => _t('लंबित (Pending)', 'Pending'),
        DraftStatus.accepted => _t(
            'स्वीकृत — Owner मंजूरी दर्ज; लाइव बदलाव लागू नहीं',
            'Accepted — Owner approved; live apply pending'),
        DraftStatus.rejected => _t('अस्वीकृत (Rejected)', 'Rejected'),
        DraftStatus.optionRequested => _t(
            'दूसरा विकल्प माँगा गया',
            'Another Option Requested'),
      };

  Widget _adminDrafts() => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _box(
            Text(
              _t(
                'Owner Approval अनिवार्य है। बिना Owner अनुमति कोई बदलाव लागू नहीं होता।',
                'Owner approval is mandatory. No changes apply without Owner approval.',
              ),
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
          ),
          const SizedBox(height: 12),
          ..._drafts.map(
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _box(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(d.id,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: _crimson)),
                        Flexible(
                          child: Text(
                            _statusText(d.status),
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(_hi ? d.titleHi : d.titleEn,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(_hi ? d.summaryHi : d.summaryEn,
                        style: const TextStyle(fontSize: 13)),
                    const Divider(height: 14),
                    Text(
                      '${_t("हिस्सा", "Target")}: ${d.targetArea}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${_t("कारण व लाभ", "Reason & Benefit")}: ${_hi ? d.reasonBenefitHi : d.reasonBenefitEn}',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                    Text(
                      '${_t("प्रभाव", "Impact")}: ${_hi ? d.impactHi : d.impactEn}',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                    Text(
                      '${_t("लागत/प्रकार", "Cost/Type")}: ${d.costType} • ${d.estCost}',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                    Text(
                      '${_t("जोखिम व सावधानी", "Risk & Caution")}: ${_hi ? d.riskHi : d.riskEn}',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _line),
                      ),
                      child: Text(_hi ? d.previewHi : d.previewEn,
                          style: const TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: _green,
                              foregroundColor: Colors.white),
                          onPressed: () =>
                              _setDraftStatus(d.id, DraftStatus.accepted),
                          child: const Text('ACCEPT'),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              _setDraftStatus(d.id, DraftStatus.rejected),
                          child: const Text('REJECT'),
                        ),
                        FilledButton.tonal(
                          onPressed: () => _setDraftStatus(
                              d.id, DraftStatus.optionRequested),
                          child: const Text('ANOTHER OPTION'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );

  Widget _adminSettings() => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('Gemini API Key सेटिंग्स', 'Gemini API Key Settings'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_t("स्थिति", "Status")}: $_apiStatusText • ${_t("मॉडल", "Model")}: $_selectedModel',
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _apiKeyCtrl,
                  obscureText: _obscureApiKey,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    labelText: _t('Gemini API Key', 'Gemini API Key'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureApiKey
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () =>
                          setState(() => _obscureApiKey = !_obscureApiKey),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: _crimson,
                          foregroundColor: Colors.white),
                      onPressed: _saveApiKey,
                      child: Text(_t('Save / Update', 'Save / Update')),
                    ),
                    OutlinedButton(
                      onPressed: _deleteApiKey,
                      child: Text(_t('Delete Key', 'Delete Key')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );

  Widget _tile(Dish d) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _box(
          Row(
            children: [
              InkWell(onTap: () => _openDish(d.id), child: _img(d, 64, w: 64)),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => _openDish(d.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.name(_hi),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(d.desc(_hi),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: _muted)),
                      const SizedBox(height: 4),
                      Text('₹${d.price}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, color: _crimson)),
                    ],
                  ),
                ),
              ),
              _addBtn(d),
            ],
          ),
        ),
      );

  Widget _addBtn(Dish d) {
    final q = _cart[d.id] ?? 0;
    return q == 0
        ? FilledButton.tonal(
            onPressed: () => _qty(d.id, 1), child: Text(_t('जोड़ें', 'Add')))
        : _step(d.id, q);
  }

  Widget _step(String id, int q) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              onPressed: () => _qty(id, q - 1),
              icon: const Icon(Icons.remove, size: 16)),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('$q')),
          IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              onPressed: () => _qty(id, q + 1),
              icon: const Icon(Icons.add, size: 16)),
        ],
      );

  Widget _img(Dish d, double h, {double? w}) => Container(
        width: w ?? double.infinity,
        height: h,
        decoration:
            BoxDecoration(color: d.bg, borderRadius: BorderRadius.circular(12)),
        child: Center(
            child: Icon(d.icon, size: w == null ? 42 : 26, color: _crimson)),
      );

  Widget _veg() => Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _green, width: 1.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Icon(Icons.circle, size: 8, color: _green),
      );

  Widget _box(Widget child) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
        ),
        child: child,
      );
}
