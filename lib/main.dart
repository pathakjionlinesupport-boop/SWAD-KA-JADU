import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const SwadKaJaduApp());

const List<String> _openSourcePool = [
  'meta-llama/llama-3.3-70b-instruct:free',
  'google/gemma-3-27b-it:free',
  'deepseek/deepseek-r1-0528:free',
  'qwen/qwen3-235b-a22b:free',
  'mistralai/mistral-small-3.1-24b-instruct:free',
];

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

class SharedTeamMemory {
  final String lastCommand;
  final String lastCompletedSummary;
  final String nextStepHint;
  final List<String> recentEvents;

  const SharedTeamMemory({
    required this.lastCommand,
    required this.lastCompletedSummary,
    required this.nextStepHint,
    required this.recentEvents,
  });

  SharedTeamMemory record(String cmd, String done, String next) {
    final updated = ['$cmd → $done', ...recentEvents].take(8).toList();
    return SharedTeamMemory(
      lastCommand: cmd,
      lastCompletedSummary: done,
      nextStepHint: next,
      recentEvents: updated,
    );
  }
}

class AppStyleState {
  final String brandTitle;
  final String tagline;
  final IconData brandIcon;
  final Color accent;
  final Color secondary;
  final String welcomeTitle;
  final String welcomeSubtitle;
  final List<FoodCategoryItem> cats;
  final List<String> openSourceSlots;
  final int activeSlotIndex;
  final String apiKey;
  final SharedTeamMemory memory;

  const AppStyleState({
    required this.brandTitle,
    required this.tagline,
    required this.brandIcon,
    required this.accent,
    required this.secondary,
    required this.welcomeTitle,
    required this.welcomeSubtitle,
    required this.cats,
    required this.openSourceSlots,
    required this.activeSlotIndex,
    required this.apiKey,
    required this.memory,
  });

  String get activeModel =>
      openSourceSlots[activeSlotIndex.clamp(0, openSourceSlots.length - 1)];

  AppStyleState copyWith({
    String? brandTitle,
    String? tagline,
    IconData? brandIcon,
    Color? accent,
    Color? secondary,
    String? welcomeTitle,
    String? welcomeSubtitle,
    List<FoodCategoryItem>? cats,
    List<String>? openSourceSlots,
    int? activeSlotIndex,
    String? apiKey,
    SharedTeamMemory? memory,
  }) =>
      AppStyleState(
        brandTitle: brandTitle ?? this.brandTitle,
        tagline: tagline ?? this.tagline,
        brandIcon: brandIcon ?? this.brandIcon,
        accent: accent ?? this.accent,
        secondary: secondary ?? this.secondary,
        welcomeTitle: welcomeTitle ?? this.welcomeTitle,
        welcomeSubtitle: welcomeSubtitle ?? this.welcomeSubtitle,
        cats: cats ?? this.cats,
        openSourceSlots: openSourceSlots ?? this.openSourceSlots,
        activeSlotIndex: activeSlotIndex ?? this.activeSlotIndex,
        apiKey: apiKey ?? this.apiKey,
        memory: memory ?? this.memory,
      );
}

