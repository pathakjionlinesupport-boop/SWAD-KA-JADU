import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

void main() => runApp(const SwadKaJaduApp());

enum AppThemePreference { automatic, day, night }

class FoodItemModel {
  String id, name, price, description;
  bool isEnabled;
  FoodItemModel({required this.id, required this.name, required this.price, required this.description, this.isEnabled = true});
}

class FoodCategoryModel {
  String id, title, subtitle;
  IconData icon;
  bool isEnabled;
  List<FoodItemModel> items;
  FoodCategoryModel({required this.id, required this.title, required this.subtitle, required this.icon, this.isEnabled = true, required this.items});
}

class ChatBubbleMessage {
  final String text;
  final bool isUser;
  final String? attachmentLabel, attachmentType;
  ChatBubbleMessage({required this.text, required this.isUser, this.attachmentLabel, this.attachmentType});
}

class SuggestionOption {
  final String id, title, detail, actionType;
  SuggestionOption({required this.id, required this.title, required this.detail, required this.actionType});
}

class DraftItem {
  final String id, title, summary, actionType;
  bool applied;
  DraftItem({required this.id, required this.title, required this.summary, required this.actionType, this.applied = false});
}

class OpenSourceToolInfo {
  final String id, name, category, roleForGemini, manualFallbackHint;
  bool enabled;
  OpenSourceToolInfo({required this.id, required this.name, required this.category, required this.roleForGemini, required this.manualFallbackHint, this.enabled = true});
}
class SwadKaJaduApp extends StatefulWidget {
  const SwadKaJaduApp({super.key});
  @override
  State<SwadKaJaduApp> createState() => _SwadKaJaduAppState();
}

class _SwadKaJaduAppState extends State<SwadKaJaduApp> {
  AppThemePreference _themePreference = AppThemePreference.automatic;

