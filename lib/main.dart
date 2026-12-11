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

const Map<String, String> _enCategoryNames = {
  'इंडियन खाना': 'Indian Meals',
  'इंडियन नाश्ता': 'Indian Breakfast',
  'इंडियन स्नेक्स': 'Indian Snacks',
  'सभी प्रकार की चाय': 'All Teas',
  'सभी प्रकार की कॉफी': 'All Coffees',
  'इंडियन सभी प्रकार का चाट': 'Indian Chaat',
  'चाइनीज़ फास्ट फूड': 'Chinese Fast Food',
  'साउथ इंडियन फास्ट फूड': 'South Indian Fast Food',
  'साउथ इंडियन फूड': 'South Indian Meals',
  'चाइनीज़ वेज': 'Chinese Veg',
  'फास्ट फूड वेज': 'Veg Fast Food',
  'रोटी, पराठा और नान': 'Roti, Paratha & Naan',
  'दाल और सब्ज़ी': 'Dal & Sabzi',
  'चावल और पुलाव': 'Rice & Pulao',
  'रायता, सलाद और अचार': 'Raita, Salad & Pickle',
  'मिठाई और डेज़र्ट': 'Sweets & Desserts',
  'व्रत और उपवास फूड': 'Vrat & Fasting Food',
  'ठंडे पेय, जूस और शेक': 'Cold Drinks, Juices & Shakes',
};

