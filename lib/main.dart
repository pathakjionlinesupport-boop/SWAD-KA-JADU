import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const SwadKaJaduApp());

class SwadKaJaduApp extends StatelessWidget {
  const SwadKaJaduApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyleState>(
      valueListenable: appStyleNotifier,
      builder: (context, st, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: st.isHindi ? 'स्वाद का जादू' : 'Swad Ka Jadu',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: st.accent,
            primary: st.accent,
            secondary: st.secondary,
            surface: st.bg,
          ),
        ),
        home: const WelcomeScreen(),
      ),
    );
  }
}

class VegCat {
  final String hi, en;
  final IconData icon;
  const VegCat(this.hi, this.en, this.icon);
  String titleForLang(String lang) => lang == 'en' ? en : hi;
}

class AppMemory {
  final String lastCompletedSummary;
  final List<String> notes;
  const AppMemory({
    this.lastCompletedSummary = 'वेलकम भाषा स्विच, एडमिन पैनल और Gemini API तैयार',
    this.notes = const [
      'सभी AI जवाब और ड्राफ्ट केवल हिंदी में रहेंगे',
      'ड्राफ्ट, मॉडल स्लॉट और चैट एडमिन पैनल के भीतर सुरक्षित रहेंगे',
    ],
  });
  AppMemory copyWith({String? lastCompletedSummary, List<String>? notes}) => AppMemory(
        lastCompletedSummary: lastCompletedSummary ?? this.lastCompletedSummary,
        notes: notes ?? this.notes,
      );
}

class AppStyleState {
  final String lang;
  final String brandName, tagline, apiKey;
  final Color accent, secondary, bg;
  final IconData brandIcon;
  final List<VegCat> cats;
  final List<String> openSourceSlots;
  final int activeSlotIndex;
  final AppMemory memory;

  const AppStyleState({
    this.lang = 'hi',
    this.brandName = 'SWAD KA JADU',
    this.tagline = '100% शुद्ध शाकाहारी • स्वाद का जादू',
    this.apiKey = '',
    this.accent = const Color(0xFFD84315),
    this.secondary = const Color(0xFF2E7D32),
    this.bg = const Color(0xFFFFF8F2),
    this.brandIcon = Icons.eco,
    this.cats = const [
      VegCat('पनीर स्पेशल', 'Paneer Special', Icons.restaurant),
      VegCat('दाल व कड़ी', 'Dal & Kadhi', Icons.soup_kitchen),
      VegCat('व्रत व सात्विक', 'Vrat & Satvik', Icons.spa),
      VegCat('चाट व स्नैक्स', 'Chaat & Snacks', Icons.fastfood),
      VegCat('चावल व बिरयानी', 'Rice & Pulao', Icons.rice_bowl),
      VegCat('मिठाई व डेज़र्ट', 'Sweets & Dessert', Icons.icecream),
    ],
    this.openSourceSlots = const [
      'gemini-2.5-flash',
      'gemini-2.5-pro',
      'gemini-2.5-flash-lite',
      'gemini-2.5-flash',
      'gemini-2.5-pro',
    ],
    this.activeSlotIndex = 0,
    this.memory = const AppMemory(),
  });

  bool get isHindi => lang == 'hi';
  String get activeModel => openSourceSlots[activeSlotIndex.clamp(0, openSourceSlots.length - 1)];

  AppStyleState copyWith({
    String? lang,
    String? brandName,
    String? tagline,
    String? apiKey,
    Color? accent,
    Color? secondary,
    Color? bg,
    IconData? brandIcon,
    List<VegCat>? cats,
    List<String>? openSourceSlots,
    int? activeSlotIndex,
    AppMemory? memory,
  }) =>
      AppStyleState(
        lang: lang ?? this.lang,
        brandName: brandName ?? this.brandName,
        tagline: tagline ?? this.tagline,
        apiKey: apiKey ?? this.apiKey,
        accent: accent ?? this.accent,
        secondary: secondary ?? this.secondary,
        bg: bg ?? this.bg,
        brandIcon: brandIcon ?? this.brandIcon,
        cats: cats ?? this.cats,
        openSourceSlots: openSourceSlots ?? this.openSourceSlots,
        activeSlotIndex: activeSlotIndex ?? this.activeSlotIndex,
        memory: memory ?? this.memory,
      );
}

