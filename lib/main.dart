import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const SwadKaJaduApp());
}

class SwadKaJaduApp extends StatefulWidget {
  const SwadKaJaduApp({super.key});

  @override
  State<SwadKaJaduApp> createState() => _SwadKaJaduAppState();
}

class _SwadKaJaduAppState extends State<SwadKaJaduApp> {
  static const List<FoodCategoryItem> _defaultCategories = [
    FoodCategoryItem(title: 'इंडियन खाना', icon: Icons.dinner_dining),
    FoodCategoryItem(title: 'इंडियन नाश्ता', icon: Icons.breakfast_dining),
    FoodCategoryItem(title: 'इंडियन स्नेक्स', icon: Icons.fastfood),
    FoodCategoryItem(title: 'सभी प्रकार की चाय', icon: Icons.emoji_food_beverage),
    FoodCategoryItem(title: 'सभी प्रकार की कॉफी', icon: Icons.coffee),
    FoodCategoryItem(title: 'इंडियन सभी प्रकार का चाट', icon: Icons.tapas),
    FoodCategoryItem(title: 'चाइनीज़ फास्ट फूड', icon: Icons.takeout_dining),
    FoodCategoryItem(title: 'साउथ इंडियन फास्ट फूड', icon: Icons.flatware),
    FoodCategoryItem(title: 'साउथ इंडियन फूड', icon: Icons.ramen_dining),
    FoodCategoryItem(title: 'चाइनीज़ वेज', icon: Icons.rice_bowl),
    FoodCategoryItem(title: 'फास्ट फूड वेज', icon: Icons.lunch_dining),
    FoodCategoryItem(title: 'रोटी, पराठा और नान', icon: Icons.bakery_dining),
    FoodCategoryItem(title: 'दाल और सब्ज़ी', icon: Icons.soup_kitchen),
    FoodCategoryItem(title: 'चावल और पुलाव', icon: Icons.rice_bowl_outlined),
    FoodCategoryItem(title: 'रायता, सलाद और अचार', icon: Icons.eco),
    FoodCategoryItem(title: 'मिठाई और डेज़र्ट', icon: Icons.cake),
    FoodCategoryItem(title: 'व्रत और उपवास फूड', icon: Icons.spa),
    FoodCategoryItem(title: 'ठंडे पेय, जूस और शेक', icon: Icons.local_drink),
  ];

  late List<FoodCategoryItem> _categories;
  String _selectedProvider = 'Open-Source (Free / OpenRouter)';
  String _modelName = 'meta-llama/llama-3.3-70b-instruct:free';
  String _apiKey = '';

  @override
  void initState() {
    super.initState();
    _categories = List<FoodCategoryItem>.from(_defaultCategories);
  }