  ThemeMode get _effectiveThemeMode {
    if (_themePreference == AppThemePreference.day) return ThemeMode.light;
    if (_themePreference == AppThemePreference.night) return ThemeMode.dark;
    final h = DateTime.now().hour;
    return (h >= 18 || h < 6) ? ThemeMode.dark : ThemeMode.light;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'स्वाद का जादू',
      debugShowCheckedModeBanner: false,
      themeMode: _effectiveThemeMode,
      theme: ThemeData(useMaterial3: true, brightness: Brightness.light, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32))),
      darkTheme: ThemeData(useMaterial3: true, brightness: Brightness.dark, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF66BB6A), brightness: Brightness.dark)),
      home: MainShellScreen(themePreference: _themePreference, onThemeChanged: (p) => setState(() => _themePreference = p)),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  final AppThemePreference themePreference;
  final ValueChanged<AppThemePreference> onThemeChanged;
  const MainShellScreen({super.key, required this.themePreference, required this.onThemeChanged});
  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedTab = 0;
  String _brandTagline = '100% शुद्ध शाकाहारी • घर जैसा स्वाद';
  String _specialBannerText = 'आज का विशेष: शाही पनीर थाली व केसर खीर';
  bool _showSpecialBanner = true;

  final List<String> _modelSlots = List.filled(5, 'gemini-3.5-flash-lite');
  int _activeSlotIndex = 0;
  String _apiKey = '';
  String _connectionStatus = 'API Key डालकर सेव दबाएँ (डिफ़ॉल्ट: gemini-3.5-flash-lite)';
  bool _isConnected = false;

  final List<OpenSourceToolInfo> _openSourceTools = [
    OpenSourceToolInfo(id: 'canvix', name: '1. Canvix (Canva विकल्प)', category: 'डिज़ाइन', roleForGemini: 'पोस्टर व बैनर कॉपी/लेआउट में Gemini की मदद', manualFallbackHint: 'डिज़ाइनर में शीर्षक व रंग बदलकर बैनर लगाएं।'),
    OpenSourceToolInfo(id: 'paddle_ocr', name: '2. PaddleOCR / Tesseract', category: 'OCR', roleForGemini: 'मेन्यू/पर्ची की फोटो से टेक्स्ट पढ़कर Gemini को देना', manualFallbackHint: 'फोटो का विवरण लिखकर चैट या सजेशन चलाएं।'),
    OpenSourceToolInfo(id: 'whisper_stt', name: '3. Whisper / Vosk', category: 'वॉइस', roleForGemini: 'हिंदी बोलकर दिए निर्देश टेक्स्ट में बदलना', manualFallbackHint: 'चैट बॉक्स में सीधा हिंदी कमांड लिखें।'),
    OpenSourceToolInfo(id: 'flux_sd', name: '4. FLUX / Stable Diffusion', category: 'इमेज', roleForGemini: 'व्यंजनों की विज़ुअल प्रॉम्प्ट तैयार करना', manualFallbackHint: 'बैनर रंग व शीर्षक से विज़ुअल लुक चुनें।'),
    OpenSourceToolInfo(id: 'libre_tr', name: '5. LibreTranslate', category: 'अनुवाद', roleForGemini: 'अंग्रेज़ी/अन्य टेक्स्ट को शुद्ध हिंदी में लाना', manualFallbackHint: 'सीधे हिंदी में टेक्स्ट डालकर सेव करें।'),
    OpenSourceToolInfo(id: 'llama_local', name: '6. Llama / Mistral', category: 'स्थानीय AI', roleForGemini: 'Gemini न होने पर बैकअप सुझाव व ड्राफ्ट बनाना', manualFallbackHint: 'बिना Gemini के सजेशन चुनें व ड्राफ्ट बनाएं।'),
    OpenSourceToolInfo(id: 'opencv_bg', name: '7. OpenCV / RemBG', category: 'फ़ोटो सुधार', roleForGemini: 'फोटो व बैनर स्पष्टता के सुझाव देना', manualFallbackHint: 'अटैचमेंट विवरण व रंग प्रीसेट चुनें।'),
    OpenSourceToolInfo(id: 'sqlite_db', name: '8. SQLite / DuckDB', category: 'हिसाब', roleForGemini: 'कैटेगरी व आइटम गिनती/कीमत का विश्लेषण', manualFallbackHint: 'कस्टमर नियंत्रण से आइटम व दाम अपडेट करें।'),
    OpenSourceToolInfo(id: 'piper_tts', name: '9. Piper / Coqui TTS', category: 'वाचन', roleForGemini: 'ड्राफ्ट व उत्तर का हिंदी सारांश तैयार करना', manualFallbackHint: 'तैयार ड्राफ्ट कार्ड का विवरण पढ़ें।'),
    OpenSourceToolInfo(id: 'n8n_flow', name: '10. n8n / Node-RED', category: 'ऑटोमेशन', roleForGemini: 'सजेशन -> ड्राफ्ट -> लागू करने का फ़्लो जोड़ना', manualFallbackHint: 'सजेशन चुनें, ड्राफ्ट बनाएं और लागू करें।'),
  ];

  late List<FoodCategoryModel> _categories;

  @override
  void initState() {
    super.initState();
    _categories = [
      FoodCategoryModel(id: 'c1', title: 'शुद्ध शाकाहारी थाली', subtitle: 'दाल, सब्ज़ी, रोटी, चावल व मिठाई', icon: Icons.dinner_dining, items: [
        FoodItemModel(id: 'i1', name: 'महाराजा वेज थाली', price: '₹180', description: 'पनीर, दाल मखनी, 4 बटर रोटी, जीरा राइस, गुलाब जामुन'),
        FoodItemModel(id: 'i2', name: 'सादा घर की थाली', price: '₹110', description: 'अरहर दाल, मौसमी सब्ज़ी, 4 तवा रोटी, सलाद'),
      ]),
      FoodCategoryModel(id: 'c2', title: 'चटपटे स्नैक्स व चाट', subtitle: 'ताज़ा और गरमा-गरम नाश्ता', icon: Icons.fastfood, items: [
        FoodItemModel(id: 'i3', name: 'पनीर टिक्का सैंडविच', price: '₹95', description: 'ग्रिल्ड ब्राउन ब्रेड व हरी चटनी'),
      ]),
      FoodCategoryModel(id: 'c3', title: 'देसी घी की मिठाइयाँ', subtitle: 'त्योहार व खास अवसरों के लिए', icon: Icons.cake, items: [
        FoodItemModel(id: 'i4', name: 'केसर रसमलाई (2 पीस)', price: '₹90', description: 'शुद्ध दूध व पिस्ता-बादाम'),
      ]),
    ];
  }
    @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [Icon(Icons.eco, color: cs.primary), const SizedBox(width: 8), const Expanded(child: Text('स्वाद का जादू', style: TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis))]),
        actions: [
          PopupMenuButton<AppThemePreference>(
            icon: Icon(widget.themePreference == AppThemePreference.day ? Icons.light_mode : widget.themePreference == AppThemePreference.night ? Icons.dark_mode : Icons.brightness_auto),
            onSelected: widget.onThemeChanged,
            itemBuilder: (_) => const [
              PopupMenuItem(value: AppThemePreference.automatic, child: Text('ऑटोमैटिक मोड')),
              PopupMenuItem(value: AppThemePreference.day, child: Text('डे मोड (Light)')),
              PopupMenuItem(value: AppThemePreference.night, child: Text('नाइट मोड (Dark)')),
            ],
          ),
        ],
      ),
      body: _selectedTab == 0
          ? CustomerPanelView(tagline: _brandTagline, specialBannerText: _specialBannerText, showSpecialBanner: _showSpecialBanner, categories: _categories, themePreference: widget.themePreference, onThemeChanged: widget.onThemeChanged)
          : AdminPanelView(
              categories: _categories, modelSlots: _modelSlots, activeSlotIndex: _activeSlotIndex, apiKey: _apiKey, connectionStatus: _connectionStatus, isConnected: _isConnected, openSourceTools: _openSourceTools,
              onSlotChanged: (i) => setState(() => _activeSlotIndex = i),
              onModelNameChanged: (i, v) => setState(() => _modelSlots[i] = v),
              onApiKeySaved: (k, s, c) => setState(() { _apiKey = k; _connectionStatus = s; _isConnected = c; }),
              onCategoriesUpdated: () => setState(() {}),
              onPublishBannerFromDesigner: (b) => setState(() { _specialBannerText = b; _showSpecialBanner = true; }),
              onApplyDraftAction: (d) => setState(() {
                if (d.actionType == 'category') {
                  _categories.add(FoodCategoryModel(id: 'c_${DateTime.now().millisecondsSinceEpoch}', title: d.title, subtitle: d.summary, icon: Icons.spa, items: [FoodItemModel(id: 'i_${DateTime.now().millisecondsSinceEpoch}', name: '${d.title} थाली', price: '₹150', description: 'शुद्ध शाकाहारी विशेष')]));
                } else if (d.actionType == 'banner') {
                  _specialBannerText = d.title; _showSpecialBanner = true;
                } else if (d.actionType == 'theme') {
                  _brandTagline = d.summary;
                }
                d.applied = true;
              }),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (i) => setState(() => _selectedTab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'कस्टमर पैनल'),
          NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), selectedIcon: Icon(Icons.admin_panel_settings), label: 'एडमिन पैनल'),
        ],
      ),
    );
  }
}

