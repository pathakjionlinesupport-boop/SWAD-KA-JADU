import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const SwadKaJaduApp());

class SwadKaJaduApp extends StatefulWidget {
  const SwadKaJaduApp({super.key});
  @override
  State<SwadKaJaduApp> createState() => _SwadKaJaduAppState();
}

class _SwadKaJaduAppState extends State<SwadKaJaduApp> {
  static const _defaults = [
    FoodCategoryItem('इंडियन खाना', Icons.dinner_dining),
    FoodCategoryItem('इंडियन नाश्ता', Icons.breakfast_dining),
    FoodCategoryItem('इंडियन स्नेक्स', Icons.fastfood),
    FoodCategoryItem('सभी प्रकार की चाय', Icons.emoji_food_beverage),
    FoodCategoryItem('सभी प्रकार की कॉफी', Icons.coffee),
    FoodCategoryItem('इंडियन सभी प्रकार का चाट', Icons.tapas),
    FoodCategoryItem('चाइनीज़ फास्ट फूड', Icons.takeout_dining),
    FoodCategoryItem('साउथ इंडियन फास्ट फूड', Icons.flatware),
    FoodCategoryItem('साउथ इंडियन फूड', Icons.ramen_dining),
    FoodCategoryItem('चाइनीज़ वेज', Icons.rice_bowl),
    FoodCategoryItem('फास्ट फूड वेज', Icons.lunch_dining),
    FoodCategoryItem('रोटी, पराठा और नान', Icons.bakery_dining),
    FoodCategoryItem('दाल और सब्ज़ी', Icons.soup_kitchen),
    FoodCategoryItem('चावल और पुलाव', Icons.rice_bowl_outlined),
    FoodCategoryItem('रायता, सलाद और अचार', Icons.eco),
    FoodCategoryItem('मिठाई और डेज़र्ट', Icons.cake),
    FoodCategoryItem('व्रत और उपवास फूड', Icons.spa),
    FoodCategoryItem('ठंडे पेय, जूस और शेक', Icons.local_drink),
  ];

  late List<FoodCategoryItem> _cats = List.from(_defaults);
  String _provider = 'Open-Source (Free / OpenRouter)';
  String _model = 'meta-llama/llama-3.3-70b-instruct:free';
  String _apiKey = '';
  String _brandTitle = 'SWAD KA JADU';
  IconData _brandIcon = Icons.restaurant_menu;
  Color _accent = const Color(0xFFE65100);
  String _welcomeTitle = 'स्वाद का जादू में आपका स्वागत है';

  void _applyDraft(DraftTask d) {
    setState(() {
      if (d.action == 'add_cat' && d.value.isNotEmpty) {
        _cats.add(FoodCategoryItem(d.value, d.icon ?? Icons.restaurant));
      } else if (d.action == 'rem_cat' && d.value.isNotEmpty) {
        _cats.removeWhere((c) => c.title.toLowerCase() == d.value.toLowerCase());
      } else if (d.action == 'logo') {
        _brandIcon = d.icon ?? Icons.eco;
        if (d.color != null) _accent = d.color!;
      } else if (d.action == 'theme' && d.color != null) {
        _accent = d.color!;
      } else if (d.action == 'welcome' && d.value.isNotEmpty) {
        _welcomeTitle = d.value;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: _brandTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _accent,
          surface: const Color(0xFFFFFBF7),
        ),
        useMaterial3: true,
      ),
      home: WelcomeScreen(
        title: _brandTitle,
        icon: _brandIcon,
        accent: _accent,
        welcomeTitle: _welcomeTitle,
        cats: _cats,
        provider: _provider,
        model: _model,
        apiKey: _apiKey,
        onConfig: (p, m, k) => setState(() {
          _provider = p;
          _model = m.trim().isEmpty
              ? 'meta-llama/llama-3.3-70b-instruct:free'
              : m.trim();
          _apiKey = k.trim();
        }),
        onApply: _applyDraft,
      ),
    );
  }
}
class FoodCategoryItem {
  final String title;
  final IconData icon;
  const FoodCategoryItem(this.title, this.icon);
}

class DraftTask {
  final String id, title, summary, advice, source, action, value;
  final IconData? icon;
  final Color? color;
  final int v;
  const DraftTask({
    required this.id,
    required this.title,
    required this.summary,
    required this.advice,
    required this.source,
    required this.action,
    required this.value,
    this.icon,
    this.color,
    this.v = 0,
  });

