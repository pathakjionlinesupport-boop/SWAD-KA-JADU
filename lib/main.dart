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
  final String sender, text, model, timeLabel;
  const ChatEntry({
    required this.sender,
    required this.text,
    required this.model,
    required this.timeLabel,
  });
}

class DraftItem {
  final String id, titleHi, titleEn, summaryHi, summaryEn, targetArea;
  final String impactHi, impactEn, costType, estCost, riskHi, riskEn, previewHi, previewEn;
  final DraftStatus status;

  const DraftItem({
    required this.id,
    required this.titleHi,
    required this.titleEn,
    required this.summaryHi,
    required this.summaryEn,
    required this.targetArea,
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

  DraftItem copyWith({DraftStatus? status, String? previewHi, String? previewEn}) => DraftItem(
        id: id,
        titleHi: titleHi,
        titleEn: titleEn,
        summaryHi: summaryHi,
        summaryEn: summaryEn,
        targetArea: targetArea,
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

  static const List<String> _availableAiModels = ['Gemini 3.5'];

  bool _hi = true;
  Screen _scr = Screen.welcome;
  String _cat = 'all', _dishId = '1', _q = '';
  String _selectedModel = 'Gemini 3.5';
  int _secretTapCount = 0;

  final Map<String, int> _cart = {'1': 1, '5': 1};
  final TextEditingController _ctrl = TextEditingController();
  final TextEditingController _chatCtrl = TextEditingController();

  final List<ChatEntry> _chatLog = [
    const ChatEntry(
      sender: 'Owner',
      text: 'नमस्ते, मेन्यू की तैयारी का UI ड्राफ्ट तैयार रखें।',
      model: 'Gemini 3.5',
      timeLabel: 'Local UI Log',
    ),
  ];

  final List<DraftItem> _drafts = [
    const DraftItem(
      id: 'DRF-01',
      titleHi: 'होम बैनर में मौसमी शाकाहारी हाइलाइट',
      titleEn: 'Seasonal Veg Highlight on Home Banner',
      summaryHi: 'होम स्क्रीन पर ताज़ा शाकाहारी व्यंजन हाइलाइट कार्ड का लेआउट प्रस्ताव।',
      summaryEn: 'Proposed layout note for seasonal vegetarian dish highlight on Home.',
      targetArea: 'Home Screen / UI Layout',
      impactHi: 'होम स्क्रीन पर दृश्य स्पष्टता बढ़ सकती है।',
      impactEn: 'May improve visual clarity on Home screen.',
      costType: 'Free / Open Source',
      estCost: '₹0 (Local UI)',
      riskHi: 'बिना Owner मंजूरी के कोई बदलाव लागू नहीं होगा।',
      riskEn: 'No change applies without explicit Owner approval.',
      previewHi: 'Preview: स्वागत बैनर के नीचे मौसमी शाकाहारी कार्ड का स्थान।',
      previewEn: 'Preview: Reserved seasonal veg card slot below hero card.',
    ),
    const DraftItem(
      id: 'DRF-02',
      titleHi: 'साउथ इंडियन श्रेणी विवरण अपडेट',
      titleEn: 'South Indian Category Caption Refinement',
      summaryHi: 'साउथ इंडियन श्रेणी के संक्षिप्त विवरण को और स्पष्ट करने का प्रस्ताव।',
      summaryEn: 'Proposal to refine short caption for South Indian category.',
      targetArea: 'Categories & Menu Filter',
      impactHi: 'श्रेणी चुनने में ग्राहक को स्पष्ट संकेत मिलेगा।',
      impactEn: 'Clearer category context when browsing.',
      costType: 'Free / Open Source',
      estCost: '₹0 (Local UI)',
      riskHi: 'केवल स्थानीय ड्राफ्ट स्थिति बदलेगी; लाइव डेटा नहीं है।',
      riskEn: 'Updates local draft state only; no live backend.',
      previewHi: 'Preview: करारे डोसे, सांबर व नारियल चटनी का स्पष्ट विवरण।',
      previewEn: 'Preview: Crisp dosas, sambar, and coconut chutney caption.',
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

  static const List<List<String>> _settingsSections = [
    ['1', 'Home Screen Settings', 'होम स्क्रीन सेटिंग्स'],
    ['2', 'Menu Management', 'मेन्यू प्रबंधन'],
    ['3', 'Food Items Management', 'फ़ूड आइटम प्रबंधन'],
    ['4', 'Categories Management', 'श्रेणी प्रबंधन'],
    ['5', 'Price Management', 'मूल्य प्रबंधन'],
    ['6', 'Stock और Availability', 'स्टॉक और उपलब्धता'],
    ['7', 'Offers और Discounts', 'ऑफ़र और छूट'],
    ['8', 'Orders Management', 'ऑर्डर प्रबंधन'],
    ['9', 'Customer Settings', 'ग्राहक सेटिंग्स'],
    ['10', 'Language Settings', 'भाषा सेटिंग्स'],
    ['11', 'App Design और Appearance', 'ऐप डिज़ाइन और दिखावट'],
    ['12', 'AI Models Management', 'AI मॉडल प्रबंधन'],
    ['13', 'AI Permissions और Roles', 'AI अनुमतियाँ और भूमिकाएँ'],
    ['14', 'Application Configuration', 'एप्लिकेशन कॉन्फ़िगरेशन'],
    ['15', 'Activity Logs और History', 'गतिविधि लॉग और हिस्ट्री'],
    ['16', 'Backup और Restore', 'बैकअप और रिस्टोर'],
    ['17', 'Future Integrations', 'भविष्य के एकीकरण'],
  ];
    @override
  void dispose() {
    _ctrl.dispose();
    _chatCtrl.dispose();
    super.dispose();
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

  void _sendChatMessage() {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _chatLog.add(ChatEntry(
        sender: 'Owner',
        text: text,
        model: _selectedModel,
        timeLabel: 'Local UI',
      ));
      _chatCtrl.clear();
    });
  }

  void _setDraftStatus(String draftId, DraftStatus nextStatus) {
    setState(() {
      final idx = _drafts.indexWhere((item) => item.id == draftId);
      if (idx == -1) return;
      final current = _drafts[idx];
      if (nextStatus == DraftStatus.optionRequested) {
        _drafts[idx] = current.copyWith(
          status: DraftStatus.optionRequested,
          previewHi:
              '${current.previewHi} [दूसरा विकल्प अनुरोध दर्ज — अगला चरण]',
          previewEn:
              '${current.previewEn} [Alternative option queued — Next Phase]',
        );
      } else {
        _drafts[idx] = current.copyWith(status: nextStatus);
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
          onPressed: () => _go(
            _scr == Screen.adminHub ? Screen.menu : Screen.adminHub,
          ),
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
                      ? _t('सेटिंग्स (17 सेक्शन)', 'Settings (17 Sections)')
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
                      _t('Owner Control Center • Owner मंजूरी अनिवार्य',
                          'Owner Control Center • Owner Approval Required'),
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
                        items: _availableAiModels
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
              const SizedBox(height: 4),
              Text(
                _t(
                  'स्थानीय UI लॉग (कोई लाइव AI कनेक्शन नहीं; बदलाव पहले Draft में आते हैं)।',
                  'Local UI log only (no live AI API; proposals go to Draft Box).',
                ),
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
              const SizedBox(height: 10),
              Container(
                constraints: const BoxConstraints(minHeight: 150, maxHeight: 230),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _line),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _chatLog.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final msg = _chatLog[i];
                    return Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${msg.sender} • ${msg.model} (${msg.timeLabel})',
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _muted),
                          ),
                          const SizedBox(height: 2),
                          Text(msg.text, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatCtrl,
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
                    onPressed: _sendChatMessage,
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
                    Text(_t('Draft Box (अलग सेक्शन)', 'Draft Box (Separate)'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      '${_t("लंबित ड्राफ्ट", "Pending Drafts")}: $pendingCount / ${_drafts.length}',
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
        DraftStatus.accepted =>
          _t('स्वीकृत — लागू करना अगला चरण', 'Accepted — Apply Next Phase'),
        DraftStatus.rejected => _t('अस्वीकृत (Rejected)', 'Rejected'),
        DraftStatus.optionRequested =>
          _t('दूसरा विकल्प माँगा गया — अगला चरण', 'Another Option — Next Phase'),
      };

  Widget _adminDrafts() => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _box(
            Text(
              _t(
                'Draft Box Chat Box से अलग है। यहाँ वास्तविक कोड/ऐप अप्लाय अगले चरण में जुड़ेगा।',
                'Draft Box is separate from Chat Box. Live apply connects in the next phase.',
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
                        Text(_statusText(d.status),
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700)),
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
                        '${_t("क्या/कहाँ बदलेगा", "Target")}: ${d.targetArea}',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                    Text(
                        '${_t("प्रभाव", "Impact")}: ${_hi ? d.impactHi : d.impactEn}',
                        style: const TextStyle(fontSize: 12, color: _muted)),
                    Text(
                        '${_t("लागत/प्रकार", "Cost/Type")}: ${d.costType} • ${d.estCost}',
                        style: const TextStyle(fontSize: 12, color: _muted)),
                    Text(
                        '${_t("जोखिम/सावधानी", "Risk")}: ${_hi ? d.riskHi : d.riskEn}',
                        style: const TextStyle(fontSize: 12, color: _muted)),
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
            Text(
              _t(
                'सभी 17 नियंत्रण सेक्शन का UI ढाँचा यहाँ उपलब्ध है। वास्तविक नियंत्रण अगले चरणों में जुड़ेंगे।',
                'UI layout for all 17 control sections. Live controls connect in later phases.',
              ),
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
          ),
          const SizedBox(height: 10),
          ..._settingsSections.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _box(
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: const Color(0xFFFBE7DF),
                    child: Text(s[0],
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _crimson)),
                  ),
                  title: Text(_hi ? '${s[2]} (${s[1]})' : s[1],
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    _t('UI तैयार • आगामी चरण', 'UI Ready • Next Phase'),
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                ),
              ),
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