class CustomerPanelView extends StatelessWidget {
  final String tagline, specialBannerText;
  final bool showSpecialBanner;
  final List<FoodCategoryModel> categories;
  final AppThemePreference themePreference;
  final ValueChanged<AppThemePreference> onThemeChanged;
  const CustomerPanelView({super.key, required this.tagline, required this.specialBannerText, required this.showSpecialBanner, required this.categories, required this.themePreference, required this.onThemeChanged});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeCats = categories.where((c) => c.isEnabled).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('स्वाद का जादू — शुद्ध शाकाहारी', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(tagline, style: TextStyle(color: cs.onSurfaceVariant)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                ChoiceChip(label: const Text('ऑटोमैटिक'), selected: themePreference == AppThemePreference.automatic, onSelected: (_) => onThemeChanged(AppThemePreference.automatic)),
                ChoiceChip(label: const Text('डे मोड'), selected: themePreference == AppThemePreference.day, onSelected: (_) => onThemeChanged(AppThemePreference.day)),
                ChoiceChip(label: const Text('नाइट मोड'), selected: themePreference == AppThemePreference.night, onSelected: (_) => onThemeChanged(AppThemePreference.night)),
              ]),
            ]),
          ),
        ),
        if (showSpecialBanner) ...[
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(14)), child: Row(children: [Icon(Icons.local_offer, color: cs.onTertiaryContainer), const SizedBox(width: 10), Expanded(child: Text(specialBannerText, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onTertiaryContainer)))])),
        ],
        const SizedBox(height: 16),
        const Text('हमारी श्रेणियाँ व व्यंजन', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...activeCats.map((cat) {
          final items = cat.items.where((i) => i.isEnabled).toList();
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              initiallyExpanded: true,
              leading: Icon(cat.icon, color: cs.primary),
              title: Text(cat.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(cat.subtitle),
              children: items.map((item) => ListTile(title: Text(item.name), subtitle: Text(item.description), trailing: Chip(label: Text(item.price)))).toList(),
            ),
          );
        }),
      ],
    );
  }
}
class AdminPanelView extends StatefulWidget {
  final List<FoodCategoryModel> categories;
  final List<String> modelSlots;
  final int activeSlotIndex;
  final String apiKey, connectionStatus;
  final bool isConnected;
  final List<OpenSourceToolInfo> openSourceTools;
  final ValueChanged<int> onSlotChanged;
  final void Function(int, String) onModelNameChanged;
  final void Function(String, String, bool) onApiKeySaved;
  final VoidCallback onCategoriesUpdated;
  final ValueChanged<String> onPublishBannerFromDesigner;
  final ValueChanged<DraftItem> onApplyDraftAction;

