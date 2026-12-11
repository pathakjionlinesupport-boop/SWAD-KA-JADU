import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const SwadKaJaduApp());

class AppStyleState {
  final String brandTitle;
  final String tagline;
  final IconData brandIcon;
  final Color accent;
  final Color secondary;
  final String welcomeTitle;
  final List<FoodCategoryItem> cats;
  final String provider;
  final String model;
  final String apiKey;

  const AppStyleState({
    required this.brandTitle,
    required this.tagline,
    required this.brandIcon,
    required this.accent,
    required this.secondary,
    required this.welcomeTitle,
    required this.cats,
    required this.provider,
    required this.model,
    required this.apiKey,
  });

  AppStyleState copyWith({
    String? brandTitle,
    String? tagline,
    IconData? brandIcon,
    Color? accent,
    Color? secondary,
    String? welcomeTitle,
    List<FoodCategoryItem>? cats,
    String? provider,
    String? model,
    String? apiKey,
  }) =>
      AppStyleState(
        brandTitle: brandTitle ?? this.brandTitle,
        tagline: tagline ?? this.tagline,
        brandIcon: brandIcon ?? this.brandIcon,
        accent: accent ?? this.accent,
        secondary: secondary ?? this.secondary,
        welcomeTitle: welcomeTitle ?? this.welcomeTitle,
        cats: cats ?? this.cats,
        provider: provider ?? this.provider,
        model: model ?? this.model,
        apiKey: apiKey ?? this.apiKey,
      );
}

final ValueNotifier<AppStyleState> appStyleNotifier = ValueNotifier<AppStyleState>(
  const AppStyleState(
    brandTitle: 'SWAD KA JADU',
    tagline: 'शुद्ध शाकाहारी • स्वाद का जादू',
    brandIcon: Icons.restaurant_menu,
    accent: Color(0xFFE65100),
    secondary: Color(0xFF2E7D32),
    welcomeTitle: 'स्वाद का जादू में आपका स्वागत है',
    cats: _defaultCategories,
    provider: 'Open-Source (Free / OpenRouter)',
    model: 'meta-llama/llama-3.3-70b-instruct:free',
    apiKey: '',
  ),
);

const List<FoodCategoryItem> _defaultCategories = [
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

class SwadKaJaduApp extends StatelessWidget {
  const SwadKaJaduApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyleState>(
      valueListenable: appStyleNotifier,
      builder: (context, st, _) {
        return MaterialApp(
          title: st.brandTitle,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: st.accent,
              surface: const Color(0xFFFFFBF7),
            ),
            useMaterial3: true,
          ),
          home: const WelcomeScreen(),
        );
      },
    );
  }
}
class FoodCategoryItem {
  final String title;
  final IconData icon;
  const FoodCategoryItem(this.title, this.icon);
}

class DraftTask {
  final String id, title, summary, advice, source, action, value, status;
  final IconData? icon;
  final Color? color;
  final Color? badgeColor;
  final int v;

  const DraftTask({
    required this.id,
    required this.title,
    required this.summary,
    required this.advice,
    required this.source,
    required this.action,
    required this.value,
    this.status = 'ड्राफ्ट सेव',
    this.icon,
    this.color,
    this.badgeColor,
    this.v = 0,
  });

  DraftTask copyWith({String? status}) => DraftTask(
        id: id,
        title: title,
        summary: summary,
        advice: advice,
        source: source,
        action: action,
        value: value,
        status: status ?? this.status,
        icon: icon,
        color: color,
        badgeColor: badgeColor,
        v: v,
      );

  DraftTask nextVariant() {
    const icons = [
      Icons.eco,
      Icons.verified,
      Icons.restaurant_menu,
      Icons.spa,
      Icons.local_dining,
    ];
    const primaryColors = [
      Color(0xFF2E7D32),
      Color(0xFFE65100),
      Color(0xFF1B5E20),
      Color(0xFFD84315),
      Color(0xFF33691E),
    ];
    const badgeColors = [
      Color(0xFFE65100),
      Color(0xFF2E7D32),
      Color(0xFFF57C00),
      Color(0xFF388E3C),
      Color(0xFFFF6D00),
    ];
    const taglines = [
      '100% शुद्ध वेज • स्वाद का जादू',
      'रॉयल वेज किचन • स्वाद का जादू',
      'घर जैसा स्वाद • स्वाद का जादू',
      'ताज़ा शाकाहारी • स्वाद का जादू',
      'प्रीमियम वेज • स्वाद का जादू',
    ];
    final n = v + 1;
    return DraftTask(
      id: id,
      title: 'तैयार लोगो ड्राफ्ट #${n + 1}',
      summary: 'पूरा तैयार लोगो #${n + 1} सेव है—पसंद हो तो एक्सेप्ट दबाएँ।',
      advice:
          'सुधार राय: विकल्प #${n + 1} में वेज बैज और मुख्य रंग स्पष्ट रखा गया है।',
      source: '$source + डिज़ाइन स्टूडियो #${n + 1}',
      action: action,
      value: action == 'logo' ? taglines[n % taglines.length] : value,
      status: 'ड्राफ्ट सेव',
      icon: icons[n % icons.length],
      color: primaryColors[n % primaryColors.length],
      badgeColor: badgeColors[n % badgeColors.length],
      v: n,
    );
  }
}