final appStyleNotifier = ValueNotifier<AppStyleState>(const AppStyleState());

class DraftTask {
  final String id, kind, title, summary, advice, status, teamSync;
  final int variant;
  final Color? accent;
  final IconData? icon;
  final List<VegCat>? cats;
  const DraftTask({
    required this.id,
    required this.kind,
    required this.title,
    required this.summary,
    required this.advice,
    required this.status,
    this.teamSync = 'केवल एडमिन पैनल • सभी AI जवाब व ड्राफ्ट केवल हिंदी में',
    this.variant = 0,
    this.accent,
    this.icon,
    this.cats,
  });
  DraftTask copyWith({String? status, int? variant, String? title, String? summary, String? advice, Color? accent, IconData? icon, List<VegCat>? cats}) =>
      DraftTask(
        id: id,
        kind: kind,
        title: title ?? this.title,
        summary: summary ?? this.summary,
        advice: advice ?? this.advice,
        status: status ?? this.status,
        teamSync: teamSync,
        variant: variant ?? this.variant,
        accent: accent ?? this.accent,
        icon: icon ?? this.icon,
        cats: cats ?? this.cats,
      );
  DraftTask nextVariant() {
    final n = variant + 1;
    if (kind == 'theme') {
      final p = [
        (const Color(0xFFD84315), const Color(0xFF2E7D32), 'केसरिया व हरा'),
        (const Color(0xFF1B5E20), const Color(0xFFEF6C00), 'ताज़ा हरा व नारंगी'),
        (const Color(0xFF6A1B9A), const Color(0xFF00838F), 'रॉयल बैंगनी व फ़िरोज़ी'),
      ];
      final item = p[n % p.length];
      return copyWith(variant: n, accent: item.$1, summary: 'नया रंग विकल्प: ${item.$3}', advice: 'एक्सेप्ट दबाने पर ऐप की थीम तुरंत बदल जाएगी।');
    }
    if (kind == 'cats') {
      final extra = n.isOdd ? const VegCat('जैन व सात्विक', 'Jain & Satvik', Icons.volunteer_activism) : const VegCat('ठंडाई व शेक', 'Drinks & Shake', Icons.local_drink);
      final base = cats ?? appStyleNotifier.value.cats;
      return copyWith(variant: n, cats: [...base, extra], summary: 'कैटेगरी लिस्ट में "${extra.hi}" जोड़ने का विकल्प तैयार है।', advice: 'एक्सेप्ट दबाने पर नई कैटेगरी जुड़ जाएगी।');
    }
    return copyWith(variant: n, summary: '$summary (विकल्प #${n + 1})', advice: 'हिंदी ड्राफ्ट विकल्प #${n + 1} तैयार है।');
  }
}

class ChatMessageItem {
  final bool isUser;
  final String text;
  final String? tag;
  const ChatMessageItem({required this.isUser, required this.text, this.tag});
}

void applyDraftGlobally(DraftTask d) {
  final cur = appStyleNotifier.value;
  var next = cur;
  if (d.kind == 'theme' && d.accent != null) next = next.copyWith(accent: d.accent);
  if (d.kind == 'cats' && d.cats != null) next = next.copyWith(cats: d.cats);
  if (d.kind == 'logo' && d.icon != null) next = next.copyWith(brandIcon: d.icon);
  appStyleNotifier.value = next.copyWith(memory: cur.memory.copyWith(lastCompletedSummary: 'स्वीकृत ड्राफ्ट: ${d.title}'));
}