  const AdminPanelView({super.key, required this.categories, required this.modelSlots, required this.activeSlotIndex, required this.apiKey, required this.connectionStatus, required this.isConnected, required this.openSourceTools, required this.onSlotChanged, required this.onModelNameChanged, required this.onApiKeySaved, required this.onCategoriesUpdated, required this.onPublishBannerFromDesigner, required this.onApplyDraftAction});
  @override
  State<AdminPanelView> createState() => _AdminPanelViewState();
}

class _AdminPanelViewState extends State<AdminPanelView> {
  int _adminSection = 0;
  late TextEditingController _modelController, _apiKeyController;
  final _chatInputController = TextEditingController(), _chatScrollController = ScrollController();
  final _designTitleCtrl = TextEditingController(text: 'आज का विशेष शुद्ध शाकाहारी भोज'), _designSubtitleCtrl = TextEditingController(text: 'देसी घी • ताज़ा व्यंजन • घर जैसी सेवा');
  int _bannerColorIdx = 0;
  final _bannerColors = [const Color(0xFF1B5E20), const Color(0xFFE65100), const Color(0xFF00695C), const Color(0xFF4E342E)];
  late String _selectedToolId;
  String _toolOutput = 'Gemini या सीधे ओपन-सोर्स टूल (जब Gemini उपलब्ध न हो) से काम करें।';
  bool _isSending = false;
  String? _pendingAttachName, _pendingAttachType;

  final List<ChatBubbleMessage> _messages = [ChatBubbleMessage(text: 'नमस्ते! चैट करें, फोटो/वीडियो अटैच करें, पहले 3 सजेशन चुनकर ड्राफ्ट बनाएं, या कैनवा व 10 ओपन-सोर्स AI टूल्स इस्तेमाल करें।', isUser: false)];
  List<SuggestionOption> _suggestions = [];
  String? _selectedSugId;
  final List<DraftItem> _drafts = [];

  @override
  void initState() {
    super.initState();
    _modelController = TextEditingController(text: widget.modelSlots[widget.activeSlotIndex]);
    _apiKeyController = TextEditingController(text: widget.apiKey);
    _selectedToolId = widget.openSourceTools.first.id;
  }