void applyDraftGlobally(DraftTask d) {
  final st = appStyleNotifier.value;
  final nextCats = List<FoodCategoryItem>.from(st.cats);
  String nextTagline = st.tagline;
  IconData nextIcon = st.brandIcon;
  Color nextAccent = st.accent;
  Color nextSecondary = st.secondary;
  String nextWelcome = st.welcomeTitle;

  if (d.action == 'add_cat' && d.value.isNotEmpty) {
    nextCats.add(FoodCategoryItem(d.value, d.icon ?? Icons.restaurant));
  } else if (d.action == 'rem_cat' && d.value.isNotEmpty) {
    nextCats.removeWhere((c) => c.title.toLowerCase() == d.value.toLowerCase());
  } else if (d.action == 'logo') {
    nextIcon = d.icon ?? Icons.eco;
    if (d.color != null) nextAccent = d.color!;
    if (d.badgeColor != null) nextSecondary = d.badgeColor!;
    if (d.value.isNotEmpty) nextTagline = d.value;
  } else if (d.action == 'theme') {
    if (d.color != null) nextAccent = d.color!;
    if (d.badgeColor != null) nextSecondary = d.badgeColor!;
  } else if (d.action == 'welcome' && d.value.isNotEmpty) {
    nextWelcome = d.value;
  }

  appStyleNotifier.value = st.copyWith(
    brandTitle: st.brandTitle,
    tagline: nextTagline,
    brandIcon: nextIcon,
    accent: nextAccent,
    secondary: nextSecondary,
    welcomeTitle: nextWelcome,
    cats: nextCats,
  );
}
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyleState>(
      valueListenable: appStyleNotifier,
      builder: (context, st, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            backgroundColor: st.accent,
            foregroundColor: Colors.white,
            centerTitle: true,
            title: Text(st.brandTitle),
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
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: st.accent.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(color: st.secondary, width: 2.5),
                            ),
                            child: Icon(st.brandIcon, size: 48, color: st.accent),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            st.tagline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: st.secondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            st.welcomeTitle,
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
                        backgroundColor: st.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                      child: const Text('आगे बढ़ें'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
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
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyleState>(
      valueListenable: appStyleNotifier,
      builder: (context, st, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            backgroundColor: st.accent,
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
                      Center(
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: st.accent.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: st.secondary, width: 2),
                          ),
                          child: Icon(st.brandIcon, size: 36, color: st.accent),
                        ),
                      ),
                      const SizedBox(height: 12),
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
                          backgroundColor: st.accent,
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
                            builder: (_) => const AdminPanelScreen(),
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
      },
    );
  }
}
class HomeScreen extends StatelessWidget {
  final String user;
  const HomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyleState>(
      valueListenable: appStyleNotifier,
      builder: (context, st, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            backgroundColor: st.accent,
            foregroundColor: Colors.white,
            centerTitle: true,
            leading: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(st.brandIcon),
            ),
            title: const Text('वेज फूड कैटेगरी'),
            actions: [
              IconButton(
                icon: const Icon(Icons.admin_panel_settings),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminPanelScreen()),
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
                      leading: Icon(st.brandIcon, color: st.secondary, size: 32),
                      title: Text(
                        'नमस्ते, $user',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${st.tagline} • कुल ${st.cats.length} कैटेगरी',
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.1,
                    ),
                    itemCount: st.cats.length,
                    itemBuilder: (ctx, i) => Card(
                      color: Colors.white,
                      child: InkWell(
                        onTap: () => ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${st.cats[i].title} — एडमिन ड्राफ्ट बॉक्स से ड्राफ्ट बनवाएँ',
                            ),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(st.cats[i].icon, size: 30, color: st.accent),
                            const SizedBox(height: 8),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                st.cats[i].title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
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
      },
    );
  }
}

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});
  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  late String _prov = appStyleNotifier.value.provider;
  late final _mod = TextEditingController(text: appStyleNotifier.value.model);
  late final _key = TextEditingController(text: appStyleNotifier.value.apiKey);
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
        : 'सुधार राय: तैयार ड्राफ्ट सेव है; पसंद हो तो एक्सेप्ट करें या दूसरा विकल्प दबाएँ।';
    final st = appStyleNotifier.value;

    if (l.startsWith('कैटेगरी जोड़ो:') || l.startsWith('add category:')) {
      final name = t.split(':').skip(1).join(':').trim();
      final fn = name.isEmpty ? 'नई वेज कैटेगरी' : name;
      return DraftTask(
        id: id,
        title: 'तैयार कैटेगरी ड्राफ्ट: $fn',
        summary: 'नया कैटेगरी कार्ड "$fn" तैयार है—एक्सेप्ट करते ही जुड़ जाएगा।',
        advice: tip,
        source: src,
        action: 'add_cat',
        value: fn,
        icon: Icons.restaurant,
        color: st.accent,
        badgeColor: st.secondary,
      );
    }
    if (l.startsWith('कैटेगरी हटाओ:') || l.startsWith('remove category:')) {
      final name = t.split(':').skip(1).join(':').trim();
      return DraftTask(
        id: id,
        title: 'कैटेगरी हटाने का ड्राफ्ट: $name',
        summary: 'एक्सेप्ट दबाने पर "$name" सूची से हट जाएगी।',
        advice: tip,
        source: src,
        action: 'rem_cat',
        value: name,
        icon: Icons.delete_outline,
        color: Colors.redAccent,
        badgeColor: Colors.red,
      );
    }
    if (l.contains('लोगो') || l.contains('logo')) {
      return DraftTask(
        id: id,
        title: 'तैयार लोगो ड्राफ्ट #1',
        summary: 'नया वेज लोगो तैयार है; एक्सेप्ट करते ही पूरे ऐप में लागू होगा।',
        advice: tip,
        source: src,
        action: 'logo',
        value: '100% शुद्ध वेज • स्वाद का जादू',
        icon: Icons.eco,
        color: const Color(0xFF2E7D32),
        badgeColor: const Color(0xFFE65100),
      );
    }
    if (l.contains('थीम') || l.contains('रंग') || l.contains('theme')) {
      return DraftTask(
        id: id,
        title: 'तैयार थीम ड्राफ्ट #1',
        summary: 'नया हरा + केसरिया थीम तैयार है; एक्सेप्ट करते ही लागू होगा।',
        advice: tip,
        source: src,
        action: 'theme',
        value: 'theme',
        icon: Icons.palette,
        color: const Color(0xFF2E7D32),
        badgeColor: const Color(0xFFE65100),
      );
    }
    return DraftTask(
      id: id,
      title: 'तैयार ड्राफ्ट: $t',
      summary: 'निर्देश "$t" के अनुसार तैयार ड्राफ्ट सेव है।',
      advice: tip,
      source: src,
      action: 'note',
      value: t,
      icon: Icons.auto_awesome,
      color: st.accent,
      badgeColor: st.secondary,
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
        : '$_prov + क्रॉस-मॉडल सहायक (ड्राफ्ट सेव)';
    if (!mounted) return;
    setState(() {
      _drafts.insert(0, _makeDraft(raw, src, tip));
      _busy = false;
    });
  }
    Widget _buildVisualPreview(DraftTask d, AppStyleState st) {
    final pColor = d.color ?? st.accent;
    final sColor = d.badgeColor ?? st.secondary;
    final pIcon = d.icon ?? Icons.eco;

    if (d.action == 'add_cat') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: pColor.withOpacity(0.45)),
        ),
        child: Column(
          children: [
            Icon(pIcon, size: 36, color: pColor),
            const SizedBox(height: 6),
            Text(
              d.value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'नया वेज कार्ड प्रीव्यू',
              style: TextStyle(fontSize: 12, color: sColor),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pColor.withOpacity(0.45)),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: pColor.withOpacity(0.14),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: sColor, width: 2.5),
            ),
            child: Icon(pIcon, size: 42, color: pColor),
          ),
          const SizedBox(height: 10),
          Text(
            st.brandTitle,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            d.value.isNotEmpty ? d.value : st.tagline,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: sColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyleState>(
      valueListenable: appStyleNotifier,
      builder: (context, st, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            backgroundColor: st.accent,
            foregroundColor: Colors.white,
            centerTitle: true,
            leading: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(st.brandIcon),
            ),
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
                                backgroundColor: st.accent,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                appStyleNotifier.value =
                                    appStyleNotifier.value.copyWith(
                                  provider: _prov,
                                  model: _mod.text.trim().isEmpty
                                      ? 'meta-llama/llama-3.3-70b-instruct:free'
                                      : _mod.text.trim(),
                                  apiKey: _key.text.trim(),
                                );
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
                  const Text(
                    'ड्राफ्ट बन रहा है...',
                    style: TextStyle(fontSize: 12),
                  ),
                Expanded(
                  child: _drafts.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'कमांड लिखें (जैसे: "लोगो बदलो" या "कैटेगरी जोड़ो: पंजाबी वेज")। तैयार ड्राफ्ट सेव रहेगा और एक्सेप्ट करते ही लागू होगा।',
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            d.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                        Chip(
                                          label: Text(
                                            d.status,
                                            style:
                                                const TextStyle(fontSize: 11),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    _buildVisualPreview(d, st),
                                    const SizedBox(height: 8),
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
                                            applyDraftGlobally(d);
                                            setState(() {
                                              _drafts[i] = d.copyWith(
                                                status: 'स्वीकृत (लागू)',
                                              );
                                            });
                                            ScaffoldMessenger.of(ctx)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'लागू हुआ: ${d.title}',
                                                ),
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
                                                () => _drafts[idx] =
                                                    d.nextVariant(),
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
                          backgroundColor: st.accent,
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
      },
    );
  }
}
