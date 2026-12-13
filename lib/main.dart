import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.instance.load();
  runApp(const SwadApp());
}

class Food {
  String id, name;
  double price;
  bool available;

  Food(this.id, this.name, this.price, {this.available = true});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price': price,
        'available': available,
      };

  factory Food.fromMap(Map<String, dynamic> m) => Food(
        '${m['id'] ?? ''}',
        '${m['name'] ?? ''}',
        ((m['price'] as num?) ?? 0).toDouble(),
        available: m['available'] ?? true,
      );
}

class Draft {
  String id, title, body, op, item, status;
  double price;
  bool available;

  Draft(
    this.id,
    this.title,
    this.body, {
    this.op = 'note',
    this.item = '',
    this.price = 0,
    this.available = true,
    this.status = 'Pending',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'body': body,
        'op': op,
        'item': item,
        'price': price,
        'available': available,
        'status': status,
      };

  factory Draft.fromMap(Map<String, dynamic> m) => Draft(
        '${m['id'] ?? ''}',
        '${m['title'] ?? ''}',
        '${m['body'] ?? ''}',
        op: '${m['op'] ?? 'note'}',
        item: '${m['item'] ?? ''}',
        price: ((m['price'] as num?) ?? 0).toDouble(),
        available: m['available'] ?? true,
        status: '${m['status'] ?? 'Pending'}',
      );
}

class ChatMsg {
  String role, text;
  ChatMsg(this.role, this.text);
}

class Store extends ChangeNotifier {
  Store._();
  static final instance = Store._();

  List<Food> foods = [
    Food('1', 'आलू पराठा', 40),
    Food('2', 'छोले भटूरे', 60),
    Food('3', 'समोसा', 15),
    Food('4', 'वेज नूडल्स', 70),
  ];

  List<Draft> drafts = [];
  List<ChatMsg> messages = [];
  Map<String, int> cart = {};
  String apiKey = '', pin = '';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      final f = jsonDecode(p.getString('foods') ?? '[]') as List;
      if (f.isNotEmpty) {
        foods = f.map((e) => Food.fromMap(Map<String, dynamic>.from(e as Map))).toList();
      }
      final d = jsonDecode(p.getString('drafts') ?? '[]') as List;
      drafts = d.map((e) => Draft.fromMap(Map<String, dynamic>.from(e as Map))).toList();
      apiKey = p.getString('apiKey') ?? '';
      pin = p.getString('ownerPin') ?? '';
    } catch (_) {}
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('foods', jsonEncode(foods.map((e) => e.toMap()).toList()));
    await p.setString('drafts', jsonEncode(drafts.map((e) => e.toMap()).toList()));
    await p.setString('apiKey', apiKey);
    await p.setString('ownerPin', pin);
    notifyListeners();
  }

  double get total => foods.fold(0, (s, f) => s + f.price * (cart[f.id] ?? 0));

  void addCart(String id) {
    cart[id] = (cart[id] ?? 0) + 1;
    notifyListeners();
  }

  void removeCart(String id) {
    if ((cart[id] ?? 0) > 1) {
      cart[id] = cart[id]! - 1;
    } else {
      cart.remove(id);
    }
    notifyListeners();
  }

  Future<bool> applyDraft(Draft d) async {
    final f = foods.where((x) => x.name == d.item).toList();

    if (d.op == 'add' && d.item.isNotEmpty && d.price > 0) {
      foods.add(Food(DateTime.now().microsecondsSinceEpoch.toString(), d.item, d.price));
    } else if (d.op == 'price' && f.isNotEmpty && d.price > 0) {
      f.first.price = d.price;
    } else if (d.op == 'availability' && f.isNotEmpty) {
      f.first.available = d.available;
    } else if (d.op == 'delete' && f.isNotEmpty) {
      foods.remove(f.first);
    } else if (d.op == 'note') {
      d.status = 'Approved';
      await save();
      return true;
    } else {
      return false;
    }

    d.status = 'Approved';
    await save();
    return true;
  }
}

class GeminiService {
  static const String model = 'gemini-3.5-flash-lite';