const List<FoodCategoryItem> _defaultCategories = [
  FoodCategoryItem(
    hiTitle: 'इंडियन खाना',
    enTitle: 'Indian Meals',
    icon: Icons.dinner_dining,
  ),
  FoodCategoryItem(
    hiTitle: 'इंडियन नाश्ता',
    enTitle: 'Indian Breakfast',
    icon: Icons.breakfast_dining,
  ),
  FoodCategoryItem(
    hiTitle: 'इंडियन स्नेक्स',
    enTitle: 'Indian Snacks',
    icon: Icons.fastfood,
  ),
  FoodCategoryItem(
    hiTitle: 'सभी प्रकार की चाय',
    enTitle: 'All Teas',
    icon: Icons.emoji_food_beverage,
  ),
  FoodCategoryItem(
    hiTitle: 'सभी प्रकार की कॉफी',
    enTitle: 'All Coffees',
    icon: Icons.coffee,
  ),
  FoodCategoryItem(
    hiTitle: 'इंडियन सभी प्रकार का चाट',
    enTitle: 'Indian Chaat',
    icon: Icons.tapas,
  ),
  FoodCategoryItem(
    hiTitle: 'चाइनीज़ फास्ट फूड',
    enTitle: 'Chinese Fast Food',
    icon: Icons.takeout_dining,
  ),
  FoodCategoryItem(
    hiTitle: 'साउथ इंडियन फास्ट फूड',
    enTitle: 'South Indian Fast Food',
    icon: Icons.flatware,
  ),
  FoodCategoryItem(
    hiTitle: 'साउथ इंडियन फूड',
    enTitle: 'South Indian Meals',
    icon: Icons.ramen_dining,
  ),
  FoodCategoryItem(
    hiTitle: 'चाइनीज़ वेज',
    enTitle: 'Chinese Veg',
    icon: Icons.rice_bowl,
  ),
  FoodCategoryItem(
    hiTitle: 'फास्ट फूड वेज',
    enTitle: 'Veg Fast Food',
    icon: Icons.lunch_dining,
  ),
  FoodCategoryItem(
    hiTitle: 'रोटी, पराठा और नान',
    enTitle: 'Roti, Paratha & Naan',
    icon: Icons.bakery_dining,
  ),
  FoodCategoryItem(
    hiTitle: 'दाल और सब्ज़ी',
    enTitle: 'Dal & Sabzi',
    icon: Icons.soup_kitchen,
  ),
  FoodCategoryItem(
    hiTitle: 'चावल और पुलाव',
    enTitle: 'Rice & Pulao',
    icon: Icons.rice_bowl_outlined,
  ),
  FoodCategoryItem(
    hiTitle: 'रायता, सलाद और अचार',
    enTitle: 'Raita, Salad & Pickle',
    icon: Icons.eco,
  ),
  FoodCategoryItem(
    hiTitle: 'मिठाई और डेज़र्ट',
    enTitle: 'Sweets & Desserts',
    icon: Icons.cake,
  ),
  FoodCategoryItem(
    hiTitle: 'व्रत और उपवास फूड',
    enTitle: 'Vrat & Fasting Food',
    icon: Icons.spa,
  ),
  FoodCategoryItem(
    hiTitle: 'ठंडे पेय, जूस और शेक',
    enTitle: 'Cold Drinks, Juices & Shakes',
    icon: Icons.local_drink,
  ),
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
  final String lang; // 'hi' या 'en'
  final String brandTitle;
  final String hiTagline;
  final String enTagline;
  final IconData brandIcon;
  final Color accent;
  final Color secondary;
  final String hiWelcomeTitle;
  final String enWelcomeTitle;
  final String hiWelcomeSubtitle;
  final String enWelcomeSubtitle;
  final List<FoodCategoryItem> cats;
  final List<String> openSourceSlots;
  final int activeSlotIndex;
  final String apiKey;
  final SharedTeamMemory memory;

  const AppStyleState({
    required this.lang,
    required this.brandTitle,
    required this.hiTagline,
    required this.enTagline,
    required this.brandIcon,
    required this.accent,
    required this.secondary,
    required this.hiWelcomeTitle,
    required this.enWelcomeTitle,
    required this.hiWelcomeSubtitle,
    required this.enWelcomeSubtitle,
    required this.cats,
    required this.openSourceSlots,
    required this.activeSlotIndex,
    required this.apiKey,
    required this.memory,
  });

  bool get isHindi => lang == 'hi';
  String get tagline => isHindi ? hiTagline : enTagline;
  String get welcomeTitle => isHindi ? hiWelcomeTitle : enWelcomeTitle;
  String get welcomeSubtitle => isHindi ? hiWelcomeSubtitle : enWelcomeSubtitle;

  AppStyleState copyWith({
    String? lang,
    String? brandTitle,
    String? hiTagline,
    String? enTagline,
    IconData? brandIcon,
    Color? accent,
    Color? secondary,
    String? hiWelcomeTitle,
    String? enWelcomeTitle,
    String? hiWelcomeSubtitle,
    String? enWelcomeSubtitle,
    List<FoodCategoryItem>? cats,
    List<String>? openSourceSlots,
    int? activeSlotIndex,
    String? apiKey,
    SharedTeamMemory? memory,
  }) =>
      AppStyleState(
        lang: lang ?? this.lang,
        brandTitle: brandTitle ?? this.brandTitle,
        hiTagline: hiTagline ?? this.hiTagline,
        enTagline: enTagline ?? this.enTagline,
        brandIcon: brandIcon ?? this.brandIcon,
        accent: accent ?? this.accent,
        secondary: secondary ?? this.secondary,
        hiWelcomeTitle: hiWelcomeTitle ?? this.hiWelcomeTitle,
        enWelcomeTitle: enWelcomeTitle ?? this.enWelcomeTitle,
        hiWelcomeSubtitle: hiWelcomeSubtitle ?? this.hiWelcomeSubtitle,
        enWelcomeSubtitle: enWelcomeSubtitle ?? this.enWelcomeSubtitle,
        cats: cats ?? this.cats,
        openSourceSlots: openSourceSlots ?? this.openSourceSlots,
        activeSlotIndex: activeSlotIndex ?? this.activeSlotIndex,
        apiKey: apiKey ?? this.apiKey,
        memory: memory ?? this.memory,
      );
}