  void _addCategory(String title) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;
    setState(() {
      _categories.add(
        FoodCategoryItem(title: cleanTitle, icon: Icons.restaurant),
      );
    });
  }

  void _removeCategoryByTitle(String title) {
    final target = title.trim().toLowerCase();
    if (target.isEmpty) return;
    setState(() {
      _categories.removeWhere((c) => c.title.toLowerCase() == target);
    });
  }

  void _removeCategory(int index) {
    if (index < 0 || index >= _categories.length) return;
    setState(() {
      _categories.removeAt(index);
    });
  }

  void _updateAiConfig(String provider, String model, String key) {
    setState(() {
      _selectedProvider = provider;
      _modelName =
          model.trim().isEmpty ? _defaultModelFor(provider) : model.trim();
      _apiKey = key.trim();
    });
  }

  String _defaultModelFor(String provider) {
    if (provider == 'Gemini') return 'gemini-2.5-flash';
    if (provider == 'ChatGPT (OpenAI)') return 'gpt-4o-mini';
    return 'meta-llama/llama-3.3-70b-instruct:free';
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SWAD KA JADU',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE65100),
          surface: const Color(0xFFFFFBF7),
        ),
        useMaterial3: true,
      ),
      home: WelcomeScreen(
        categories: _categories,
        onAddCategory: _addCategory,
        onRemoveCategory: _removeCategory,
        onRemoveCategoryByTitle: _removeCategoryByTitle,
        selectedProvider: _selectedProvider,
        modelName: _modelName,
        apiKey: _apiKey,
        onUpdateAiConfig: _updateAiConfig,
      ),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  final List<FoodCategoryItem> categories;
  final void Function(String) onAddCategory;
  final void Function(int) onRemoveCategory;
  final void Function(String) onRemoveCategoryByTitle;
  final String selectedProvider;
  final String modelName;
  final String apiKey;
  final void Function(String, String, String) onUpdateAiConfig;

  const WelcomeScreen({
    super.key,
    required this.categories,
    required this.onAddCategory,
    required this.onRemoveCategory,
    required this.onRemoveCategoryByTitle,
    required this.selectedProvider,
    required this.modelName,
    required this.apiKey,
    required this.onUpdateAiConfig,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'SWAD KA JADU',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 12),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE0B2),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Icon(
                          Icons.restaurant_menu,
                          size: 40,
                          color: Color(0xFFE65100),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'स्वाद का जादू में आपका स्वागत है',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'घर के स्वाद और आसान रेसिपीज़ की दुनिया में आपका स्वागत है।',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[700],
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LoginScreen(
                          categories: categories,
                          onAddCategory: onAddCategory,
                          onRemoveCategory: onRemoveCategory,
                          onRemoveCategoryByTitle: onRemoveCategoryByTitle,
                          selectedProvider: selectedProvider,
                          modelName: modelName,
                          apiKey: apiKey,
                          onUpdateAiConfig: onUpdateAiConfig,
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE65100),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'आगे बढ़ें',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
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
  final List<FoodCategoryItem> categories;
  final void Function(String) onAddCategory;
  final void Function(int) onRemoveCategory;
  final void Function(String) onRemoveCategoryByTitle;
  final String selectedProvider;
  final String modelName;
  final String apiKey;
  final void Function(String, String, String) onUpdateAiConfig;

  const LoginScreen({
    super.key,
    required this.categories,
    required this.onAddCategory,
    required this.onRemoveCategory,
    required this.onRemoveCategoryByTitle,
    required this.selectedProvider,
    required this.modelName,
    required this.apiKey,
    required this.onUpdateAiConfig,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  void _openHomeScreen(String userName) {
    final displayName = userName.trim().isEmpty ? 'मेहमान' : userName.trim();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => HomeScreen(
          userName: displayName,
          categories: widget.categories,
          onAddCategory: widget.onAddCategory,
          onRemoveCategory: widget.onRemoveCategory,
          onRemoveCategoryByTitle: widget.onRemoveCategoryByTitle,
          selectedProvider: widget.selectedProvider,
          modelName: widget.modelName,
          apiKey: widget.apiKey,
          onUpdateAiConfig: widget.onUpdateAiConfig,
        ),
      ),
    );
  }

  void _openAdminPanel() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminPanelScreen(
          categories: widget.categories,
          onAddCategory: widget.onAddCategory,
          onRemoveCategory: widget.onRemoveCategory,
          onRemoveCategoryByTitle: widget.onRemoveCategoryByTitle,
          selectedProvider: widget.selectedProvider,
          modelName: widget.modelName,
          apiKey: widget.apiKey,
          onUpdateAiConfig: widget.onUpdateAiConfig,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'लॉगिन',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'अपनी जानकारी दर्ज करें',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'अभी बिना किसी सुरक्षा जाँच के सीधे लॉगिन किया जा सकता है।',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'आपका नाम',
                      hintText: 'नाम लिखें (वैकल्पिक)',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _contactController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'मोबाइल नंबर या ईमेल',
                      hintText: 'नंबर या ईमेल लिखें (वैकल्पिक)',
                      prefixIcon: const Icon(Icons.contact_mail_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: () => _openHomeScreen(_nameController.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE65100),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'लॉगिन करें',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => _openHomeScreen('मेहमान'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE65100),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'बिना लॉगिन आगे बढ़ें',
                      style: TextStyle(fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: _openAdminPanel,
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('एडमिन पैनल खोलें'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE65100),
                    ),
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

class FoodCategoryItem {
  final String title;
  final IconData icon;

  const FoodCategoryItem({
    required this.title,
    required this.icon,
  });
}

class ChatMessage {
  final String text;
  final bool isUser;

  const ChatMessage({
    required this.text,
    required this.isUser,
  });
}

class HomeScreen extends StatelessWidget {
  final String userName;
  final List<FoodCategoryItem> categories;
  final void Function(String) onAddCategory;
  final void Function(int) onRemoveCategory;
  final void Function(String) onRemoveCategoryByTitle;
  final String selectedProvider;
  final String modelName;
  final String apiKey;
  final void Function(String, String, String) onUpdateAiConfig;

  const HomeScreen({
    super.key,
    required this.userName,
    required this.categories,
    required this.onAddCategory,
    required this.onRemoveCategory,
    required this.onRemoveCategoryByTitle,
    required this.selectedProvider,
    required this.modelName,
    required this.apiKey,
    required this.onUpdateAiConfig,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'वेज फूड कैटेगरी',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'एडमिन पैनल',
            icon: const Icon(Icons.admin_panel_settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AdminPanelScreen(
                    categories: categories,
                    onAddCategory: onAddCategory,
                    onRemoveCategory: onRemoveCategory,
                    onRemoveCategoryByTitle: onRemoveCategoryByTitle,
                    selectedProvider: selectedProvider,
                    modelName: modelName,
                    apiKey: apiKey,
                    onUpdateAiConfig: onUpdateAiConfig,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE0B2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.verified,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'नमस्ते, $userName',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'कुल ${categories.length} शाकाहारी कैटेगरी',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.05,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final category = categories[index];
                    return Card(
                      elevation: 2,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${category.title} — एडमिन AI चैट बॉक्स से कमांड देकर काम कराया जा सकता है',
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3E0),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  category.icon,
                                  size: 28,
                                  color: const Color(0xFFE65100),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                category.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: categories.length,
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
  final List<FoodCategoryItem> categories;
  final void Function(String) onAddCategory;
  final void Function(int) onRemoveCategory;
  final void Function(String) onRemoveCategoryByTitle;
  final String selectedProvider;
  final String modelName;
  final String apiKey;
  final void Function(String, String, String) onUpdateAiConfig;

  const AdminPanelScreen({
    super.key,
    required this.categories,
    required this.onAddCategory,
    required this.onRemoveCategory,
    required this.onRemoveCategoryByTitle,
    required this.selectedProvider,
    required this.modelName,
    required this.apiKey,
    required this.onUpdateAiConfig,
  });

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  late String _provider;
  late TextEditingController _modelController;
  late TextEditingController _apiKeyController;
  final TextEditingController _promptController = TextEditingController();
  final List<ChatMessage> _messages = [
    const ChatMessage(
      text:
          'नमस्ते! ऊपर मॉडल चुनें और अपनी API की डालकर सेव करें। आप यहाँ से सवाल पूछ सकते हैं या लिख सकते हैं:\n• कैटेगरी जोड़ो: राजस्थानी वेज\n• कैटेगरी हटाओ: चाइनीज़ वेज',
      isUser: false,
    ),
  ];
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _provider = widget.selectedProvider;
    _modelController = TextEditingController(text: widget.modelName);
    _apiKeyController = TextEditingController(text: widget.apiKey);
  }

  @override
  void dispose() {
    _modelController.dispose();
    _apiKeyController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  void _onProviderChanged(String? newProvider) {
    if (newProvider == null) return;
    setState(() {
      _provider = newProvider;
      if (newProvider == 'Gemini') {
        _modelController.text = 'gemini-2.5-flash';
      } else if (newProvider == 'ChatGPT (OpenAI)') {
        _modelController.text = 'gpt-4o-mini';
      } else {
        _modelController.text = 'meta-llama/llama-3.3-70b-instruct:free';
      }
    });
  }

  void _saveConfig() {
    widget.onUpdateAiConfig(
      _provider,
      _modelController.text,
      _apiKeyController.text,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('मॉडल और API की सेव हो गई')),
    );
  }

  bool _handleLocalAppCommand(String prompt) {
    final trimmed = prompt.trim();
    final lower = trimmed.toLowerCase();

    if (lower.startsWith('कैटेगरी जोड़ो:') || lower.startsWith('add category:')) {
      final name = trimmed.split(':').skip(1).join(':').trim();
      if (name.isNotEmpty) {
        widget.onAddCategory(name);
        setState(() {
          _messages.add(ChatMessage(text: trimmed, isUser: true));
          _messages.add(
            ChatMessage(
              text: 'कमांड पूरा हुआ: "$name" कैटेगरी जोड़ दी गई।',
              isUser: false,
            ),
          );
        });
        return true;
      }
    }

    if (lower.startsWith('कैटेगरी हटाओ:') ||
        lower.startsWith('remove category:')) {
      final name = trimmed.split(':').skip(1).join(':').trim();
      if (name.isNotEmpty) {
        widget.onRemoveCategoryByTitle(name);
        setState(() {
          _messages.add(ChatMessage(text: trimmed, isUser: true));
          _messages.add(
            ChatMessage(
              text: 'कमांड पूरा हुआ: "$name" कैटेगरी हटा दी गई।',
              isUser: false,
            ),
          );
        });
        return true;
      }
    }

    return false;
  }

  Future<void> _sendMessage() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty || _isSending) return;

    _promptController.clear();

    if (_handleLocalAppCommand(prompt)) {
      return;
    }

    final key = _apiKeyController.text.trim();
    final model = _modelController.text.trim();

    setState(() {
      _messages.add(ChatMessage(text: prompt, isUser: true));
      _isSending = true;
    });

    if (key.isEmpty) {
      setState(() {
        _isSending = false;
        _messages.add(
          const ChatMessage(
            text:
                'कृपया पहले ऊपर अपनी API की डालें (या ऐप कमांड के लिए "कैटेगरी जोड़ो: नाम" लिखें)।',
            isUser: false,
          ),
        );
      });
      return;
    }

    try {
      String replyText = '';

      if (_provider == 'Gemini') {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key',
        );
        final res = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt}
                ]
              }
            ]
          }),
        );
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final candidates = data['candidates'] as List<dynamic>?;
          final content =
              candidates?.first?['content'] as Map<String, dynamic>?;
          final parts = content?['parts'] as List<dynamic>?;
          replyText =
              parts?.first?['text']?.toString() ?? 'कोई उत्तर नहीं मिला।';
        } else {
          replyText =
              'Gemini एरर: ${data['error']?['message'] ?? res.body}';
        }
      } else {
        final endpoint = _provider == 'ChatGPT (OpenAI)'
            ? 'https://api.openai.com/v1/chat/completions'
            : 'https://openrouter.ai/api/v1/chat/completions';

        final res = await http.post(
          Uri.parse(endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $key',
          },
          body: jsonEncode({
            'model': model,
            'messages': [
              {'role': 'user', 'content': prompt}
            ]
          }),
        );
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final choices = data['choices'] as List<dynamic>?;
          final msg = choices?.first?['message'] as Map<String, dynamic>?;
          replyText = msg?['content']?.toString() ?? 'कोई उत्तर नहीं मिला।';
        } else {
          replyText =
              'मॉडल एरर: ${data['error']?['message'] ?? res.body}';
        }
      }

      if (!mounted) return;
      setState(() {
        _isSending = false;
        _messages.add(ChatMessage(text: replyText, isUser: false));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _messages.add(ChatMessage(text: 'कनेक्शन एरर: $e', isUser: false));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'एडमिन AI चैट बॉक्स',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: Card(
                elevation: 2,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _provider,
                        decoration: const InputDecoration(
                          labelText: 'मॉडल चुनें',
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
                        onChanged: _onProviderChanged,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _modelController,
                        decoration: const InputDecoration(
                          labelText: 'मॉडल का नाम',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _apiKeyController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'API Key डालें',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: _saveConfig,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFE65100),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('सेव'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final m = _messages[index];
                  return Align(
                    alignment:
                        m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(12),
                      constraints: const BoxConstraints(maxWidth: 320),
                      decoration: BoxDecoration(
                        color: m.isUser
                            ? const Color(0xFFE65100)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Text(
                        m.text,
                        style: TextStyle(
                          color: m.isUser ? Colors.white : Colors.black87,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_isSending)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'मॉडल जवाब दे रहा है...',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promptController,
                      decoration: InputDecoration(
                        hintText: 'कमांड या सवाल लिखें...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _isSending ? null : _sendMessage,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE65100),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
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