  static Future<String> ask(String prompt) async {
    final key = Store.instance.apiKey.trim();
    if (key.isEmpty) {
      return 'पहले Settings में जाकर अपनी Gemini API Key सेव करें।';
    }
    final menuSummary = Store.instance.foods
        .map((f) => '${f.name}: ₹${f.price.toStringAsFixed(0)} (${f.available ? "उपलब्ध" : "बंद"})')
        .join(', ');
    final systemPrompt =
        'आप "SWAD KA JADU (स्वाद का जादू)" ऐप के Admin AI सहायक हैं। '
        'आप सीधे ऐप में कोई बदलाव लागू नहीं करते—सिर्फ स्पष्ट, उपयोगी सुझाव और Draft आइडिया देते हैं। '
        'वर्तमान मेन्यू: $menuSummary। साफ़ हिंदी में जवाब दें।';

    try {
      final client = HttpClient();
      final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key');
      final req = await client.postUrl(uri);
      req.headers.set('Content-Type', 'application/json; charset=utf-8');
      req.add(utf8.encode(jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': systemPrompt}
          ]
        },
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      })));
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      client.close();
      if (res.statusCode == 429) {
        return 'अभी API लिमिट (HTTP 429) आ गई है। कृपया थोड़ी देर बाद दोबारा कोशिश करें।';
      }
      if (res.statusCode != 200) {
        return 'AI सर्वर से त्रुटि आई (HTTP ${res.statusCode})।';
      }
      final data = jsonDecode(body) as Map<String, dynamic>;
      final parts = (((data['candidates'] as List).first as Map)['content'] as Map)['parts'] as List;
      final text = parts.map((p) => (p as Map)['text'] ?? '').join('\n').trim();
      return text.isEmpty ? 'कोई जवाब प्राप्त नहीं हुआ।' : text;
    } catch (e) {
      return 'नेटवर्क या API त्रुटि: $e';
    }
  }
}
class SwadApp extends StatelessWidget {
  const SwadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SWAD KA JADU',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF9C351C)),
        useMaterial3: true,
      ),
      home: const CustomerPage(),
    );
  }
}

class CustomerPage extends StatefulWidget {
  const CustomerPage({super.key});

  @override
  State<CustomerPage> createState() => _CustomerPageState();
}

class _CustomerPageState extends State<CustomerPage> {
  int page = 0;
  int logoTaps = 0;

  void openAdmin() {
    logoTaps++;
    if (logoTaps >= 7) {
      logoTaps = 0;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
      const MenuPage(),
      const CartPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: openAdmin,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SWAD KA JADU', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('स्वाद का जादू', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        centerTitle: false,
      ),
      body: pages[page],
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (v) => setState(() => page = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'होम'),
          NavigationDestination(icon: Icon(Icons.restaurant_menu), label: 'मेन्यू'),
          NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), label: 'कार्ट'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'प्रोफाइल'),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.instance,
      builder: (context, _) {
        final foods = Store.instance.foods.where((f) => f.available).toList();

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('हर ज़ुबान पर करें काबू',
                      style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('स्वाद जो दिल जीत ले!'),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('आज का स्वाद', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            ...foods.take(4).map((f) => FoodTile(food: f)),
          ],
        );
      },
    );
  }
}

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.instance,
      builder: (context, _) {
        final foods = Store.instance.foods.where((f) => f.available).toList();

        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Text('हमारा मेन्यू', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (foods.isEmpty) const Text('अभी कोई आइटम उपलब्ध नहीं है।'),
            ...foods.map((f) => FoodTile(food: f)),
          ],
        );
      },
    );
  }
}