final ValueNotifier<AppStyleState> appStyleNotifier = ValueNotifier<AppStyleState>(
  const AppStyleState(
    brandTitle: 'SWAD KA JADU',
    tagline: '100% शुद्ध शाकाहारी • स्वाद का जादू',
    brandIcon: Icons.eco,
    accent: Color(0xFFD84315),
    secondary: Color(0xFF2E7D32),
    welcomeTitle: 'स्वाद का जादू में आपका स्वागत है',
    welcomeSubtitle:
        'ताज़ा शाकाहारी व्यंजन, पारंपरिक स्वाद और आसान रेसिपीज़ की एक पूरी दुनिया—हर दिन नए अंदाज़ में।',
    cats: _defaultCategories,
    openSourceSlots: _openSourcePool,
    activeSlotIndex: 0,
    apiKey: '',
    memory: SharedTeamMemory(
      lastCommand: 'प्रीमियम ब्रांड सेटअप',
      lastCompletedSummary:
          'नया लोगो, भरी हुई स्वागत स्क्रीन और 18 वेज कैटेगरी तैयार हैं।',
      nextStepHint: 'कई कमांड देकर ड्राफ्ट इकट्ठे करें और समय मिलने पर अप्रूवल दें।',
      recentEvents: ['5 ओपन-सोर्स मॉडल टीम सक्रिय'],
    ),
  ),
);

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
              surface: const Color(0xFFFFF8F2),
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
  final String id, title, summary, advice, teamSync, action, value, status;
  final IconData? icon;
  final Color? color;
  final Color? badgeColor;
  final int v;

  const DraftTask({
    required this.id,
    required this.title,
    required this.summary,
    required this.advice,
    required this.teamSync,
    required this.action,
    required this.value,
    this.status = 'पेंडिंग (जमा)',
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
        teamSync: teamSync,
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
      Color(0xFFD84315),
      Color(0xFF1B5E20),
      Color(0xFFE65100),
      Color(0xFF33691E),
    ];
    const badgeColors = [
      Color(0xFFD84315),
      Color(0xFF2E7D32),
      Color(0xFFEF6C00),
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
    const headings = [
      'शुद्ध शाकाहारी स्वाद की नई शुरुआत',
      'घर के स्वाद का असली जादू',
      'ताज़ा वेज व्यंजन, एक ही जगह',
      'सात्विक और स्वादिष्ट वेज दुनिया',
      'स्वाद का जादू — हर दिन खास',
    ];
    final n = v + 1;
    final nextVal = action == 'logo'
        ? taglines[n % taglines.length]
        : (action == 'welcome' ? headings[n % headings.length] : value);

    return DraftTask(
      id: id,
      title: '$title (विकल्प #${n + 1})',
      summary: 'नया तैयार विकल्प #${n + 1} जमा है—समय पर एक्सेप्ट या रिजेक्ट करें।',
      advice:
          'सुधार राय: विकल्प #${n + 1} में 5-मॉडल टीम ने रंग व संतुलन और बेहतर किया है।',
      teamSync: '$teamSync • विकल्प #${n + 1} सिंक हुआ',
      action: action,
      value: nextVal,
      status: 'पेंडिंग (जमा)',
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

  final nextMem = st.memory.record(
    d.title,
    'एडमिन ने स्वीकृत किया',
    'बाक़ी जमा ड्राफ्ट्स भी रिव्यू के लिए उपलब्ध हैं।',
  );

  appStyleNotifier.value = st.copyWith(
    tagline: nextTagline,
    brandIcon: nextIcon,
    accent: nextAccent,
    secondary: nextSecondary,
    welcomeTitle: nextWelcome,
    cats: nextCats,
    memory: nextMem,
  );
}

Widget _brandLogoBadge(
  AppStyleState st, {
  double size = 96,
  IconData? overrideIcon,
  Color? overridePrimary,
  Color? overrideSecondary,
}) {
  final pColor = overridePrimary ?? st.accent;
  final sColor = overrideSecondary ?? st.secondary;
  final pIcon = overrideIcon ?? st.brandIcon;

  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          pColor.withOpacity(0.18),
          sColor.withOpacity(0.14),
        ],
      ),
      borderRadius: BorderRadius.circular(size * 0.30),
      border: Border.all(color: sColor, width: 2.5),
      boxShadow: [
        BoxShadow(
          color: pColor.withOpacity(0.16),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Icon(pIcon, size: size * 0.48, color: pColor),
        Positioned(
          top: 6,
          right: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: sColor, width: 1.5),
            ),
            child: CircleAvatar(radius: 3.5, backgroundColor: sColor),
          ),
        ),
      ],
    ),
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
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [st.accent, st.secondary],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.22),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                st.brandIcon,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              st.brandTitle,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'PURE VEG',
                            style: TextStyle(
                              color: st.secondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 2,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: Column(
                        children: [
                          _brandLogoBadge(st, size: 100),
                          const SizedBox(height: 12),
                          Text(
                            st.tagline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: st.secondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            st.welcomeTitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            st.welcomeSubtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _infoTile(
                          st.accent,
                          Icons.restaurant_menu,
                          '${st.cats.length}+ कैटेगरी',
                          'इंडियन, चाइनीज़ व व्रत',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _infoTile(
                          st.secondary,
                          Icons.verified_user,
                          'ड्राफ्ट पूल',
                          'समय पर अप्रूवल दें',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: st.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    ),
                    child: const Text(
                      'आगे बढ़ें',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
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

  Widget _infoTile(Color c, IconData ic, String title, String sub) {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(ic, color: c, size: 26),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey[700]),
            ),
          ],
        ),
      ),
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
            title: Text(st.brandTitle),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Card(
                elevation: 2,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: _brandLogoBadge(st, size: 78)),
                      const SizedBox(height: 10),
                      Text(
                        st.tagline,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: st.secondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'अपनी जानकारी दर्ज करें',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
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
            title: Text(st.brandTitle),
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: ListTile(
                      leading: _brandLogoBadge(st, size: 48),
                      title: Text(
                        'नमस्ते, $user',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${st.tagline} • कुल ${st.cats.length} वेज कैटेगरी',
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
                      childAspectRatio: 1.08,
                    ),
                    itemCount: st.cats.length,
                    itemBuilder: (ctx, i) => Card(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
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
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: st.accent.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                st.cats[i].icon,
                                size: 28,
                                color: st.accent,
                              ),
                            ),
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
  late int _slotIdx = appStyleNotifier.value.activeSlotIndex;
  late final List<TextEditingController> _slotCtrls = appStyleNotifier
      .value.openSourceSlots
      .map((m) => TextEditingController(text: m))
      .toList();
  late final _key = TextEditingController(text: appStyleNotifier.value.apiKey);
  final _cmd = TextEditingController();
  final List<DraftTask> _drafts = [];
  String _filter = 'सभी';
  bool _showModelBox = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _slotCtrls) {
      c.dispose();
    }
    _key.dispose();
    _cmd.dispose();
    super.dispose();
  }

  String _buildHandoffContext(AppStyleState st) {
    final pendingCount =
        _drafts.where((d) => d.status.startsWith('पेंडिंग')).length;
    final recent = st.memory.recentEvents.take(3).join(' | ');
    return 'कुल जमा ड्राफ्ट: ${_drafts.length} (पेंडिंग: $pendingCount). पिछली कमांड: ${st.memory.lastCommand}. स्थिति: ${st.memory.lastCompletedSummary}. तालमेल: $recent.';
  }

  DraftTask _makeDraft(String raw, String? aiTip, AppStyleState st) {
    final t = raw.trim();
    final l = t.toLowerCase();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final handoff = _buildHandoffContext(st);
    final activeNum = _slotIdx + 1;
    final tip = (aiTip != null && aiTip.isNotEmpty)
        ? 'सुधार राय: $aiTip'
        : 'सुधार राय: यह ड्राफ्ट क्यू में सुरक्षित है; आप आगे और कमांड दे सकते हैं और समय पर अप्रूवल दें।';
    final syncNote = '5-मॉडल टीम (स्लॉट #$activeNum) • $handoff';

    if (l.startsWith('कैटेगरी जोड़ो:') || l.startsWith('add category:')) {
      final name = t.split(':').skip(1).join(':').trim();
      final fn = name.isEmpty ? 'नई वेज कैटेगरी' : name;
      return DraftTask(
        id: id,
        title: 'ड्राफ्ट: नई कैटेगरी "$fn"',
        summary: 'नया वेज कार्ड "$fn" ड्राफ्ट पूल में जमा है—अप्रूवल पर जुड़ेगा।',
        advice: tip,
        teamSync: syncNote,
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
        title: 'ड्राफ्ट: कैटेगरी हटाएँ "$name"',
        summary: 'अप्रूवल मिलने पर "$name" कैटेगरी सूची से हटेगी।',
        advice: tip,
        teamSync: syncNote,
        action: 'rem_cat',
        value: name,
        icon: Icons.delete_outline,
        color: Colors.redAccent,
        badgeColor: Colors.red,
      );
    }
    if (l.contains('स्वागत') || l.contains('welcome')) {
      return DraftTask(
        id: id,
        title: 'ड्राफ्ट: स्वागत स्क्रीन',
        summary: 'नया स्वागत शीर्षक व कार्ड लेआउट ड्राफ्ट में जमा है।',
        advice: tip,
        teamSync: syncNote,
        action: 'welcome',
        value: 'शुद्ध शाकाहारी स्वाद की नई शुरुआत',
        icon: Icons.waving_hand,
        color: st.accent,
        badgeColor: st.secondary,
      );
    }
    if (l.contains('थीम') || l.contains('रंग') || l.contains('theme')) {
      return DraftTask(
        id: id,
        title: 'ड्राफ्ट: नया थीम व रंग',
        summary: 'नया हरा + केसरिया थीम पैलेट ड्राफ्ट में जमा है।',
        advice: tip,
        teamSync: syncNote,
        action: 'theme',
        value: 'theme',
        icon: Icons.palette,
        color: const Color(0xFF2E7D32),
        badgeColor: const Color(0xFFD84315),
      );
    }
    return DraftTask(
      id: id,
      title: 'ड्राफ्ट: नया लोगो ($t)',
      summary: 'SWAD KA JADU का तैयार लोगो ड्राफ्ट पूल में सेव है।',
      advice: tip,
      teamSync: syncNote,
      action: 'logo',
      value: '100% शुद्ध वेज • स्वाद का जादू',
      icon: Icons.eco,
      color: const Color(0xFF2E7D32),
      badgeColor: const Color(0xFFD84315),
    );
  }

  Future<String?> _askOpenRouter(String prompt, AppStyleState st) async {
    final k = _key.text.trim();
    final m = _slotCtrls[_slotIdx].text.trim();
    if (k.isEmpty || m.isEmpty) return null;
    final contextNote = _buildHandoffContext(st);
    try {
      final res = await http.post(
        Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $k',
        },
        body: jsonEncode({
          'model': m,
          'messages': [
            {
              'role': 'system',
              'content':
                  'तुम Swad Ka Jadu ऐप के 5 ओपन-सोर्स मॉडल्स की टीम के सदस्य हो। साझा संदर्भ: $contextNote। केवल छोटा सुधार सुझाव हिंदी में दो।',
            },
            {'role': 'user', 'content': prompt},
          ],
        }),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        return (((d['choices'] as List?)?.first?['message']?['content']))
            ?.toString()
            .trim();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _runCmd() async {
    final raw = _cmd.text.trim();
    if (raw.isEmpty) return;
    _cmd.clear();
    final st = appStyleNotifier.value;
    final draft = _makeDraft(raw, null, st);
    setState(() {
      _drafts.insert(0, draft);
      _busy = true;
    });

    appStyleNotifier.value = st.copyWith(
      memory: st.memory.record(
        raw,
        'ड्राफ्ट क्यू में जमा (#${_drafts.length})',
        'और कमांड दें या समय पर अप्रूव करें।',
      ),
    );

    final tip = await _askOpenRouter(raw, appStyleNotifier.value);
    if (!mounted) return;
    if (tip != null && tip.isNotEmpty) {
      final idx = _drafts.indexWhere((x) => x.id == draft.id);
      if (idx != -1) {
        setState(() {
          _drafts[idx] = DraftTask(
            id: draft.id,
            title: draft.title,
            summary: draft.summary,
            advice: 'सुधार राय: $tip',
            teamSync: draft.teamSync,
            action: draft.action,
            value: draft.value,
            status: draft.status,
            icon: draft.icon,
            color: draft.color,
            badgeColor: draft.badgeColor,
            v: draft.v,
          );
        });
      }
    }
    setState(() => _busy = false);
  }
    void _saveSlotsAndSwitch(int newSlot) {
    final slots = _slotCtrls
        .asMap()
        .entries
        .map((e) => e.value.text.trim().isEmpty
            ? _openSourcePool[e.key]
            : e.value.text.trim())
        .toList();
    final st = appStyleNotifier.value;
    final nextMem = st.memory.record(
      'मॉडल स्लॉट #${newSlot + 1} पर स्विच',
      'जमा ड्राफ्ट्स व संदर्भ स्वतः पास हुआ',
      'बिना दोबारा समझाए ${st.memory.nextStepHint}',
    );
    appStyleNotifier.value = st.copyWith(
      openSourceSlots: slots,
      activeSlotIndex: newSlot,
      apiKey: _key.text.trim(),
      memory: nextMem,
    );
    setState(() => _slotIdx = newSlot);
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
          color: const Color(0xFFFFF8F2),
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
        color: const Color(0xFFFFF8F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pColor.withOpacity(0.45)),
      ),
      child: Column(
        children: [
          _brandLogoBadge(
            st,
            size: 80,
            overrideIcon: pIcon,
            overridePrimary: pColor,
            overrideSecondary: sColor,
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
        final pendingCount =
            _drafts.where((d) => d.status.startsWith('पेंडिंग')).length;
        final acceptedCount =
            _drafts.where((d) => d.status.startsWith('स्वीकृत')).length;
        final visibleDrafts = _drafts.where((d) {
          if (_filter == 'पेंडिंग') return d.status.startsWith('पेंडिंग');
          if (_filter == 'स्वीकृत') return d.status.startsWith('स्वीकृत');
          return true;
        }).toList();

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
            title: const Text('ड्राफ्ट पूल व 5-मॉडल बॉक्स'),
            actions: [
              IconButton(
                tooltip: '5 मॉडल सेटिंग्स',
                icon: Icon(
                  _showModelBox ? Icons.expand_less : Icons.tune,
                ),
                onPressed: () =>
                    setState(() => _showModelBox = !_showModelBox),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (_showModelBox)
                  Card(
                    margin: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<int>(
                            value: _slotIdx,
                            decoration: const InputDecoration(
                              labelText: 'सक्रिय ओपन-सोर्स मॉडल (5 में से)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: List.generate(
                              5,
                              (i) => DropdownMenuItem<int>(
                                value: i,
                                child: Text(
                                  'मॉडल #${i + 1} • ${_slotCtrls[i].text}',
                                ),
                              ),
                            ),
                            onChanged: (v) {
                              if (v == null) return;
                              _saveSlotsAndSwitch(v);
                            },
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _slotCtrls[_slotIdx],
                            decoration: InputDecoration(
                              labelText: 'स्लॉट #${_slotIdx + 1} मॉडल नाम',
                              border: const OutlineInputBorder(),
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
                                    labelText: 'OpenRouter API Key (वैकल्पिक)',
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
                                  _saveSlotsAndSwitch(_slotIdx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('5 स्लॉट सेव हो गए'),
                                    ),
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
                Card(
                  margin: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'जमा ड्राफ्ट: ${_drafts.length}  |  पेंडिंग: $pendingCount  |  स्वीकृत: $acceptedCount',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            if (_busy)
                              const Text(
                                'सिंक जारी...',
                                style: TextStyle(fontSize: 11),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          children: ['सभी', 'पेंडिंग', 'स्वीकृत'].map((f) {
                            final selected = _filter == f;
                            return ChoiceChip(
                              label: Text(f),
                              selected: selected,
                              onSelected: (_) => setState(() => _filter = f),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: visibleDrafts.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'एक के बाद एक कई कमांड भेजें—सभी ड्राफ्ट यहीं इकट्ठे होते जाएंगे और आपके अप्रूवल देने पर ही लागू होंगे।',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          itemCount: visibleDrafts.length,
                          itemBuilder: (ctx, i) {
                            final d = visibleDrafts[i];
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
                                      d.teamSync,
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
                                            final realIdx = _drafts.indexWhere(
                                              (x) => x.id == d.id,
                                            );
                                            if (realIdx != -1) {
                                              setState(() {
                                                _drafts[realIdx] = d.copyWith(
                                                  status: 'स्वीकृत (लागू)',
                                                );
                                              });
                                            }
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
                                            final realIdx = _drafts.indexWhere(
                                              (x) => x.id == d.id,
                                            );
                                            if (realIdx != -1) {
                                              setState(
                                                () => _drafts[realIdx] =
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
                            hintText: 'कमांड लिखें (ड्राफ्ट पूल में जमा होगा)...',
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
                        onPressed: _runCmd,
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