final ValueNotifier<AppStyleState> appStyleNotifier = ValueNotifier<AppStyleState>(
  const AppStyleState(
    lang: 'hi',
    brandTitle: 'SWAD KA JADU',
    hiTagline: '100% शुद्ध शाकाहारी • स्वाद का जादू',
    enTagline: '100% Pure Vegetarian • Swad Ka Jadu',
    brandIcon: Icons.eco,
    accent: Color(0xFFD84315),
    secondary: Color(0xFF2E7D32),
    hiWelcomeTitle: 'स्वाद का जादू में आपका स्वागत है',
    enWelcomeTitle: 'Welcome to Swad Ka Jadu',
    hiWelcomeSubtitle:
        'ताज़ा शाकाहारी व्यंजन, पारंपरिक स्वाद और आसान रेसिपीज़ की एक पूरी दुनिया—हर दिन नए अंदाज़ में।',
    enWelcomeSubtitle:
        'Fresh vegetarian dishes, classic flavors, and easy recipes crafted for every day.',
    cats: _defaultCategories,
    openSourceSlots: _openSourcePool,
    activeSlotIndex: 0,
    apiKey: '',
    memory: SharedTeamMemory(
      lastCommand: 'भाषा चयन व हिंदी AI नियम सक्रिय',
      lastCompletedSummary:
          'वेलकम स्क्रीन पर हिंदी/इंग्लिश चयन और सभी AI उत्तर व ड्राफ्ट हिंदी में तय।',
      nextStepHint: 'भाषा चुनें या चैट/ड्राफ्ट बॉक्स में काम करें।',
      recentEvents: ['सभी AI जवाब व ड्राफ्ट केवल हिंदी में'],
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
  final String hiTitle;
  final String enTitle;
  final IconData icon;

  const FoodCategoryItem({
    required this.hiTitle,
    required this.enTitle,
    required this.icon,
  });

  String titleForLang(String lang) => lang == 'en' ? enTitle : hiTitle;
}

class ChatMessageItem {
  final bool isUser;
  final String text;
  final String? tag;
  const ChatMessageItem({
    required this.isUser,
    required this.text,
    this.tag,
  });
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
      summary: 'नया तैयार विकल्प #${n + 1} हिंदी में जमा है—पसंद हो तो एक्सेप्ट करें।',
      advice:
          'सुधार राय: विकल्प #${n + 1} में रंग व संतुलन और बेहतर किया गया है।',
      teamSync: '$teamSync • विकल्प #${n + 1}',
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

String _toEnglishLabel(String hiLabel) {
  final trimmed = hiLabel.trim();
  if (_enCategoryNames.containsKey(trimmed)) {
    return _enCategoryNames[trimmed]!;
  }
  return trimmed;
}

void applyDraftGlobally(DraftTask d) {
  final st = appStyleNotifier.value;
  final nextCats = List<FoodCategoryItem>.from(st.cats);
  String nextHiTagline = st.hiTagline;
  IconData nextIcon = st.brandIcon;
  Color nextAccent = st.accent;
  Color nextSecondary = st.secondary;
  String nextHiWelcome = st.hiWelcomeTitle;

  if (d.action == 'add_cat' && d.value.isNotEmpty) {
    nextCats.add(
      FoodCategoryItem(
        hiTitle: d.value,
        enTitle: _toEnglishLabel(d.value),
        icon: d.icon ?? Icons.restaurant,
      ),
    );
  } else if (d.action == 'rem_cat' && d.value.isNotEmpty) {
    nextCats.removeWhere(
      (c) =>
          c.hiTitle.toLowerCase() == d.value.toLowerCase() ||
          c.enTitle.toLowerCase() == d.value.toLowerCase(),
    );
  } else if (d.action == 'logo') {
    nextIcon = d.icon ?? Icons.eco;
    if (d.color != null) nextAccent = d.color!;
    if (d.badgeColor != null) nextSecondary = d.badgeColor!;
    if (d.value.isNotEmpty) nextHiTagline = d.value;
  } else if (d.action == 'theme') {
    if (d.color != null) nextAccent = d.color!;
    if (d.badgeColor != null) nextSecondary = d.badgeColor!;
  } else if (d.action == 'welcome' && d.value.isNotEmpty) {
    nextHiWelcome = d.value;
  }

  final nextMem = st.memory.record(
    d.title,
    'एडमिन ने स्वीकृत किया',
    'बाक़ी जमा ड्राफ्ट्स भी रिव्यू के लिए उपलब्ध हैं।',
  );

  appStyleNotifier.value = st.copyWith(
    hiTagline: nextHiTagline,
    brandIcon: nextIcon,
    accent: nextAccent,
    secondary: nextSecondary,
    hiWelcomeTitle: nextHiWelcome,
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
        final hi = st.isHindi;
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
                            hi ? 'शुद्ध वेज' : 'PURE VEG',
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
                  const SizedBox(height: 14),
                  Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text(
                            hi
                                ? 'भाषा चुनें / Select Language'
                                : 'Select Language / भाषा चुनें',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('हिंदी')),
                                  selected: hi,
                                  onSelected: (_) => appStyleNotifier.value =
                                      appStyleNotifier.value.copyWith(lang: 'hi'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('English')),
                                  selected: !hi,
                                  onSelected: (_) => appStyleNotifier.value =
                                      appStyleNotifier.value.copyWith(lang: 'en'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    elevation: 2,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 22,
                      ),
                      child: Column(
                        children: [
                          _brandLogoBadge(st, size: 96),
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
                              fontSize: 21,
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _infoTile(
                          st.accent,
                          Icons.restaurant_menu,
                          hi
                              ? '${st.cats.length}+ कैटेगरी'
                              : '${st.cats.length}+ Categories',
                          hi
                              ? 'इंडियन, चाइनीज़ व व्रत'
                              : 'Indian, Chinese & Vrat',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _infoTile(
                          st.secondary,
                          Icons.language,
                          hi ? 'हिंदी + English' : 'Hindi + English',
                          hi
                              ? 'चुनी भाषा में पूरा ऐप'
                              : 'Full app in chosen language',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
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
                    child: Text(
                      hi ? 'आगे बढ़ें' : 'Continue',
                      style: const TextStyle(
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

  void _goHome(String n, bool hi) => Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            user: n.trim().isEmpty ? (hi ? 'मेहमान' : 'Guest') : n.trim(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyleState>(
      valueListenable: appStyleNotifier,
      builder: (context, st, _) {
        final hi = st.isHindi;
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            backgroundColor: st.accent,
            foregroundColor: Colors.white,
            centerTitle: true,
            title: Text(hi ? 'लॉगिन' : 'Login'),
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
                      Text(
                        hi ? 'अपनी जानकारी दर्ज करें' : 'Enter Your Details',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _name,
                        decoration: InputDecoration(
                          labelText: hi ? 'आपका नाम' : 'Your Name',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _contact,
                        decoration: InputDecoration(
                          labelText:
                              hi ? 'मोबाइल नंबर या ईमेल' : 'Mobile Number or Email',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: st.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => _goHome(_name.text, hi),
                        child: Text(hi ? 'लॉगिन करें' : 'Log In'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => _goHome('', hi),
                        child: Text(
                          hi ? 'बिना लॉगिन आगे बढ़ें' : 'Continue as Guest',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminPanelScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.admin_panel_settings_outlined),
                        label: Text(
                          hi ? 'एडमिन पैनल खोलें' : 'Open Admin Panel',
                        ),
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
        final hi = st.isHindi;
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
            title: Text(hi ? 'वेज फूड कैटेगरी' : 'Veg Food Categories'),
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
                        hi ? 'नमस्ते, $user' : 'Hello, $user',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        hi
                            ? '${st.tagline} • कुल ${st.cats.length} वेज कैटेगरी'
                            : '${st.tagline} • ${st.cats.length} Veg Categories',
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
                    itemBuilder: (ctx, i) {
                      final catTitle = st.cats[i].titleForLang(st.lang);
                      return Card(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(
                                hi
                                    ? '$catTitle — एडमिन पैनल से चैट या ड्राफ्ट करें'
                                    : '$catTitle — Manage via Admin Panel',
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
                                  catTitle,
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
                      );
                    },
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
  final _input = TextEditingController();
  final List<DraftTask> _drafts = [];
  final List<ChatMessageItem> _chats = [
    const ChatMessageItem(
      isUser: false,
      tag: 'हिंदी चैट व ड्राफ्ट नियम',
      text:
          'नियम लागू है: सभी AI जवाब और ड्राफ्ट हमेशा केवल हिंदी में आएंगे। वेलकम स्क्रीन से यूज़र हिंदी या English चुन सकता है और पूरा ऐप उसी भाषा में दिखेगा।',
    ),
  ];

  bool _draftMode = false;
  String _filter = 'सभी';
  bool _showModelBox = false;
  bool _audioPanelOpen = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _slotCtrls) {
      c.dispose();
    }
    _key.dispose();
    _input.dispose();
    super.dispose();
  }

  String _buildHandoffContext(AppStyleState st) {
    final pendingCount =
        _drafts.where((d) => d.status.startsWith('पेंडिंग')).length;
    return 'भाषा: सभी AI जवाब व ड्राफ्ट केवल हिंदी में। जमा ड्राफ्ट: ${_drafts.length} (पेंडिंग: $pendingCount)। पिछला काम: ${st.memory.lastCompletedSummary}।';
  }

  String _smartHindiReply(String q) {
    final l = q.toLowerCase();
    if (l.contains('सुधार') ||
        l.contains('सजेशन') ||
        l.contains('आइडिया') ||
        l.contains('बेहतर') ||
        l.contains('भाषा') ||
        l.contains('कैसे')) {
      return 'ऐप को और बेहतर बनाने के हिंदी सुझाव:\n'
          '1. वेलकम स्क्रीन पर हिंदी या English चुनते ही पूरा ऐप उसी भाषा में दिख रहा है।\n'
          '2. हर कैटेगरी पर टैप करने पर अंदर वेज रेसिपी/आइटम सूची खुलने का ड्राफ्ट बनवा सकते हैं।\n'
          '3. "व्रत/सात्विक" और "बिना प्याज़-लहसुन" फ़िल्टर कार्ड जोड़ने का ड्राफ्ट तैयार करवा सकते हैं।\n'
          'किसी भी बदलाव का ड्राफ्ट बनाने के लिए "ड्राफ्ट मोड" ऑन करें या "ड्राफ्ट बनाओ: ..." लिखें।';
    }
    if (l.contains('सर्च') || l.contains('खोजो') || l.contains('search')) {
      return 'किसी भी जानकारी या खोज के लिए आप यहाँ सवाल पूछ सकते हैं (API की डली होने पर मॉडल हिंदी में उत्तर देगा), या बाहर ब्राउज़र/सर्च ऐप में "${q.trim()}" खोज सकते हैं। ड्राफ्ट बनाना हो तो "ड्राफ्ट बनाओ: ..." लिखें।';
    }
    return 'मॉडल #${_slotIdx + 1} (${_slotCtrls[_slotIdx].text.trim()}) हिंदी में जवाब दे रहा है। "$q" पर बात जारी रख सकते हैं—और जब इसे ड्राफ्ट बनाना हो तो "ड्राफ्ट में भेजें" दबाएँ।';
  }

  Future<String> _askHindiModel(String prompt, AppStyleState st) async {
    final k = _key.text.trim();
    final m = _slotCtrls[_slotIdx].text.trim();
    if (k.isNotEmpty && m.isNotEmpty) {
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
                    'तुम Swad Ka Jadu ऐप के सहायक हो। नियम: तुम हर उत्तर और हर ड्राफ्ट केवल शुद्ध और स्पष्ट हिंदी में दोगे। हिंदी के अलावा किसी अन्य भाषा का प्रयोग न करो। संदर्भ: ${_buildHandoffContext(st)}',
              },
              {
                'role': 'user',
                'content': '$prompt (उत्तर केवल हिंदी में दें)',
              },
            ],
          }),
        );
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final d = jsonDecode(res.body) as Map<String, dynamic>;
          final content =
              (((d['choices'] as List?)?.first?['message']?['content']))
                  ?.toString()
                  .trim();
          if (content != null && content.isNotEmpty) return content;
        }
      } catch (_) {}
    }
    return _smartHindiReply(prompt);
  }

  DraftTask _makeDraft(String raw, AppStyleState st) {
    final cleaned = raw
        .replaceFirst(
          RegExp(r'^(ड्राफ्ट बनाओ\s*:|ड्राफ्ट\s*:|draft\s*:)', caseSensitive: false),
          '',
        )
        .trim();
    final t = cleaned.isEmpty ? raw.trim() : cleaned;
    final l = t.toLowerCase();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final activeNum = _slotIdx + 1;
    final syncNote =
        'ड्राफ्ट पूल (केवल हिंदी) • स्लॉट #$activeNum • ${_buildHandoffContext(st)}';

    if (l.startsWith('कैटेगरी जोड़ो:') || l.startsWith('add category:')) {
      final name = t.split(':').skip(1).join(':').trim();
      final fn = name.isEmpty ? 'नई वेज कैटेगरी' : name;
      return DraftTask(
        id: id,
        title: 'ड्राफ्ट: नई कैटेगरी "$fn"',
        summary: 'नया वेज कार्ड "$fn" ड्राफ्ट पूल में जमा है—एक्सेप्ट पर जुड़ेगा।',
        advice: 'सुधार राय (हिंदी): स्पष्ट नाम और वेज आइकन के साथ ड्राफ्ट तैयार है।',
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
        summary: 'एक्सेप्ट दबाने पर "$name" सूची से हटेगी।',
        advice: 'सुधार राय (हिंदी): हटाने से पहले पुष्टि कर लें।',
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
        summary: 'नया स्वागत शीर्षक व कार्ड लेआउट हिंदी ड्राफ्ट में जमा है।',
        advice:
            'सुधार राय (हिंदी): "दूसरा विकल्प" से अलग-अलग हिंदी शीर्षक देख सकते हैं।',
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
        summary: 'नया हरा + केसरिया थीम पैलेट हिंदी ड्राफ्ट में जमा है।',
        advice:
            'सुधार राय (हिंदी): हल्की क्रीम पृष्ठभूमि पर स्पष्ट रंग संतुलन रखा गया है।',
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
      summary: 'SWAD KA JADU का तैयार लोगो ड्राफ्ट पूल में हिंदी में सेव है।',
      advice:
          'सुधार राय (हिंदी): पसंद न आए तो "दूसरा विकल्प" दबाएँ या "रिजेक्ट" करें।',
      teamSync: syncNote,
      action: 'logo',
      value: '100% शुद्ध वेज • स्वाद का जादू',
      icon: Icons.eco,
      color: const Color(0xFF2E7D32),
      badgeColor: const Color(0xFFD84315),
    );
  }

  Future<void> _sendInput({required bool forceDraft}) async {
    final raw = _input.text.trim();
    if (raw.isEmpty || _busy) return;
    _input.clear();

    final wantsDraft = forceDraft ||
        _draftMode ||
        raw.toLowerCase().startsWith('ड्राफ्ट') ||
        raw.toLowerCase().startsWith('draft');

    final st = appStyleNotifier.value;

    if (!wantsDraft) {
      setState(() {
        _chats.add(ChatMessageItem(isUser: true, text: raw));
        _busy = true;
      });
      final reply = await _askHindiModel(raw, st);
      if (!mounted) return;
      setState(() {
        _chats.add(
          ChatMessageItem(
            isUser: false,
            tag: 'चैट / सुधार सलाह (केवल हिंदी)',
            text: reply,
          ),
        );
        _busy = false;
      });
      return;
    }

    final draft = _makeDraft(raw, st);
    setState(() {
      _drafts.insert(0, draft);
      _chats.add(
        ChatMessageItem(
          isUser: true,
          text: raw,
          tag: 'ड्राफ्ट में भेजा गया',
        ),
      );
      _chats.add(
        ChatMessageItem(
          isUser: false,
          tag: 'ड्राफ्ट तैयार (केवल हिंदी)',
          text:
              '"${draft.title}" ड्राफ्ट पूल में हिंदी में सेव कर दिया गया है। नीचे ड्राफ्ट सेक्शन में देखें।',
        ),
      );
    });

    appStyleNotifier.value = st.copyWith(
      memory: st.memory.record(
        raw,
        'ड्राफ्ट सेव: ${draft.title}',
        'समय पर एक्सेप्ट या रिजेक्ट करें।',
      ),
    );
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
      'साझा संदर्भ व हिंदी नियम स्वतः पास हुआ',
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
            d.value.isNotEmpty ? d.value : st.hiTagline,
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
            title: const Text('चैट, सलाह व ड्राफ्ट बॉक्स'),
            actions: [
              IconButton(
                tooltip: 'ऑडियो / वॉइस गाइड',
                icon: const Icon(Icons.mic),
                onPressed: () =>
                    setState(() => _audioPanelOpen = !_audioPanelOpen),
              ),
              IconButton(
                tooltip: '5 मॉडल सेटिंग्स',
                icon: Icon(_showModelBox ? Icons.expand_less : Icons.tune),
                onPressed: () =>
                    setState(() => _showModelBox = !_showModelBox),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (_audioPanelOpen)
                  Card(
                    margin: const EdgeInsets.fromLTRB(10, 8, 10, 2),
                    color: const Color(0xFFFFF8E1),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Icon(Icons.record_voice_over, color: st.accent),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'लाइव ऑडियो कॉल के लिए फ़ोन में Gemini Live या वॉइस असिस्टेंट खोलें; यहाँ चैट और ड्राफ्ट दोनों हमेशा केवल हिंदी में आएंगे।',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_showModelBox)
                  Card(
                    margin: const EdgeInsets.fromLTRB(10, 8, 10, 2),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('चैट / सलाह मोड (हिंदी)'),
                        selected: !_draftMode,
                        onSelected: (_) => setState(() => _draftMode = false),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('ड्राफ्ट मोड (${_drafts.length})'),
                        selected: _draftMode,
                        onSelected: (_) => setState(() => _draftMode = true),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [
                      ..._chats.map(
                        (m) => Align(
                          alignment: m.isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Card(
                            color: m.isUser
                                ? st.accent.withOpacity(0.14)
                                : Colors.white,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (m.tag != null)
                                    Text(
                                      m.tag!,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: st.secondary,
                                      ),
                                    ),
                                  Text(
                                    m.text,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_drafts.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Card(
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'जमा ड्राफ्ट: ${_drafts.length}  |  पेंडिंग: $pendingCount  |  स्वीकृत: $acceptedCount',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  children: ['सभी', 'पेंडिंग', 'स्वीकृत'].map((f) {
                                    return ChoiceChip(
                                      label: Text(f),
                                      selected: _filter == f,
                                      onSelected: (_) =>
                                          setState(() => _filter = f),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ...visibleDrafts.map((d) {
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
                                          style: const TextStyle(fontSize: 11),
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
                        }),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _input,
                              decoration: InputDecoration(
                                hintText: _draftMode
                                    ? 'ड्राफ्ट कमांड लिखें (हिंदी में ड्राफ्ट बनेगा)...'
                                    : 'बात करें, सुझाव पूछें या सवाल लिखें...',
                                filled: true,
                                fillColor: Colors.white,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          FilledButton(
                            style: FilledButton.styleFrom(
                                                        FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: st.accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.all(14),
                            ),
                            onPressed: _busy
                                ? null
                                : () => _sendInput(forceDraft: false),
                            child: const Icon(Icons.send),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _sendInput(forceDraft: true),
                          icon: const Icon(Icons.add_box_outlined, size: 18),
                          label: const Text('ड्राफ्ट में भेजें'),
                        ),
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
                      
      