Widget _brandLogoBadge(AppStyleState st, {double size = 64}) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: st.accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: st.secondary, width: 2),
      ),
      child: Stack(children: [
        Center(child: Icon(st.brandIcon, size: size * 0.52, color: st.accent)),
        Positioned(
          top: size * 0.08,
          right: size * 0.08,
          child: Container(
            width: size * 0.22,
            height: size * 0.22,
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: st.secondary, width: 1.5), borderRadius: BorderRadius.circular(4)),
            child: Center(child: Container(width: size * 0.1, height: size * 0.1, decoration: BoxDecoration(color: st.secondary, shape: BoxShape.circle))),
          ),
        ),
      ]),
    );

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppStyleState>(
      valueListenable: appStyleNotifier,
      builder: (context, st, _) {
        final hi = st.isHindi;
        return Scaffold(
          backgroundColor: st.bg,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [st.accent, st.secondary]),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Row(children: [
                        Icon(st.brandIcon, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Text(st.brandName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.8)),
                      ]),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                        child: Text(hi ? 'शुद्ध शाकाहारी' : 'PURE VEG', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: st.accent.withOpacity(0.18)),
                      boxShadow: [BoxShadow(color: st.accent.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, 6))],
                    ),
                    child: Column(children: [
                      _brandLogoBadge(st, size: 74),
                      const SizedBox(height: 14),
                      Text(st.tagline, style: TextStyle(color: st.secondary, fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 8),
                      Text(
                        hi ? 'स्वाद का जादू में आपका स्वागत है' : 'Welcome to Swad Ka Jadu',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        hi
                            ? 'ताज़ा शाकाहारी व्यंजन, पारंपरिक स्वाद और आसान रेसिपीज़ की एक पूरी दुनिया—हर दिन नए अंदाज़ में।'
                            : 'Fresh vegetarian dishes, traditional flavors, and easy recipes—crafted fresh every day.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[700], fontSize: 14, height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      Text(hi ? 'भाषा चुनें / Language' : 'Select Language / भाषा चुनें', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[700])),
                      const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        ChoiceChip(
                          label: const Text('हिंदी'),
                          selected: st.lang == 'hi',
                          onSelected: (_) => appStyleNotifier.value = appStyleNotifier.value.copyWith(lang: 'hi'),
                        ),
                        const SizedBox(width: 10),
                        ChoiceChip(
                          label: const Text('English'),
                          selected: st.lang == 'en',
                          onSelected: (_) => appStyleNotifier.value = appStyleNotifier.value.copyWith(lang: 'en'),
                        ),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                        child: Column(children: [
                          Icon(Icons.restaurant_menu, color: st.accent, size: 22),
                          const SizedBox(height: 4),
                          Text(hi ? '${st.cats.length}+ कैटेगरी' : '${st.cats.length}+ Categories', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(hi ? 'पनीर, व्रत, स्नैक्स व मिठाई' : 'Paneer, Vrat, Snacks & Sweets', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                        ]),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                        child: Column(children: [
                          Icon(Icons.admin_panel_settings, color: st.secondary, size: 22),
                          const SizedBox(height: 4),
                          Text(hi ? 'एडमिन पैनल' : 'Admin Panel', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(hi ? 'ड्राफ्ट व AI केवल एडमिन के लिए' : 'Admin-only drafts & AI', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                        ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: st.accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen(user: 'Guest'))),
                      child: Text(hi ? 'आगे बढ़ें' : 'Continue', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
class HomeScreen extends StatelessWidget {
  final String user;
  const HomeScreen({super.key, required this.user});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppStyleState>(
        valueListenable: appStyleNotifier,
        builder: (context, st, _) {
          final hi = st.isHindi;
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(
              backgroundColor: st.accent,
              foregroundColor: Colors.white,
              centerTitle: true,
              leading: Padding(padding: const EdgeInsets.all(10), child: Icon(st.brandIcon)),
              title: Text(hi ? 'वेज फूड कैटेगरी' : 'Veg Food Categories'),
              actions: [
                IconButton(
                  tooltip: hi ? 'एडमिन पैनल' : 'Admin Panel',
                  icon: const Icon(Icons.admin_panel_settings),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPanelScreen())),
                ),
              ],
            ),
            body: SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: ListTile(
                      leading: _brandLogoBadge(st, size: 48),
                      title: Text(hi ? 'नमस्ते, $user' : 'Hello, $user', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(hi ? '${st.tagline} • कुल ${st.cats.length} वेज कैटेगरी' : '${st.tagline} • ${st.cats.length} Veg Categories'),
                    ),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.08),
                    itemCount: st.cats.length,
                    itemBuilder: (ctx, i) {
                      final catTitle = st.cats[i].titleForLang(st.lang);
                      return Card(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(hi ? '$catTitle — सुधार व ड्राफ्ट के लिए ऊपर एडमिन आइकन दबाएँ' : '$catTitle — Tap Admin icon above for drafts & AI')),
                          ),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: st.accent.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
                              child: Icon(st.cats[i].icon, size: 28, color: st.accent),
                            ),
                            const SizedBox(height: 8),
                            Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(catTitle, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w600))),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
              ]),
            ),
          );
        },
      );
}

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});
  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  late int _slotIdx = appStyleNotifier.value.activeSlotIndex;
  late final List<TextEditingController> _slotCtrls = appStyleNotifier.value.openSourceSlots.map((m) => TextEditingController(text: m)).toList();
  late final _key = TextEditingController(text: appStyleNotifier.value.apiKey);
  final _input = TextEditingController();
  final List<DraftTask> _drafts = [];
  final List<ChatMessageItem> _chats = [
    const ChatMessageItem(
      isUser: false,
      tag: 'एडमिन हिंदी नियम',
      text: 'यह पैनल केवल एडमिन के लिए है। सभी AI जवाब और ड्राफ्ट हमेशा केवल हिंदी में आएंगे। अपनी Gemini API Key डालकर सेव दबाएँ।',
    ),
  ];
  bool _draftMode = false, _showModelBox = true, _audioPanelOpen = false, _busy = false, _checkingKey = false;
  String _filter = 'सभी';
  String _apiStatus = 'Gemini API की अभी जुड़ी/जांची नहीं गई है';

  @override
  void dispose() {
    for (final c in _slotCtrls) {
      c.dispose();
    }
    _key.dispose();
    _input.dispose();
    super.dispose();
  }

  void _saveSlotsAndSwitch(int newSlot) {
    final slots = _slotCtrls.map((c) => c.text.trim().isEmpty ? 'gemini-2.5-flash' : c.text.trim()).toList();
    appStyleNotifier.value = appStyleNotifier.value.copyWith(
      openSourceSlots: slots,
      activeSlotIndex: newSlot,
      apiKey: _key.text.trim(),
    );
    setState(() => _slotIdx = newSlot);
  }

  Future<void> _verifyApiKeyConnection() async {
    final k = _key.text.trim();
    final m = _slotCtrls[_slotIdx].text.trim().isEmpty ? 'gemini-2.5-flash' : _slotCtrls[_slotIdx].text.trim();
    if (k.isEmpty) {
      setState(() {
        _checkingKey = false;
        _apiStatus = 'नहीं जुड़ा: Gemini API Key बॉक्स खाली है';
      });
      return;
    }
    setState(() {
      _checkingKey = true;
      _apiStatus = 'Gemini सर्वर से कनेक्शन जांचा जा रहा है...';
    });
    try {
      final res = await http.post(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': 'केवल एक शब्द में लिखें: ठीक'},
              ],
            }
          ],
        }),
      );
      if (!mounted) return;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        setState(() {
          _checkingKey = false;
          _apiStatus = 'जुड़ गया (Gemini सक्रिय • HTTP ${res.statusCode})';
        });
      } else {
        String detail = '';
        try {
          final errJson = jsonDecode(res.body) as Map<String, dynamic>;
          if (errJson['error'] is Map && errJson['error']['message'] != null) {
            detail = ' • ${errJson['error']['message']}';
          }
        } catch (_) {}
        setState(() {
          _checkingKey = false;
          _apiStatus = 'नहीं जुड़ा (HTTP ${res.statusCode}$detail)';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checkingKey = false;
        _apiStatus = 'नहीं जुड़ा (ऐप से बाहरी नेटवर्क नहीं मिल रहा: $e)';
      });
    }
  }

  String _buildHandoffContext(AppStyleState st) {
    final pendingCount = _drafts.where((d) => d.status.startsWith('पेंडिंग')).length;
    return 'भाषा: सभी AI जवाब व ड्राफ्ट केवल हिंदी में। जमा ड्राफ्ट: ${_drafts.length} (पेंडिंग: $pendingCount)। पिछला काम: ${st.memory.lastCompletedSummary}।';
  }

  String _smartHindiReply(String q) {
    final t = q.trim(), l = t.toLowerCase();
    if (l.contains('कैसे हो') || l.contains('कसे हो') || l.contains('हालचाल') || l.contains('नमस्ते') || l.contains('हेलो') || l.contains('how are you')) {
      return 'नमस्ते! हम बिल्कुल ठीक हैं। बताइए आज "स्वाद का जादू" ऐप में क्या काम या ड्राफ्ट तैयार करना है?';
    }
    if (l.contains('सुधार') || l.contains('सजेशन') || l.contains('आइडिया') || l.contains('बेहतर') || l.contains('कैसे')) {
      return 'एडमिन सुधार सुझाव (हिंदी):\n1. कैटेगरी कार्ड पर वेज रेसिपी सूची जोड़ने का ड्राफ्ट बना सकते हैं।\n2. "व्रत/सात्विक" और "जैन" फ़िल्टर का ड्राफ्ट तैयार करवा सकते हैं।\n3. किसी भी बदलाव के लिए "ड्राफ्ट में भेजें" दबाएँ।';
    }
    return 'मॉडल #${_slotIdx + 1} (${_slotCtrls[_slotIdx].text.trim()}) हिंदी में काम कर रहा है। "$t" पर बात आगे बढ़ा सकते हैं या "ड्राफ्ट में भेजें" दबाकर ड्राफ्ट बना सकते हैं।';
  }

  Future<String> _askHindiModel(String prompt, AppStyleState st) async {
    final k = _key.text.trim();
    final m = _slotCtrls[_slotIdx].text.trim().isEmpty ? 'gemini-2.5-flash' : _slotCtrls[_slotIdx].text.trim();
    if (k.isEmpty) {
      return 'नोट: Gemini API Key खाली है, इसलिए स्मार्ट हिंदी मोड चल रहा है।\n\n${_smartHindiReply(prompt)}';
    }
    try {
      final res = await http.post(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'systemInstruction': {
            'parts': [
              {
                'text': 'तुम Swad Ka Jadu ऐप के सहायक हो। नियम: हर उत्तर और हर ड्राफ्ट केवल शुद्ध और स्पष्ट हिंदी में दो। संदर्भ: ${_buildHandoffContext(st)}',
              }
            ],
          },
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            }
          ],
        }),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        final candidates = d['candidates'] as List?;
        final parts = (candidates?.first?['content']?['parts']) as List?;
        final text = parts?.first?['text']?.toString().trim();
        if (text != null && text.isNotEmpty) return text;
        return 'Gemini से खाली जवाब आया (HTTP ${res.statusCode})।';
      }
      String errMsg = res.body;
      try {
        final errJson = jsonDecode(res.body) as Map<String, dynamic>;
        if (errJson['error'] is Map && errJson['error']['message'] != null) {
          errMsg = errJson['error']['message'].toString();
        }
      } catch (_) {}
      return 'Gemini API एरर (HTTP ${res.statusCode}): $errMsg';
    } catch (e) {
      return 'नोट: ऐप से बाहरी इंटरनेट/DNS नहीं जुड़ पा रहा है ($e), इसलिए स्मार्ट हिंदी मोड सक्रिय है।\n\n${_smartHindiReply(prompt)}';
    }
  }
    DraftTask _makeDraft(String raw, AppStyleState st, {String? aiAdvice}) {
    final l = raw.toLowerCase(), id = DateTime.now().microsecondsSinceEpoch.toString();
    final adviceText = aiAdvice ?? 'सभी ड्राफ्ट केवल हिंदी में तैयार किए गए हैं। एक्सेप्ट दबाते ही बदलाव लागू होगा।';
    if (l.contains('रंग') || l.contains('थीम') || l.contains('कलर') || l.contains('color') || l.contains('theme')) {
      return DraftTask(id: id, kind: 'theme', title: 'थीम रंग बदलाव ड्राफ्ट', summary: 'ऐप का मुख्य रंग बदलकर हरा शाकाहारी टोन करने का ड्राफ्ट।', advice: adviceText, status: 'पेंडिंग अप्रूवल', accent: const Color(0xFF2E7D32));
    }
    if (l.contains('कैटेगरी') || l.contains('कैटगरी') || l.contains('category') || l.contains('आइटम') || l.contains('रेसिपी')) {
      return DraftTask(id: id, kind: 'cats', title: 'नई वेज कैटेगरी ड्राफ्ट', summary: 'कैटेगरी लिस्ट में "जैन व सात्विक" जोड़ने का ड्राफ्ट।', advice: adviceText, status: 'पेंडिंग अप्रूवल', cats: [...st.cats, const VegCat('जैन व सात्विक', 'Jain & Satvik', Icons.volunteer_activism)]);
    }
    if (l.contains('लोगो') || l.contains('आइकन') || l.contains('logo')) {
      return DraftTask(id: id, kind: 'logo', title: 'ब्रांड लोगो आइकन ड्राफ्ट', summary: 'ब्रांड बैज में शेफ/रेस्टोरेंट आइकन लगाने का ड्राफ्ट।', advice: adviceText, status: 'पेंडिंग अप्रूवल', icon: Icons.restaurant_menu);
    }
    return DraftTask(id: id, kind: 'general', title: 'एडमिन हिंदी ड्राफ्ट', summary: raw.trim(), advice: adviceText, status: 'पेंडिंग अप्रूवल');
  }

  bool _wantsDraft(String text) {
    final l = text.toLowerCase();
    return l.contains('ड्राफ्ट') || l.contains('draft') || l.contains('बदलाव') || l.contains('बनाओ') || l.contains('जोड़ो') || l.contains('रंग') || l.contains('लोगो') || l.contains('कैटेगरी');
  }

  Future<void> _sendInput({required bool forceDraft}) async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    final st = appStyleNotifier.value;
    _input.clear();
    setState(() {
      _busy = true;
      _chats.add(ChatMessageItem(isUser: true, text: text));
    });

    final makeAsDraft = forceDraft || _draftMode || _wantsDraft(text);
    final reply = await _askHindiModel(text, st);

    if (!mounted) return;
    if (makeAsDraft) {
      final d = _makeDraft(text, st, aiAdvice: reply);
      setState(() {
        _drafts.insert(0, d);
        _draftMode = true;
        _busy = false;
        _chats.add(ChatMessageItem(isUser: false, tag: 'हिंदी ड्राफ्ट तैयार', text: 'ड्राफ्ट "${d.title}" ड्राफ्ट मोड में जोड़ दिया गया है।\n\n$reply'));
      });
    } else {
      setState(() {
        _busy = false;
        _chats.add(ChatMessageItem(isUser: false, tag: 'एडमिन AI जवाब (केवल हिंदी)', text: reply));
      });
    }
  }

  Widget _buildVisualPreview(DraftTask d, AppStyleState st) {
    final c = d.accent ?? st.accent;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: c.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withOpacity(0.35))),
      child: Row(children: [
        Icon(d.icon ?? Icons.auto_awesome, color: c),
        const SizedBox(width: 8),
        Expanded(child: Text(d.title, style: TextStyle(fontWeight: FontWeight.bold, color: c))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppStyleState>(
        valueListenable: appStyleNotifier,
        builder: (context, st, _) {
          final pendingCount = _drafts.where((d) => d.status.startsWith('पेंडिंग')).length;
          final acceptedCount = _drafts.where((d) => d.status.startsWith('स्वीकृत')).length;
          final visibleDrafts = _drafts.where((d) => _filter == 'पेंडिंग' ? d.status.startsWith('पेंडिंग') : (_filter == 'स्वीकृत' ? d.status.startsWith('स्वीकृत') : true)).toList();

          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(
              backgroundColor: st.accent,
              foregroundColor: Colors.white,
              centerTitle: true,
              leading: Padding(padding: const EdgeInsets.all(10), child: Icon(st.brandIcon)),
              title: const Text('एडमिन पैनल • चैट व ड्राफ्ट'),
              actions: [
                IconButton(tooltip: 'ऑडियो / वॉइस गाइड', icon: const Icon(Icons.mic), onPressed: () => setState(() => _audioPanelOpen = !_audioPanelOpen)),
                IconButton(tooltip: '5 मॉडल सेटिंग्स', icon: Icon(_showModelBox ? Icons.expand_less : Icons.tune), onPressed: () => setState(() => _showModelBox = !_showModelBox)),
              ],
            ),
            body: SafeArea(
              child: Column(children: [
                if (_audioPanelOpen)
                  Card(
                    margin: const EdgeInsets.fromLTRB(10, 8, 10, 2),
                    color: const Color(0xFFFFF8E1),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(children: [
                        Icon(Icons.record_voice_over, color: st.accent),
                        const SizedBox(width: 8),
                        const Expanded(child: Text('लाइव ऑडियो कॉल के लिए फ़ोन में Gemini Live खोलें; यहाँ चैट और ड्राफ्ट दोनों हमेशा केवल हिंदी में आएंगे।', style: TextStyle(fontSize: 12))),
                      ]),
                    ),
                  ),
                if (_showModelBox)
                  Card(
                    margin: const EdgeInsets.fromLTRB(10, 8, 10, 2),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        DropdownButtonFormField<int>(
                          value: _slotIdx,
                          decoration: const InputDecoration(labelText: 'सक्रिय Gemini मॉडल (5 में से)', border: OutlineInputBorder(), isDense: true),
                          items: List.generate(5, (i) => DropdownMenuItem<int>(value: i, child: Text('मॉडल #${i + 1} • ${_slotCtrls[i].text}'))),
                          onChanged: (v) {
                            if (v != null) _saveSlotsAndSwitch(v);
                          },
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _slotCtrls[_slotIdx],
                          decoration: InputDecoration(labelText: 'स्लॉट #${_slotIdx + 1} मॉडल नाम', border: const OutlineInputBorder(), isDense: true),
                        ),
                        const SizedBox(height: 6),
                        Row(children: [
                          Expanded(
                            child: TextField(
                              controller: _key,
                              obscureText: true,
                              decoration: const InputDecoration(labelText: 'Gemini API Key (AIza...)', border: OutlineInputBorder(), isDense: true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: st.accent, foregroundColor: Colors.white),
                            onPressed: _checkingKey
                                ? null
                                : () async {
                                    _saveSlotsAndSwitch(_slotIdx);
                                    await _verifyApiKeyConnection();
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_apiStatus)));
                                  },
                            child: Text(_checkingKey ? 'जांच...' : 'सेव'),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: _apiStatus.startsWith('जुड़ गया') ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _apiStatus,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _apiStatus.startsWith('जुड़ गया') ? const Color(0xFF1B5E20) : const Color(0xFFBF360C),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                  child: Row(children: [
                    ChoiceChip(label: const Text('चैट / सलाह मोड (हिंदी)'), selected: !_draftMode, onSelected: (_) => setState(() => _draftMode = false)),
                    const SizedBox(width: 8),
                    ChoiceChip(label: Text('ड्राफ्ट मोड (${_drafts.length})'), selected: _draftMode, onSelected: (_) => setState(() => _draftMode = true)),
                  ]),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [
                      ..._chats.map((m) => Align(
                            alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                            child: Card(
                              color: m.isUser ? st.accent.withOpacity(0.14) : Colors.white,
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  if (m.tag != null) Text(m.tag!, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: st.secondary)),
                                  Text(m.text, style: const TextStyle(fontSize: 13)),
                                ]),
                              ),
                            ),
                          )),
                      if (_drafts.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Card(
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('जमा ड्राफ्ट: ${_drafts.length}  |  पेंडिंग: $pendingCount  |  स्वीकृत: $acceptedCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              const SizedBox(height: 6),
                              Wrap(spacing: 6, children: ['सभी', 'पेंडिंग', 'स्वीकृत'].map((f) => ChoiceChip(label: Text(f), selected: _filter == f, onSelected: (_) => setState(() => _filter = f))).toList()),
                            ]),
                          ),
                        ),
                        ...visibleDrafts.map((d) => Card(
                              color: Colors.white,
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                    Expanded(child: Text(d.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                                    Chip(label: Text(d.status, style: const TextStyle(fontSize: 11))),
                                  ]),
                                  const SizedBox(height: 8),
                                  _buildVisualPreview(d, st),
                                  const SizedBox(height: 8),
                                  Text(d.summary),
                                  const SizedBox(height: 4),
                                  Text(d.teamSync, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                                  const SizedBox(height: 6),
                                  Container(width: double.infinity, padding: const EdgeInsets.all(8), color: const Color(0xFFFFF8E1), child: Text(d.advice, style: const TextStyle(fontSize: 12))),
                                  const SizedBox(height: 10),
                                  Wrap(spacing: 6, runSpacing: 6, children: [
                                    FilledButton(
                                      style: FilledButton.styleFrom(backgroundColor: Colors.green[700], foregroundColor: Colors.white),
                                      onPressed: () {
                                        applyDraftGlobally(d);
                                        final i = _drafts.indexWhere((x) => x.id == d.id);
                                        if (i != -1) setState(() => _drafts[i] = d.copyWith(status: 'स्वीकृत (लागू)'));
                                      },
                                      child: const Text('एक्सेप्ट'),
                                    ),
                                    OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent), onPressed: () => setState(() => _drafts.removeWhere((x) => x.id == d.id)), child: const Text('रिजेक्ट')),
                                    OutlinedButton(
                                      onPressed: () {
                                        final i = _drafts.indexWhere((x) => x.id == d.id);
                                        if (i != -1) setState(() => _drafts[i] = d.nextVariant());
                                      },
                                      child: const Text('दूसरा विकल्प'),
                                    ),
                                  ]),
                                ]),
                              ),
                            )),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(children: [
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          decoration: InputDecoration(
                            hintText: _draftMode ? 'ड्राफ्ट कमांड लिखें (हिंदी में ड्राफ्ट बनेगा)...' : 'बात करें, सुझाव पूछें या सवाल लिखें...',
                            filled: true,
                            fillColor: Colors.white,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: st.accent, foregroundColor: Colors.white, padding: const EdgeInsets.all(14)),
                        onPressed: _busy ? null : () => _sendInput(forceDraft: false),
                        child: const Icon(Icons.send),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _sendInput(forceDraft: true),
                        icon: const Icon(Icons.add_box_outlined, size: 18),
                        label: const Text('ड्राफ्ट में भेजें'),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          );
        },
      );
}