class FoodTile extends StatelessWidget {
  final Food food;
  const FoodTile({super.key, required this.food});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.fastfood)),
        title: Text(food.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('₹${food.price.toStringAsFixed(0)}'),
        trailing: IconButton(
          icon: const Icon(Icons.add_shopping_cart),
          onPressed: () {
            Store.instance.addCart(food.id);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${food.name} कार्ट में जोड़ा गया')),
            );
          },
        ),
      ),
    );
  }
}

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Store.instance,
      builder: (context, _) {
        final store = Store.instance;
        final items = store.cart.entries.toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('आपका कार्ट', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(25),
                child: Text('आपका कार्ट अभी खाली है।'),
              ),
            ...items.map((entry) {
              final food = store.foods.where((f) => f.id == entry.key).firstOrNull;
              if (food == null) return const SizedBox.shrink();

              return Card(
                child: ListTile(
                  title: Text(food.name),
                  subtitle: Text('₹${food.price.toStringAsFixed(0)} × ${entry.value}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => store.removeCart(entry.key),
                  ),
                ),
              );
            }),
            const SizedBox(height: 18),
            Text('कुल राशि: ₹${store.total.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        );
      },
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 38, child: Icon(Icons.person, size: 42)),
          SizedBox(height: 12),
          Text('SWAD KA JADU', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          Text('आपका स्वागत है!'),
        ],
      ),
    );
  }
}
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final TextEditingController chat = TextEditingController();
  bool loading = false;

  Future<void> sendMessage() async {
    final q = chat.text.trim();
    if (q.isEmpty || loading) return;

    chat.clear();
    setState(() => loading = true);

    Store.instance.messages.add(ChatMsg('user', q));
    Store.instance.save();

    try {
      final answer = await GeminiService.ask(q);
      Store.instance.messages.add(ChatMsg('model', answer));
      Store.instance.save();
    } catch (e) {
      Store.instance.messages.add(
          ChatMsg('model', 'अभी जवाब नहीं मिल पाया। कृपया दोबारा कोशिश करें।'));
      Store.instance.save();
    }

    if (mounted) setState(() => loading = false);
  }

  void openDraftForm() {
    final title = TextEditingController();
    final body = TextEditingController();
    final item = TextEditingController();
    final price = TextEditingController();
    final pin = TextEditingController();

    String op = 'note';
    bool available = true;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('नया Draft बनाएँ'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Draft का नाम'),
                ),
                TextField(
                  controller: body,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'क्या बदलाव करना है?'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: op,
                  decoration: const InputDecoration(labelText: 'बदलाव का प्रकार'),
                  items: const [
                    DropdownMenuItem(value: 'note', child: Text('सिर्फ सुझाव')),
                    DropdownMenuItem(value: 'add', child: Text('मेन्यू में आइटम जोड़ें')),
                    DropdownMenuItem(value: 'price', child: Text('कीमत बदलें')),
                    DropdownMenuItem(value: 'availability', child: Text('उपलब्धता बदलें')),
                    DropdownMenuItem(value: 'delete', child: Text('आइटम हटाएँ')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialog(() => op = v);
                  },
                ),
                if (op != 'note')
                  TextField(
                    controller: item,
                    decoration: const InputDecoration(labelText: 'आइटम का नाम'),
                  ),
                if (op == 'add' || op == 'price')
                  TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'कीमत रुपये में'),
                  ),
                if (op == 'availability')
                  SwitchListTile(
                    title: const Text('उपलब्ध है'),
                    value: available,
                    onChanged: (v) => setDialog(() => available = v),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Owner PIN'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('रद्द करें'),
            ),
            ElevatedButton(
              onPressed: () {
                final store = Store.instance;
                if (store.pin.isEmpty || pin.text != store.pin) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('गलत Owner PIN या PIN सेट नहीं है।')),
                  );
                  return;
                }

                final amount = int.tryParse(price.text) ?? 0;
                if (title.text.trim().isEmpty ||
                    (op != 'note' && item.text.trim().isEmpty) ||
                    ((op == 'add' || op == 'price') && amount <= 0)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('कृपया जरूरी जानकारी सही भरें।')),
                  );
                  return;
                }

                store.drafts.add(Draft.fromMap({
                  'id': DateTime.now().microsecondsSinceEpoch.toString(),
                  'title': title.text.trim(),
                  'body': body.text.trim(),
                  'op': op,
                  'item': item.text.trim(),
                  'status': 'Pending',
                  'price': amount,
                  'available': available,
                }));

                store.save();
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Draft सेव हो गया। मंजूरी बाकी है।')),
                );
              },
              child: const Text('Draft सेव करें'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    chat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Control Center'),
        actions: [
          IconButton(
            tooltip: 'Drafts',
            icon: const Icon(Icons.description_outlined),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const DraftPage())),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())),
          ),
          IconButton(
            tooltip: 'AI Handover',
            icon: const Icon(Icons.psychology_outlined),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const HandoverPage())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openDraftForm,
        icon: const Icon(Icons.add),
        label: const Text('नया Draft'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Colors.deepPurple.withOpacity(0.08),
            child: const Row(
              children: [
                Icon(Icons.smart_toy_outlined),
                SizedBox(width: 8),
                Text('Gemini 3.5 Flash-Lite', style: TextStyle(fontWeight: FontWeight.bold)),
                Spacer(),
                Text('AI सहायक'),
              ],
            ),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: Store.instance,
              builder: (context, _) {
                final messages = Store.instance.messages;
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isUser = msg.role == 'user';
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 310),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isUser ? Colors.orange.shade100 : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(msg.text),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: LinearProgressIndicator(),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: chat,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Admin आदेश यहाँ लिखें...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: loading ? null : sendMessage,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class DraftPage extends StatelessWidget {
  const DraftPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Draft Approval Center')),
      body: AnimatedBuilder(
        animation: Store.instance,
        builder: (context, _) {
          final drafts = Store.instance.drafts.reversed.toList();

          if (drafts.isEmpty) {
            return const Center(child: Text('अभी कोई Draft नहीं है।'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: drafts.length,
            itemBuilder: (context, index) {
              final d = drafts[index];
              final pending = d.status == 'Pending';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.title,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(d.body),
                      const SizedBox(height: 8),
                      Text('प्रकार: ${d.op}'),
                      if (d.item.isNotEmpty) Text('आइटम: ${d.item}'),
                      if (d.op == 'add' || d.op == 'price')
                        Text('कीमत: ₹${d.price.toStringAsFixed(0)}'),
                      const SizedBox(height: 8),
                      Text('स्थिति: ${d.status}',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: pending
                                  ? Colors.orange.shade800
                                  : d.status == 'Approved'
                                      ? Colors.green
                                      : Colors.red)),
                      if (pending) ...[
                        const Divider(),
                        Wrap(
                          spacing: 8,
                          children: [
                            ElevatedButton.icon(
                              icon: const Icon(Icons.check),
                              label: const Text('मंजूर करें'),
                              onPressed: () async {
                                final ok = await Store.instance.applyDraft(d);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'बदलाव मंजूर होकर लागू हो गया।'
                                        : 'बदलाव लागू नहीं हुआ। आइटम या जानकारी जाँचें।'),
                                  ),
                                );
                              },
                            ),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.close),
                              label: const Text('Reject'),
                              onPressed: () {
                                d.status = 'Rejected';
                                Store.instance.save();
                              },
                            ),
                            TextButton(
                              onPressed: () async {
                                final prompt =
                                    'इस Draft का एक अलग और बेहतर विकल्प बनाओ। '
                                    'सिर्फ सुझाव दो, कोई बदलाव लागू मत करो। '
                                    'मूल Draft: ${d.title}. विवरण: ${d.body}';

                                final answer = await GeminiService.ask(prompt);
                                if (!context.mounted) return;

                                if (answer.startsWith('पहले Settings')) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(answer)),
                                  );
                                  return;
                                }

                                Store.instance.drafts.add(Draft.fromMap({
                                  'id': DateTime.now().microsecondsSinceEpoch.toString(),
                                  'title': '${d.title} - विकल्प',
                                  'body': answer,
                                  'op': d.op,
                                  'item': d.item,
                                  'status': 'Pending',
                                  'price': d.price,
                                  'available': d.available,
                                }));
                                Store.instance.save();
                              },
                              child: const Text('दूसरा विकल्प'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController api;
  late final TextEditingController pin;

  @override
  void initState() {
    super.initState();
    api = TextEditingController(text: Store.instance.apiKey);
    pin = TextEditingController(text: Store.instance.pin);
  }

  @override
  void dispose() {
    api.dispose();
    pin.dispose();
    super.dispose();
  }

  void saveSettings() {
    Store.instance.apiKey = api.text.trim();
    Store.instance.pin = pin.text.trim();
    Store.instance.save();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings सेव हो गईं।')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Control Settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('AI मॉडल सेटिंग',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const ListTile(
            leading: Icon(Icons.smart_toy),
            title: Text('Gemini 3.5 Flash-Lite'),
            subtitle: Text('वर्तमान AI मॉडल'),
          ),
          TextField(
            controller: api,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Gemini API Key',
              hintText: 'अपनी API Key यहाँ डालें',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          const Text('Owner Security',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Owner PIN',
              hintText: 'अपना निजी PIN सेट करें',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'अपना PIN स्वयं सेट करें। उदाहरण के लिए 271903 रख सकते हैं। '
            'इसे किसी के साथ साझा न करें।',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: saveSettings,
            icon: const Icon(Icons.save),
            label: const Text('Settings सेव करें'),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const Text('Owner Approval Rule',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const ListTile(
            leading: Icon(Icons.verified_user_outlined),
            title: Text('Owner की मंजूरी अनिवार्य'),
            subtitle: Text(
              'AI स्वयं किसी Draft को लाइव नहीं कर सकता। '
              'मंजूरी के बाद ही समर्थित बदलाव लागू होंगे।',
            ),
          ),
        ],
      ),
    );
  }
}

class HandoverPage extends StatelessWidget {
  const HandoverPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('AI Handover & Status')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.smart_toy),
              title: const Text('AI मॉडल: Gemini 3.5 Flash-Lite'),
              subtitle: Text(store.apiKey.isEmpty ? 'API Key सेट नहीं है' : 'API Key सक्रिय है'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Owner PIN सुरक्षा'),
              subtitle: Text(store.pin.isEmpty ? 'PIN सेट नहीं है' : 'PIN सक्रिय है'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.restaurant_menu),
              title: Text('कुल मेन्यू आइटम: ${store.foods.length}'),
              subtitle: Text('कुल Drafts: ${store.drafts.length}'),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'नोट: होम स्क्रीन पर "SWAD KA JADU" शीर्षक पर 7 बार टैप करने से Admin Control Center खुलता है।',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