  @override
  void didUpdateWidget(covariant AdminPanelView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeSlotIndex != widget.activeSlotIndex) _modelController.text = widget.modelSlots[widget.activeSlotIndex];
  }

  @override
  void dispose() {
    _modelController.dispose(); _apiKeyController.dispose(); _chatInputController.dispose();
    _chatScrollController.dispose(); _designTitleCtrl.dispose(); _designSubtitleCtrl.dispose();
    super.dispose();
  }

  Future<String> _callGemini({required String apiKey, required String model, required String prompt}) async {
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey');
    final client = HttpClient();
    final req = await client.postUrl(uri);
    req.headers.set('Content-Type', 'application/json; charset=utf-8');
    req.add(utf8.encode(jsonEncode({'contents': [{'parts': [{'text': 'केवल हिंदी में उत्तर दें:\n$prompt'}]}]})));
    final res = await req.close();
    final body = await utf8.decodeStream(res);
    client.close();
    if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final parts = (decoded['candidates'] as List).first['content']['parts'] as List;
    return parts.map((p) => p['text'] ?? '').join('\n').trim();
  }

  Future<void> _saveApiKey() async {
    final k = _apiKeyController.text.trim();
    final m = _modelController.text.trim().isEmpty ? 'gemini-3.5-flash-lite' : _modelController.text.trim();
    widget.onModelNameChanged(widget.activeSlotIndex, m);
    if (k.isEmpty) { widget.onApiKeySaved(k, 'कृपया Gemini API Key डालें।', false); return; }
    widget.onApiKeySaved(k, 'जाँच हो रही है...', false);
    try {
      await _callGemini(apiKey: k, model: m, prompt: 'कनेक्शन सफल लिखें।');
      widget.onApiKeySaved(k, 'जुड़ गया ($m • HTTP 200)', true);
    } catch (e) {
      widget.onApiKeySaved(k, 'त्रुटि: $e', false);
    }
  }
    Future<void> _runTool({required bool forceManual}) async {
    final t = widget.openSourceTools.firstWhere((e) => e.id == _selectedToolId, orElse: () => widget.openSourceTools.first);
    final fallback = 'सीधा ओपन-सोर्स मोड (${t.name})\n• कार्य: ${t.roleForGemini}\n• तरीका: ${t.manualFallbackHint}\n• कैटेगरी: ${widget.categories.length} | बैनर: ${_designTitleCtrl.text.trim()}';
    if (forceManual || widget.apiKey.trim().isEmpty) { setState(() => _toolOutput = fallback); return; }
    setState(() => _toolOutput = 'Gemini "${t.name}" से काम करवा रहा है...');
    try {
      final r = await _callGemini(apiKey: widget.apiKey.trim(), model: _modelController.text.trim(), prompt: 'टूल "${t.name}" (${t.roleForGemini}) के लिए 3 छोटे हिंदी निर्देश दें। विषय: ${_designTitleCtrl.text.trim()}');
      setState(() => _toolOutput = r);
    } catch (_) {
      setState(() => _toolOutput = 'Gemini उपलब्ध न होने पर स्वतः ओपन-सोर्स मोड:\n\n$fallback');
    }
  }

  List<SuggestionOption> _makeSuggestions(String cmd) {
    final l = cmd.toLowerCase();
    if (l.contains('कैटेगरी') || l.contains('श्रेणी') || l.contains('जैन') || l.contains('व्रत')) {
      return [
        SuggestionOption(id: 's1', title: 'जैन व सात्विक विशेष श्रेणी', detail: 'बिना प्याज-लहसुन शुद्ध सात्विक व्यंजन', actionType: 'category'),
        SuggestionOption(id: 's2', title: 'व्रत व फलाहार श्रेणी', detail: 'साबूदाना व फलाहार आइटम', actionType: 'category'),
        SuggestionOption(id: 's3', title: 'हेल्दी लो-ऑयल श्रेणी', detail: 'कम तेल वाला पौष्टिक भोजन', actionType: 'category'),
      ];
    }
    return [
      SuggestionOption(id: 's1', title: 'आज का विशेष शुद्ध शाकाहारी थाली ऑफर', detail: 'होम बैनर में विशेष ऑफर दिखाएं', actionType: 'banner'),
      SuggestionOption(id: 's2', title: 'नई शाकाहारी श्रेणी जोड़ें', detail: 'कस्टमर पैनल में नई श्रेणी जोड़ें', actionType: 'category'),
      SuggestionOption(id: 's3', title: '100% शुद्ध देसी घी व घर जैसा स्वाद', detail: 'ब्रांड टैगलाइन अपडेट करें', actionType: 'theme'),
    ];
  }

  Future<void> _sendChat({bool askSug = false}) async {
    final txt = _chatInputController.text.trim();
    if (txt.isEmpty && _pendingAttachName == null) return;
    final msg = txt.isEmpty ? 'इस अटैचमेंट पर सुझाव दें।' : txt;
    final aName = _pendingAttachName, aType = _pendingAttachType;
    setState(() {
      _messages.add(ChatBubbleMessage(text: msg, isUser: true, attachmentLabel: aName, attachmentType: aType));
      _chatInputController.clear(); _pendingAttachName = null; _pendingAttachType = null; _isSending = true;
    });
    final sugs = _makeSuggestions(msg);
    String reply;
    if (widget.apiKey.trim().isNotEmpty) {
      try {
        reply = await _callGemini(apiKey: widget.apiKey.trim(), model: _modelController.text.trim(), prompt: '$msg ${aName != null ? "($aType: $aName)" : ""}');
      } catch (_) {
        reply = 'Gemini उपलब्ध न होने पर स्थानीय ओपन-सोर्स सहायक सक्रिय है। नीचे 3 सजेशन में से चुनें।';
      }
    } else {
      reply = 'स्थानीय ओपन-सोर्स सहायक सक्रिय है। नीचे 3 सजेशन में से चुनें और ड्राफ्ट बनाएं।';
    }
    setState(() {
      _messages.add(ChatBubbleMessage(text: reply, isUser: false));
      if (askSug || msg.contains('ड्राफ्ट') || msg.contains('सजेशन') || msg.contains('जोड़') || msg.contains('बनाओ')) {
        _suggestions = sugs; _selectedSugId = sugs.first.id;
      }
      _isSending = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) _chatScrollController.jumpTo(_chatScrollController.position.maxScrollExtent);
    });
  }

  void _createDraft() {
    if (_suggestions.isEmpty) return;
    final c = _suggestions.firstWhere((e) => e.id == _selectedSugId, orElse: () => _suggestions.first);
    setState(() {
      _drafts.insert(0, DraftItem(id: 'd_${DateTime.now().millisecondsSinceEpoch}', title: c.title, summary: c.detail, actionType: c.actionType));
      _messages.add(ChatBubbleMessage(text: 'चुने हुए सजेशन "${c.title}" से ड्राफ्ट बन गया है।', isUser: false));
      _suggestions = []; _selectedSugId = null;
    });
  }

  void _attachDialog(String type) {
    final ctrl = TextEditingController(text: type == 'photo' ? 'शाही_पनीर.jpg' : 'रसोई_वीडियो.mp4');
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(type == 'photo' ? 'फोटो अटैच करें' : 'वीडियो अटैच करें'),
      content: TextField(controller: ctrl, decoration: const InputDecoration(border: OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')),
        FilledButton(onPressed: () { setState(() { _pendingAttachName = ctrl.text.trim(); _pendingAttachType = type; }); Navigator.pop(ctx); }, child: const Text('अटैच')),
      ],
    ));
  }
    @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        child: SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, icon: Icon(Icons.chat), label: Text('चैट व सजेशन')),
            ButtonSegment(value: 1, icon: Icon(Icons.palette), label: Text('कैनवा व 10 टूल')),
            ButtonSegment(value: 2, icon: Icon(Icons.tune), label: Text('कस्टमर नियंत्रण')),
          ],
          selected: {_adminSection},
          onSelectionChanged: (s) => setState(() => _adminSection = s.first),
        ),
      ),
      Expanded(child: _adminSection == 0 ? _chatTab(cs) : _adminSection == 1 ? _canvaToolsTab(cs) : _customerControlTab(cs)),
    ]);
  }

  Widget _chatTab(ColorScheme cs) => Column(children: [
    ExpansionTile(
      initiallyExpanded: !widget.isConnected,
      title: Text(widget.isConnected ? 'Gemini जुड़ा (${_modelController.text})' : 'Gemini API (gemini-3.5-flash-lite)'),
      children: [Padding(padding: const EdgeInsets.all(12), child: Column(children: [
        DropdownButtonFormField<int>(value: widget.activeSlotIndex, items: List.generate(5, (i) => DropdownMenuItem(value: i, child: Text('स्लॉट #${i + 1} • ${widget.modelSlots[i]}'))), onChanged: (v) { if (v != null) widget.onSlotChanged(v); }),
        const SizedBox(height: 8),
        TextField(controller: _modelController, decoration: const InputDecoration(labelText: 'मॉडल नाम', border: OutlineInputBorder(), isDense: true)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(controller: _apiKeyController, obscureText: true, decoration: const InputDecoration(labelText: 'Gemini API Key', border: OutlineInputBorder(), isDense: true))),
          const SizedBox(width: 8),
          FilledButton(onPressed: _saveApiKey, child: const Text('सेव')),
        ]),
        Align(alignment: Alignment.centerLeft, child: Text(widget.connectionStatus, style: TextStyle(fontSize: 12, color: widget.isConnected ? Colors.green : cs.error))),
      ]))],
    ),
    Expanded(child: ListView(controller: _chatScrollController, padding: const EdgeInsets.all(12), children: [
      ..._messages.map((m) => Align(
        alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: m.isUser ? cs.primaryContainer : cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (m.attachmentLabel != null) Text('[${m.attachmentType}: ${m.attachmentLabel}]', style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(m.text),
          ]),
        ),
      )),
      if (_suggestions.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('पसंदीदा सजेशन चुनें:', style: TextStyle(fontWeight: FontWeight.bold)),
        ..._suggestions.map((s) => RadioListTile<String>(value: s.id, groupValue: _selectedSugId, title: Text(s.title), subtitle: Text(s.detail), onChanged: (v) => setState(() => _selectedSugId = v))),
        FilledButton(onPressed: _createDraft, child: const Text('चुने सजेशन से ड्राफ्ट बनाएं')),
      ]))),
      ..._drafts.map((d) => Card(child: ListTile(title: Text(d.title), subtitle: Text(d.summary), trailing: d.applied ? const Text('लागू') : FilledButton(onPressed: () => widget.onApplyDraftAction(d), child: const Text('लागू करें'))))),
    ])),
    if (_pendingAttachName != null) ListTile(dense: true, title: Text('अटैचमेंट: $_pendingAttachName'), trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() { _pendingAttachName = null; _pendingAttachType = null; }))),
    Padding(padding: const EdgeInsets.all(8), child: Column(children: [
      TextField(controller: _chatInputController, decoration: InputDecoration(hintText: 'कमांड या संदेश लिखें...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)))),
      const SizedBox(height: 6),
      Row(children: [
        OutlinedButton(onPressed: () => _attachDialog('photo'), child: const Text('फोटो')),
        const SizedBox(width: 4),
        OutlinedButton(onPressed: () => _attachDialog('video'), child: const Text('वीडियो')),
        const SizedBox(width: 4),
        Expanded(child: FilledButton.tonal(onPressed: _isSending ? null : () => _sendChat(askSug: true), child: const Text('सजेशन'))),
        const SizedBox(width: 4),
        FilledButton(onPressed: _isSending ? null : () => _sendChat(), child: const Text('भेजें')),
      ]),
    ])),
  ]);

  Widget _canvaToolsTab(ColorScheme cs) => ListView(padding: const EdgeInsets.all(14), children: [
    Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('कैनवा डिज़ाइनर स्टूडियो', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: _bannerColors[_bannerColorIdx], borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_designTitleCtrl.text, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(_designSubtitleCtrl.text, style: const TextStyle(color: Colors.white70)),
      ])),
      const SizedBox(height: 8),
      TextField(controller: _designTitleCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'शीर्षक', border: OutlineInputBorder())),
      const SizedBox(height: 8),
      TextField(controller: _designSubtitleCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'विवरण', border: OutlineInputBorder())),
      const SizedBox(height: 8),
      Row(children: List.generate(_bannerColors.length, (i) => Padding(padding: const EdgeInsets.only(right: 8), child: GestureDetector(onTap: () => setState(() => _bannerColorIdx = i), child: CircleAvatar(radius: 14, backgroundColor: _bannerColors[i]))))),
      const SizedBox(height: 10),
      FilledButton(onPressed: () => widget.onPublishBannerFromDesigner('${_designTitleCtrl.text.trim()} — ${_designSubtitleCtrl.text.trim()}'), child: const Text('कस्टमर बैनर में लगाएं')),
    ]))),
    const SizedBox(height: 12),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('10 ओपन-सोर्स AI टूल्स', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      DropdownButtonFormField<String>(value: _selectedToolId, items: widget.openSourceTools.map((t) => DropdownMenuItem(value: t.id, child: Text(t.name))).toList(), onChanged: (v) { if (v != null) setState(() => _selectedToolId = v); }),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: FilledButton.tonal(onPressed: () => _runTool(forceManual: false), child: const Text('Gemini से करवाएं'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton(onPressed: () => _runTool(forceManual: true), child: const Text('खुद चलाएं'))),
      ]),
      const SizedBox(height: 8),
      Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)), child: Text(_toolOutput)),
      ...widget.openSourceTools.map((t) => SwitchListTile(dense: true, title: Text(t.name), subtitle: Text(t.roleForGemini), value: t.enabled, onChanged: (v) => setState(() => t.enabled = v))),
    ]))),
  ]);
    Widget _customerControlTab(ColorScheme cs) {
    void catDialog({FoodCategoryModel? ex}) {
      final tc = TextEditingController(text: ex?.title ?? ''), sc = TextEditingController(text: ex?.subtitle ?? '');
      showDialog(context: context, builder: (ctx) => AlertDialog(
        title: Text(ex == null ? 'नई कैटेगरी' : 'कैटेगरी एडिट'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: tc, decoration: const InputDecoration(labelText: 'नाम')),
          TextField(controller: sc, decoration: const InputDecoration(labelText: 'विवरण')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')),
          FilledButton(onPressed: () {
            if (tc.text.trim().isEmpty) return;
            if (ex == null) {
              widget.categories.add(FoodCategoryModel(id: 'c_${DateTime.now().millisecondsSinceEpoch}', title: tc.text.trim(), subtitle: sc.text.trim(), icon: Icons.restaurant, items: []));
            } else {
              ex.title = tc.text.trim(); ex.subtitle = sc.text.trim();
            }
            widget.onCategoriesUpdated(); Navigator.pop(ctx);
          }, child: const Text('सेव')),
        ],
      ));
    }

    void itemDialog(FoodCategoryModel cat, {FoodItemModel? ex}) {
      final nc = TextEditingController(text: ex?.name ?? ''), pc = TextEditingController(text: ex?.price ?? '₹'), dc = TextEditingController(text: ex?.description ?? '');
      showDialog(context: context, builder: (ctx) => AlertDialog(
        title: Text(ex == null ? 'नया आइटम' : 'आइटम एडिट'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nc, decoration: const InputDecoration(labelText: 'नाम')),
          TextField(controller: pc, decoration: const InputDecoration(labelText: 'कीमत')),
          TextField(controller: dc, decoration: const InputDecoration(labelText: 'विवरण')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द')),
          FilledButton(onPressed: () {
            if (nc.text.trim().isEmpty) return;
            if (ex == null) {
              cat.items.add(FoodItemModel(id: 'i_${DateTime.now().millisecondsSinceEpoch}', name: nc.text.trim(), price: pc.text.trim(), description: dc.text.trim()));
            } else {
              ex.name = nc.text.trim(); ex.price = pc.text.trim(); ex.description = dc.text.trim();
            }
            widget.onCategoriesUpdated(); Navigator.pop(ctx);
          }, child: const Text('सेव')),
        ],
      ));
    }

    return ListView(padding: const EdgeInsets.all(14), children: [
      Row(children: [
        const Expanded(child: Text('कस्टमर नियंत्रण', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
        FilledButton(onPressed: () => catDialog(), child: const Text('+ कैटेगरी')),
      ]),
      ...List.generate(widget.categories.length, (ci) {
        final c = widget.categories[ci];
        return Card(margin: const EdgeInsets.only(top: 12), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(c.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
            Switch(value: c.isEnabled, onChanged: (v) { c.isEnabled = v; widget.onCategoriesUpdated(); }),
          ]),
          Wrap(spacing: 6, children: [
            OutlinedButton(onPressed: () => catDialog(ex: c), child: const Text('एडिट')),
            OutlinedButton(onPressed: () => itemDialog(c), child: const Text('+ प्रोडक्ट')),
            OutlinedButton(onPressed: () { widget.categories.removeAt(ci); widget.onCategoriesUpdated(); }, child: const Text('डिलीट')),
          ]),
          ...List.generate(c.items.length, (ii) {
            final it = c.items[ii];
            return ListTile(
              title: Text('${it.name} (${it.price})'),
              subtitle: Text(it.description),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Switch(value: it.isEnabled, onChanged: (v) { it.isEnabled = v; widget.onCategoriesUpdated(); }),
                IconButton(icon: const Icon(Icons.edit), onPressed: () => itemDialog(c, ex: it)),
                IconButton(icon: const Icon(Icons.delete), onPressed: () { c.items.removeAt(ii); widget.onCategoriesUpdated(); }),
              ]),
            );
          }),
        ])));
      }),
    ]);
  }
}
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          children: [
            ActionChip(
              label: const Text('जैन व सात्विक श्रेणी'),
              onPressed: () {
                _chatInputController.text = 'जैन व सात्विक विशेष श्रेणी जोड़ने का सजेशन दो';
                _sendChat(askSug: true);
              },
            ),
            const SizedBox(width: 6),
            ActionChip(
              label: const Text('आज का विशेष बैनर'),
              onPressed: () {
                _chatInputController.text = 'होम स्क्रीन पर आज का विशेष ऑफर बैनर बनाने का सजेशन दो';
                _sendChat(askSug: true);
              },
            ),
            const SizedBox(width: 6),
            ActionChip(
              label: const Text('ब्रांड टैगलाइन सुधार'),
              onPressed: () {
                _chatInputController.text = 'शुद्ध शाकाहारी ब्रांड टैगलाइन को और आकर्षक बनाने का सजेशन दो';
                _sendChat(askSug: true);
              },
            ),
          ],
        ),
      ),