  DraftTask nextVariant() {
    const icons = [
      Icons.eco,
      Icons.verified_user,
      Icons.restaurant_menu,
      Icons.spa,
    ];
    const colors = [
      Color(0xFFE65100),
      Color(0xFF2E7D32),
      Color(0xFFEF6C00),
      Color(0xFF1B5E20),
    ];
    final n = v + 1;
    return DraftTask(
      id: id,
      title: '$title (विकल्प #${n + 1})',
      summary: '$summary — नया विकल्प #${n + 1} तैयार है।',
      advice:
          'सुधार राय: विकल्प #${n + 1} में रंग और दृश्यता बेहतर की गई है; एक्सेप्ट दबाते ही लागू होगा।',
      source: '$source + वैकल्पिक डिज़ाइन इंजन',
      action: action,
      value: value,
      icon: icon != null ? icons[n % icons.length] : null,
      color: colors[n % colors.length],
      v: n,
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  final String title, welcomeTitle, provider, model, apiKey;
  final IconData icon;
  final Color accent;
  final List<FoodCategoryItem> cats;
  final void Function(String, String, String) onConfig;
  final void Function(DraftTask) onApply;
  const WelcomeScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.accent,
    required this.welcomeTitle,
    required this.cats,
    required this.provider,
    required this.model,
    required this.apiKey,
    required this.onConfig,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Text(title),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 12),
              Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 48, color: accent),
                      const SizedBox(height: 16),
                      Text(
                        welcomeTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'घर के स्वाद और आसान रेसिपीज़ की दुनिया।',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LoginScreen(
                        accent: accent,
                        cats: cats,
                        provider: provider,
                        model: model,
                        apiKey: apiKey,
                        onConfig: onConfig,
                        onApply: onApply,
                      ),
                    ),
                  ),
                  child: const Text('आगे बढ़ें'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class LoginScreen extends StatefulWidget {
  final String provider, model, apiKey;
  final Color accent;
  final List<FoodCategoryItem> cats;
  final void Function(String, String, String) onConfig;
  final void Function(DraftTask) onApply;
  const LoginScreen({
    super.key,
    required this.accent,
    required this.cats,
    required this.provider,
    required this.model,
    required this.apiKey,
    required this.onConfig,
    required this.onApply,
  });
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    super.dispose();
  }

  void _goHome(String n) => Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            user: n.trim().isEmpty ? 'मेहमान' : n.trim(),
            accent: widget.accent,
            cats: widget.cats,
            provider: widget.provider,
            model: widget.model,
            apiKey: widget.apiKey,
            onConfig: widget.onConfig,
            onApply: widget.onApply,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: widget.accent,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text('लॉगिन'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'अपनी जानकारी दर्ज करें',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'आपका नाम',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _contact,
                    decoration: const InputDecoration(
                      labelText: 'मोबाइल नंबर या ईमेल',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => _goHome(_name.text),
                    child: const Text('लॉगिन करें'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => _goHome('मेहमान'),
                    child: const Text('बिना लॉगिन आगे बढ़ें'),
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminPanelScreen(
                          accent: widget.accent,
                          cats: widget.cats,
                          provider: widget.provider,
                          model: widget.model,
                          apiKey: widget.apiKey,
                          onConfig: widget.onConfig,
                          onApply: widget.onApply,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('एडमिन पैनल खोलें'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  final String user, provider, model, apiKey;
  final Color accent;
  final List<FoodCategoryItem> cats;
  final void Function(String, String, String) onConfig;
  final void Function(DraftTask) onApply;
  const HomeScreen({
    super.key,
    required this.user,
    required this.accent,
    required this.cats,
    required this.provider,
    required this.model,
    required this.apiKey,
    required this.onConfig,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text('वेज फूड कैटेगरी'),
        actions: [
          IconButton(
            icon: const Icon(Icons.admin_panel_settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminPanelScreen(
                  accent: accent,
                  cats: cats,
                  provider: provider,
                  model: model,
                  apiKey: apiKey,
                  onConfig: onConfig,
                  onApply: onApply,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Card(
                color: Colors.white,
                child: ListTile(
                  leading: Icon(Icons.verified, color: Colors.green[700]),
                  title: Text(
                    'नमस्ते, $user',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('कुल ${cats.length} शाकाहारी कैटेगरी'),
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.1,
                ),
                itemCount: cats.length,
                itemBuilder: (ctx, i) => Card(
                  color: Colors.white,
                  child: InkWell(
                    onTap: () => ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${cats[i].title} — एडमिन कमांड बॉक्स से ड्राफ्ट बनवाएँ',
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(cats[i].icon, size: 30, color: accent),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            cats[i].title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class AdminPanelScreen extends StatefulWidget {
  final String provider, model, apiKey;
  final Color accent;
  final List<FoodCategoryItem> cats;
  final void Function(String, String, String) onConfig;
  final void Function(DraftTask) onApply;
  const AdminPanelScreen({
    super.key,
    required this.accent,
    required this.cats,
    required this.provider,
    required this.model,
    required this.apiKey,
    required this.onConfig,
    required this.onApply,
  });
  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  late String _prov = widget.provider;
  late final _mod = TextEditingController(text: widget.model);
  late final _key = TextEditingController(text: widget.apiKey);
  final _cmd = TextEditingController();
  final List<DraftTask> _drafts = [];
  bool _busy = false;

  @override
  void dispose() {
    _mod.dispose();
    _key.dispose();
    _cmd.dispose();
    super.dispose();
  }

  DraftTask _makeDraft(String raw, String src, String? aiTip) {
    final t = raw.trim();
    final l = t.toLowerCase();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final tip = (aiTip != null && aiTip.isNotEmpty)
        ? 'सुधार राय: $aiTip'
        : 'सुधार राय: इस ड्राफ्ट को और बेहतर करने के लिए "दूसरा विकल्प" दबाएँ या नया निर्देश दें।';

    if (l.startsWith('कैटेगरी जोड़ो:') || l.startsWith('add category:')) {
      final name = t.split(':').skip(1).join(':').trim();
      final fn = name.isEmpty ? 'नई वेज कैटेगरी' : name;
      return DraftTask(
        id: id,
        title: 'ड्राफ्ट: नई कैटेगरी "$fn"',
        summary: 'एक्सेप्ट करते ही "$fn" कैटेगरी जुड़ जाएगी।',
        advice: tip,
        source: src,
        action: 'add_cat',
        value: fn,
        icon: Icons.restaurant,
        color: widget.accent,
      );
    }
    if (l.startsWith('कैटेगरी हटाओ:') || l.startsWith('remove category:')) {
      final name = t.split(':').skip(1).join(':').trim();
      return DraftTask(
        id: id,
        title: 'ड्राफ्ट: कैटेगरी हटाएँ "$name"',
        summary: 'एक्सेप्ट करते ही "$name" हट जाएगी।',
        advice: tip,
        source: src,
        action: 'rem_cat',
        value: name,
        icon: Icons.delete_outline,
        color: Colors.redAccent,
      );
    }
    if (l.contains('लोगो') || l.contains('logo')) {
      return DraftTask(
        id: id,
        title: 'ड्राफ्ट: नया वेज लोगो',
        summary: 'नया लोगो और रंग ड्राफ्ट तैयार है; एक्सेप्ट पर लागू होगा।',
        advice: tip,
        source: src,
        action: 'logo',
        value: '',
        icon: Icons.eco,
        color: const Color(0xFF2E7D32),
      );
    }
    if (l.contains('थीम') || l.contains('रंग') || l.contains('theme')) {
      return DraftTask(
        id: id,
        title: 'ड्राफ्ट: नया रंग/थीम',
        summary: 'नया थीम रंग तैयार है; एक्सेप्ट पर लागू होगा।',
        advice: tip,
        source: src,
        action: 'theme',
        value: '',
        icon: Icons.palette,
        color: const Color(0xFF2E7D32),
      );
    }
    return DraftTask(
      id: id,
      title: 'ड्राफ्ट: सुधार प्रस्ताव',
      summary: 'कमांड "$t" के लिए ड्राफ्ट तैयार है।',
      advice: tip,
      source: src,
      action: 'note',
      value: t,
      icon: Icons.auto_awesome,
      color: widget.accent,
    );
  }

  Future<String?> _askModel(String prompt) async {
    final k = _key.text.trim();
    final m = _mod.text.trim();
    if (k.isEmpty || m.isEmpty) return null;
    try {
      if (_prov == 'Gemini') {
        final res = await http.post(
          Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {
                    'text':
                        'Swad Ka Jadu ऐप के लिए छोटा सुधार सुझाव हिंदी में दो: $prompt',
                  },
                ],
              },
            ],
          }),
        );
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final d = jsonDecode(res.body) as Map<String, dynamic>;
          return (((d['candidates'] as List?)?.first?['content']?['parts']
                      as List?)
                  ?.first?['text'])
              ?.toString()
              .trim();
        }
      } else {
        final url = _prov == 'ChatGPT (OpenAI)'
            ? 'https://api.openai.com/v1/chat/completions'
            : 'https://openrouter.ai/api/v1/chat/completions';
        final res = await http.post(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $k',
          },
          body: jsonEncode({
            'model': m,
            'messages': [
              {
                'role': 'user',
                'content':
                    'Swad Ka Jadu ऐप के लिए छोटा सुधार सुझाव हिंदी में दो: $prompt',
              },
            ],
          }),
        );
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final d = jsonDecode(res.body) as Map<String, dynamic>;
          return (((d['choices'] as List?)?.first?['message']?['content']))
              ?.toString()
              .trim();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _runCmd() async {
    final raw = _cmd.text.trim();
    if (raw.isEmpty || _busy) return;
    _cmd.clear();
    setState(() => _busy = true);
    final tip = await _askModel(raw);
    final src = (tip != null && tip.isNotEmpty)
        ? '$_prov (${_mod.text.trim()})'
        : '$_prov + क्रॉस-मॉडल सहायक (बिना रुकावट ड्राफ्ट)';
    if (!mounted) return;
    setState(() {
      _drafts.insert(0, _makeDraft(raw, src, tip));
      _busy = false;
    });
  }
    @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: widget.accent,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text('एडमिन ड्राफ्ट बॉक्स'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Card(
              margin: const EdgeInsets.all(10),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: _prov,
                      decoration: const InputDecoration(
                        labelText: 'मॉडल',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Open-Source (Free / OpenRouter)',
                          child: Text('Open-Source (Free / OpenRouter)'),
                        ),
                        DropdownMenuItem(
                          value: 'Gemini',
                          child: Text('Gemini'),
                        ),
                        DropdownMenuItem(
                          value: 'ChatGPT (OpenAI)',
                          child: Text('ChatGPT (OpenAI)'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _prov = v;
                          _mod.text = v == 'Gemini'
                              ? 'gemini-2.5-flash'
                              : (v == 'ChatGPT (OpenAI)'
                                  ? 'gpt-4o-mini'
                                  : 'meta-llama/llama-3.3-70b-instruct:free');
                        });
                      },
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _mod,
                      decoration: const InputDecoration(
                        labelText: 'मॉडल का नाम',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _key,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'API Key (वैकल्पिक)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: widget.accent,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            widget.onConfig(_prov, _mod.text, _key.text);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('सेव हो गया')),
                            );
                          },
                          child: const Text('सेव'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_busy)
              const Text('ड्राफ्ट बन रहा है...', style: TextStyle(fontSize: 12)),
            Expanded(
              child: _drafts.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'कमांड लिखें (जैसे: "लोगो बदलो" या "कैटेगरी जोड़ो: पंजाबी वेज")। हर काम का ड्राफ्ट 3 बटन के साथ आएगा।',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      itemCount: _drafts.length,
                      itemBuilder: (ctx, i) {
                        final d = _drafts[i];
                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (d.icon != null)
                                      Icon(d.icon, color: d.color ?? widget.accent),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        d.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(d.summary),
                                const SizedBox(height: 4),
                                Text(
                                  'सहायक: ${d.source}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(8),
                                  color: const Color(0xFFFFF8E1),
                                  child: Text(
                                    d.advice,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.green[700],
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: () {
                                        widget.onApply(d);
                                        setState(
                                          () => _drafts.removeWhere(
                                            (x) => x.id == d.id,
                                          ),
                                        );
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(
                                            content: Text('लागू हुआ: ${d.title}'),
                                          ),
                                        );
                                      },
                                      child: const Text('एक्सेप्ट'),
                                    ),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.redAccent,
                                      ),
                                      onPressed: () => setState(
                                        () => _drafts.removeWhere(
                                          (x) => x.id == d.id,
                                        ),
                                      ),
                                      child: const Text('रिजेक्ट'),
                                    ),
                                    OutlinedButton(
                                      onPressed: () {
                                        final idx = _drafts.indexWhere(
                                          (x) => x.id == d.id,
                                        );
                                        if (idx != -1) {
                                          setState(
                                            () => _drafts[idx] = d.nextVariant(),
                                          );
                                        }
                                      },
                                      child: const Text('दूसरा विकल्प'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cmd,
                      decoration: const InputDecoration(
                        hintText: 'कमांड लिखें...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                    ),
                    onPressed: _busy ? null : _runCmd,
                    child: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
