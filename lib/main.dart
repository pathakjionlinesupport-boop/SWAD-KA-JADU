import 'package:flutter/material.dart';

void main() => runApp(const SwadApp());

enum Screen { welcome, home, cats, menu, search, details, cart, summary, profile, history, support }

class Dish {
  final String id, cat, hi, en, descHi, descEn;
  final int price;
  final IconData icon;
  final Color bg;
  const Dish(this.id, this.cat, this.hi, this.en, this.price, this.descHi, this.descEn, this.icon, this.bg);
  String name(bool h) => h ? hi : en;
  String desc(bool h) => h ? descHi : descEn;
}

class SwadApp extends StatefulWidget {
  const SwadApp({super.key});
  @override
  State<SwadApp> createState() => _SwadAppState();
}

class _SwadAppState extends State<SwadApp> {
  static const _bg = Color(0xFFFAF7F2), _crimson = Color(0xFFB83B14), _gold = Color(0xFFD9822B),
      _green = Color(0xFF1B5E20), _ink = Color(0xFF1F1A17), _muted = Color(0xFF635952), _line = Color(0xFFE5DDD2);

  bool _hi = true;
  Screen _scr = Screen.welcome;
  String _cat = 'all', _dishId = '1', _q = '';
  final Map<String, int> _cart = {'1': 1, '5': 1};
  final TextEditingController _ctrl = TextEditingController();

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
    Dish('1', 'meals', 'शाही पनीर व बटर नान', 'Shahi Paneer & Butter Naan', 240, 'शाही ग्रेवी में पनीर व नान।', 'Paneer curry with butter naan.', Icons.soup_kitchen, Color(0xFFF8D8B8)),
    Dish('2', 'breakfast', 'आलू प्याज़ पराठा', 'Aloo Pyaz Paratha', 120, 'दही व अचार के साथ गरम पराठा।', 'Spiced paratha with curd.', Icons.breakfast_dining, Color(0xFFFCE4BE)),
    Dish('3', 'fast', 'क्रिस्पी वेज बर्गर', 'Crispy Veg Burger', 145, 'करारी वेज पैटी व ताज़ा सलाद।', 'Crisp veg patty & greens.', Icons.lunch_dining, Color(0xFFFAEAAC)),
    Dish('4', 'snacks', 'खस्ता समोसा (2 pcs)', 'Crispy Samosa (2 pcs)', 60, 'चटनी के साथ सुनहरा समोसा।', 'Golden samosa with chutney.', Icons.bakery_dining, Color(0xFFEBD7C8)),
    Dish('5', 'chinese', 'वेज हक्का नूडल्स', 'Veg Hakka Noodles', 160, 'ताज़ा सब्ज़ियों संग नूडल्स।', 'Wok-tossed veg noodles.', Icons.ramen_dining, Color(0xFFD5DCF4)),
    Dish('6', 'south', 'मसाला डोसा व सांबर', 'Masala Dosa & Sambar', 135, 'करारा डोसा, सांबर व चटनी।', 'Crisp dosa with sambar.', Icons.restaurant, Color(0xFFCBE8E2)),
  ];
    @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _t(String h, String e) => _hi ? h : e;
  String _catLabel(String id) {
    final c = _cats.firstWhere((x) => x[0] == id, orElse: () => _cats[0]);
    return _hi ? c[1] : c[2];
  }

  Dish _d(String id) => _dishes.firstWhere((x) => x.id == id, orElse: () => _dishes[0]);
  int get _cnt => _cart.values.fold(0, (a, b) => a + (b > 0 ? b : 0));
  int get _sub => _cart.entries.fold(0, (s, e) => s + (e.value > 0 ? _d(e.key).price * e.value : 0));

  void _qty(String id, int v) => setState(() => v <= 0 ? _cart.remove(id) : _cart[id] = v);
  void _go(Screen s) => setState(() => _scr = s);
  void _openCat(String id) => setState(() { _cat = id; _scr = Screen.menu; });
  void _openDish(String id) => setState(() { _dishId = id; _scr = Screen.details; });

  int _tab() => _scr == Screen.cats ? 1 : (_scr == Screen.menu || _scr == Screen.search || _scr == Screen.details) ? 2 : (_scr == Screen.cart || _scr == Screen.summary) ? 3 : (_scr == Screen.profile || _scr == Screen.history || _scr == Screen.support) ? 4 : 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SWAD KA JADU',
      theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: _bg, colorScheme: ColorScheme.fromSeed(seedColor: _crimson, primary: _crimson)),
      home: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: _ink,
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SWAD KA JADU', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text(_t('स्वाद का जादू • शुद्ध शाकाहारी', 'स्वाद का जादू • Pure Veg'), style: const TextStyle(fontSize: 11, color: _muted)),
          ]),
          actions: [
            IconButton(icon: const Icon(Icons.search), onPressed: () => _go(Screen.search)),
            TextButton(onPressed: () => setState(() => _hi = !_hi), child: Text(_hi ? 'EN' : 'हिंदी', style: const TextStyle(fontWeight: FontWeight.bold, color: _crimson))),
          ],
        ),
        body: SafeArea(child: _body()),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab(),
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFFBE7DF),
          onDestinationSelected: (i) => _go([Screen.home, Screen.cats, Screen.menu, Screen.cart, Screen.profile][i]),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), label: _t('होम', 'Home')),
            NavigationDestination(icon: const Icon(Icons.grid_view), label: _t('श्रेणी', 'Cats')),
            NavigationDestination(icon: const Icon(Icons.restaurant_menu), label: _t('मेन्यू', 'Menu')),
            NavigationDestination(icon: const Icon(Icons.shopping_bag_outlined), label: '${_t("कार्ट", "Cart")} ($_cnt)'),
            NavigationDestination(icon: const Icon(Icons.person_outline), label: _t('प्रोफाइल', 'Profile')),
          ],
        ),
      ),
    );
  }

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
      };
    Widget _welcome() => ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2B140A), _crimson]), borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _veg(),
            const SizedBox(height: 12),
            const Text('SWAD KA JADU', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
            Text(_t('स्वाद का जादू', 'स्वाद का जादू'), style: const TextStyle(fontSize: 15, color: Color(0xFFFFDFB0))),
            const SizedBox(height: 8),
            Text(_t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            Text(_hi ? 'Har zubaan par karein kaabu' : 'हर जुबान पर करें काबू', style: const TextStyle(fontSize: 12, color: Color(0xFFF7E4C6))),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 8, children: [
              FilledButton(style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: _ink), onPressed: () => _go(Screen.home), child: Text(_t('आगे बढ़ें', 'Continue'), style: const TextStyle(fontWeight: FontWeight.bold))),
              OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)), onPressed: () => _go(Screen.menu), child: Text(_t('मेन्यू देखें', 'Menu'))),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: _cats.skip(1).map((c) => ActionChip(label: Text(_hi ? c[1] : c[2]), onPressed: () => _openCat(c[0]))).toList()),
      ]);

  Widget _home() {
    final hero = _dishes.first;
    return ListView(padding: const EdgeInsets.all(14), children: [
      Text(_t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _muted)),
      const SizedBox(height: 8),
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _img(hero, 140),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(hero.name(_hi), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          Text('₹${hero.price}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _crimson)),
        ]),
        const SizedBox(height: 4),
        Text(hero.desc(_hi), style: const TextStyle(fontSize: 13, color: _muted)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [_addBtn(hero), OutlinedButton(onPressed: () => _openDish(hero.id), child: Text(_t('विवरण', 'Details')))]),
      ])),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(_t('श्रेणियाँ', 'Categories'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        TextButton(onPressed: () => _go(Screen.cats), child: Text(_t('सभी', 'All'))),
      ]),
      SizedBox(
        height: 68,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _cats.length - 1,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final c = _cats[i + 1];
            return InkWell(onTap: () => _openCat(c[0]), child: Container(width: 114, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _line)), child: Center(child: Text(_hi ? c[1] : c[2], textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)))));
          },
        ),
      ),
      const SizedBox(height: 14),
      Text(_t('खास व्यंजन', 'Featured'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ..._dishes.take(4).map(_tile),
    ]);
  }
    Widget _categories() => ListView(padding: const EdgeInsets.all(14), children: [
        Text(_t('भोजन श्रेणियाँ', 'Food Categories'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ..._cats.skip(1).map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _box(InkWell(
                onTap: () => _openCat(c[0]),
                child: Row(children: [_veg(), const SizedBox(width: 12), Expanded(child: Text(_hi ? c[1] : c[2], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))), const Icon(Icons.chevron_right, color: _muted)]),
              )),
            )),
      ]);

  Widget _menu() {
    final items = _dishes.where((d) => _cat == 'all' || d.cat == _cat).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: _cats.map((c) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(_hi ? c[1] : c[2]), selected: _cat == c[0], selectedColor: const Color(0xFFFBE7DF), onSelected: (_) => setState(() => _cat = c[0])))).toList()),
      ),
      const SizedBox(height: 12),
      ...items.map(_tile),
    ]);
  }
    Widget _search() {
    final q = _q.trim().toLowerCase();
    final list = _dishes.where((d) => (_cat == 'all' || d.cat == _cat) && (q.isEmpty || d.hi.toLowerCase().contains(q) || d.en.toLowerCase().contains(q) || d.descHi.toLowerCase().contains(q) || d.descEn.toLowerCase().contains(q))).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      TextField(
        controller: _ctrl,
        onChanged: (v) => setState(() => _q = v),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _q.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () { _ctrl.clear(); setState(() => _q = ''); }),
          hintText: _t('डिश खोजें...', 'Search dishes...'),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: _cats.map((c) => FilterChip(label: Text(_hi ? c[1] : c[2]), selected: _cat == c[0], selectedColor: const Color(0xFFFBE7DF), onSelected: (_) => setState(() => _cat = c[0]))).toList()),
      const SizedBox(height: 12),
      ...list.map(_tile),
    ]);
  }

  Widget _details() {
    final d = _d(_dishId);
    final q = _cart[d.id] ?? 0;
    return ListView(padding: const EdgeInsets.all(14), children: [
      _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _img(d, 170),
        const SizedBox(height: 12),
        Row(children: [_veg(), const SizedBox(width: 8), Text(_catLabel(d.cat), style: const TextStyle(fontSize: 12, color: _muted))]),
        const SizedBox(height: 6),
        Text(d.name(_hi), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        Text('₹${d.price}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _crimson)),
        const SizedBox(height: 8),
        Text(d.desc(_hi), style: const TextStyle(fontSize: 14, color: _muted)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(_t('मात्रा:', 'Qty:'), style: const TextStyle(fontWeight: FontWeight.bold)), _step(d.id, q)]),
        const SizedBox(height: 12),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: _crimson, foregroundColor: Colors.white), onPressed: () { if (q == 0) _qty(d.id, 1); _go(Screen.cart); }, child: Text(_t('कार्ट देखें', 'Go to Cart'))),
      ])),
    ]);
  }
    Widget _cartView() {
    final entries = _cart.entries.where((e) => e.value > 0).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      Text(_t('आपका कार्ट', 'Your Cart'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      if (entries.isEmpty)
        _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_t('कार्ट खाली है।', 'Cart is empty.')), const SizedBox(height: 8), FilledButton(onPressed: () => _go(Screen.menu), child: Text(_t('मेन्यू', 'Menu')))]))
      else ...[
        ...entries.map((e) {
          final d = _d(e.key);
          return Padding(padding: const EdgeInsets.only(bottom: 10), child: _box(Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.name(_hi), style: const TextStyle(fontWeight: FontWeight.bold)), Text('₹${d.price * e.value}', style: const TextStyle(color: _muted))])), _step(d.id, e.value)])));
        }),
        _box(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${_t("कुल राशि", "Subtotal")}: ₹$_sub', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _crimson)),
          const SizedBox(height: 10),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: _crimson, foregroundColor: Colors.white), onPressed: () => _go(Screen.summary), child: Text(_t('ऑर्डर सारांश (UI)', 'Order Summary (UI)'))),
        ])),
      ],
    ]);
  }

  Widget _summary() => ListView(padding: const EdgeInsets.all(14), children: [
        _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_t('ऑर्डर सारांश (केवल UI)', 'Order Summary (UI)'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ..._cart.entries.where((e) => e.value > 0).map((e) => Text('${_d(e.key).name(_hi)} × ${e.value} — ₹${_d(e.key).price * e.value}')),
          const Divider(height: 16),
          Text('${_t("कुल", "Total")}: ₹$_sub', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _crimson)),
        ])),
      ]);

  Widget _profile() => ListView(padding: const EdgeInsets.all(14), children: [
        _box(Column(children: [
          ListTile(title: Text(_t('भाषा', 'Language')), trailing: Switch(value: _hi, onChanged: (v) => setState(() => _hi = v))),
          ListTile(title: Text(_t('ऑर्डर हिस्ट्री (UI)', 'Order History (UI)')), trailing: const Icon(Icons.chevron_right), onTap: () => _go(Screen.history)),
          ListTile(title: Text(_t('सहायता (UI)', 'Support (UI)')), trailing: const Icon(Icons.chevron_right), onTap: () => _go(Screen.support)),
        ])),
      ]);

  Widget _history() => ListView(padding: const EdgeInsets.all(14), children: [_box(Text(_t('नमूना ऑर्डर हिस्ट्री (UI Preview): कोई लाइव ऑर्डर नहीं।', 'Sample Order History (UI Preview): No live orders.')))]);
  Widget _support() => ListView(padding: const EdgeInsets.all(14), children: [_box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('SWAD KA JADU', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), Text(_t('हर जुबान पर करें काबू', 'Har zubaan par karein kaabu'), style: const TextStyle(color: _crimson)), Text(_t('सहायता सेक्शन (केवल UI)।', 'Support section (UI only).'), style: const TextStyle(color: _muted))]))]);

  Widget _tile(Dish d) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _box(Row(children: [
          InkWell(onTap: () => _openDish(d.id), child: _img(d, 64, w: 64)),
          const SizedBox(width: 10),
          Expanded(child: InkWell(onTap: () => _openDish(d.id), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.name(_hi), style: const TextStyle(fontWeight: FontWeight.w700)), Text(d.desc(_hi), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: _muted)), Text('₹${d.price}', style: const TextStyle(fontWeight: FontWeight.w800, color: _crimson))]))),
          _addBtn(d),
        ])),
      );

  Widget _addBtn(Dish d) {
    final q = _cart[d.id] ?? 0;
    return q == 0 ? FilledButton.tonal(onPressed: () => _qty(d.id, 1), child: Text(_t('जोड़ें', 'Add'))) : _step(d.id, q);
  }

  Widget _step(String id, int q) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton.filledTonal(visualDensity: VisualDensity.compact, onPressed: () => _qty(id, q - 1), icon: const Icon(Icons.remove, size: 16)),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text('$q')),
        IconButton.filledTonal(visualDensity: VisualDensity.compact, onPressed: () => _qty(id, q + 1), icon: const Icon(Icons.add, size: 16)),
      ]);

  Widget _img(Dish d, double h, {double? w}) => Container(width: w ?? double.infinity, height: h, decoration: BoxDecoration(color: d.bg, borderRadius: BorderRadius.circular(12)), child: Center(child: Icon(d.icon, size: w == null ? 42 : 26, color: _crimson)));
  Widget _veg() => Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _green, width: 1.5), borderRadius: BorderRadius.circular(4)), child: const Icon(Icons.circle, size: 8, color: _green));
  Widget _box(Widget child) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)), child: child);
}
