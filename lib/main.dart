
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

void main() => runApp(const SwadKaJaduApp());

class SwadKaJaduApp extends StatelessWidget {
  const SwadKaJaduApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'स्वाद का जादू',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.deepOrange,
        brightness: Brightness.light,
      ),
      home: const HomeScreen(),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({required this.text, required this.isUser});
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // मौजूदा Gemini Model ID सुरक्षित रखा गया है।
  static const String defaultGeminiModel = 'gemini-3.5-flash-lite';

  static const String geminiEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/';

  final TextEditingController _keyCtrl = TextEditingController();
  final TextEditingController _chatCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  final List<ChatMessage> _messages = [];

  final List<Map<String, dynamic>> _menuItems = [
    {'name': 'शाही पनीर', 'price': 220, 'available': true},
    {'name': 'मसाला डोसा', 'price': 110, 'available': true},
  ];

  String _selectedProvider = 'Gemini';
  String _status = 'Gemini तैयार है';
  bool _loading = false;
  bool _showKey = false;

  int _tabIndex = 0;

  @override
  void dispose() {
    _keyCtrl.dispose();
    _chatCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // Gemini API कनेक्शन
  // मौजूदा Model ID और Endpoint सुरक्षित रखे गए हैं।

  Future<void> _callGemini() async {
    final prompt = _chatCtrl.text.trim();
    final apiKey = _keyCtrl.text.trim();

    if (prompt.isEmpty || _loading) return;

    if (_selectedProvider != 'Gemini') {
      setState(() {
        _status = 'ChatGPT का API कनेक्शन अभी जोड़ा नहीं गया है।';
      });
      return;
    }

    if (apiKey.isEmpty) {
      _showApiSettings();
      return;
    }

    setState(() {
      _messages.add(ChatMessage(text: prompt, isUser: true));
      _chatCtrl.clear();
      _loading = true;
      _status = 'Gemini जवाब तैयार कर रहा है...';
    });

    _scrollToBottom();

    final List<Map<String, dynamic>> contents = [];

    // बातचीत का पिछला संदर्भ भेजना।
    for (final message in _messages) {
      contents.add({
        'role': message.isUser ? 'user' : 'model',
        'parts': [
          {'text': message.text}
        ]
      });
    }

    final client = HttpClient();

    try {
      final uri = Uri.parse(
        '$geminiEndpoint$defaultGeminiModel:generateContent?key=$apiKey',
      );

      final request = await client.postUrl(uri);

      request.headers.set(
        'Content-Type',
        'application/json; charset=utf-8',
      );

      request.add(
        utf8.encode(
          jsonEncode({
            'contents': contents,
          }),
        ),
      );

      final response = await request.close();
      final responseBody = await utf8.decodeStream(response);

      if (response.statusCode != 200) {
        throw Exception(
          'Gemini API Error ${response.statusCode}: $responseBody',
        );
      }

      final data = jsonDecode(responseBody) as Map<String, dynamic>;

      final candidates = data['candidates'] as List<dynamic>?;

      if (candidates == null || candidates.isEmpty) {
        throw Exception('Gemini से कोई उत्तर प्राप्त नहीं हुआ।');
      }

      final first = candidates.first as Map<String, dynamic>;
      final content = first['content'] as Map<String, dynamic>;
      final parts = content['parts'] as List<dynamic>;

      final answer = parts
          .where((part) => part['text'] != null)
          .map((part) => part['text'].toString())
          .join('\n')
          .trim();

      if (answer.isEmpty) {
        throw Exception('Gemini का उत्तर खाली है।');
      }

      if (!mounted) return;

      setState(() {
        _messages.add(
          ChatMessage(text: answer, isUser: false),
        );
        _status = 'Gemini ऑनलाइन है';
        _loading = false;
      });

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.add(
          ChatMessage(
            text: 'उत्तर प्राप्त करने में समस्या हुई:\n$e',
            isUser: false,
          ),
        );
        _status = 'कनेक्शन में समस्या';
        _loading = false;
      });

      _scrollToBottom();
    } finally {
      client.close(force: true);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // API Key सेटिंग
  void _showApiSettings() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Gemini API Settings'),
              content: TextField(
                controller: _keyCtrl,
                obscureText: !_showKey,
                decoration: InputDecoration(
                  labelText: 'Gemini API Key',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showKey
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setDialogState(() {
                        _showKey = !_showKey;
                      });
                    },
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('रद्द करें'),
                ),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _status = _keyCtrl.text.trim().isEmpty
                          ? 'API Key दर्ज नहीं है'
                          : 'API Key इस सत्र के लिए दर्ज है';
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('सेव करें'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // AI Provider Dropdown
  Widget _buildProviderSelector() {
    return DropdownButtonFormField<String>(
      value: _selectedProvider,
      decoration: InputDecoration(
        labelText: 'AI Assistant',
        prefixIcon: const Icon(Icons.smart_toy_outlined),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      items: const [
        DropdownMenuItem(
          value: 'Gemini',
          child: Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.blue),
              SizedBox(width: 10),
              Text('Gemini'),
            ],
          ),
        ),
        DropdownMenuItem(
          value: 'ChatGPT',
          child: Row(
            children: [
              Icon(Icons.chat, color: Colors.green),
              SizedBox(width: 10),
              Text('ChatGPT'),
            ],
          ),
        ),
      ],
      onChanged: (value) {
        if (value == null) return;

        setState(() {
          _selectedProvider = value;

          _status = value == 'Gemini'
              ? 'Gemini तैयार है'
              : 'ChatGPT का कनेक्शन भविष्य में जोड़ा जाएगा';
        });
      },
    );
  }

  // Chat Message Bubble
  Widget _buildMessage(ChatMessage message) {
    final isUser = message.isUser;

    return Align(
      alignment:
          isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.84,
        ),
        margin: const EdgeInsets.symmetric(
          vertical: 7,
          horizontal: 12,
        ),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isUser
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isUser ? 20 : 5),
            bottomRight: Radius.circular(isUser ? 5 : 20),
          ),
        ),
        child: SelectableText(
          message.text,
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: isUser
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  // नया Admin Chat Interface
  Widget _buildAdminTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(child: _buildProviderSelector()),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'API Settings',
                onPressed: _showApiSettings,
                icon: const Icon(Icons.settings),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          child: Row(
            children: [
              Icon(
                Icons.circle,
                size: 9,
                color: _selectedProvider == 'Gemini'
                    ? Colors.green
                    : Colors.orange,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _status,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _messages.isEmpty || _loading
                    ? null
                    : () {
                        setState(() {
                          _messages.clear();
                          _status = 'नई बातचीत शुरू हुई';
                        });
                      },
                icon: const Icon(Icons.add, size: 17),
                label: const Text('नई चैट'),
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 65,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'नमस्ते! 👋',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'मैं आपका AI Assistant हूँ।\n'
                          'मुझसे कुछ भी पूछिए।',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    return _buildMessage(_messages[index]);
                  },
                ),
        ),

        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('जवाब तैयार हो रहा है...'),
              ],
            ),
          ),

        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatCtrl,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: (_) {
                      if (!_loading &&
                          _selectedProvider == 'Gemini') {
                        _callGemini();
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'यहाँ अपना संदेश लिखें...',
                      filled: true,
                      fillColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _loading
                      ? null
                      : _selectedProvider == 'Gemini'
                          ? _callGemini
                          : () {
                              setState(() {
                                _status =
                                    'ChatGPT कनेक्शन अभी उपलब्ध नहीं है।';
                              });
                            },
                  icon: const Icon(Icons.send_rounded),
                  tooltip: 'Send',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ग्राहक मेन्यू सुरक्षित रखा गया है।
  Widget _buildCustomerTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text(
          'स्वाद का जादू',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        const Text('हमारा स्वादिष्ट शाकाहारी मेन्यू'),
        const SizedBox(height: 15),

        ..._menuItems.map((item) {
          final available = item['available'] == true;

          return Card(
            child: ListTile(
              leading: const Icon(Icons.restaurant),
              title: Text(item['name'].toString()),
              subtitle: Text(
                available ? 'उपलब्ध' : 'स्टॉक खत्म',
              ),
              trailing: Text(
                '₹${item['price']}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'स्वाद का जादू',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
      ),
      body: _tabIndex == 0
          ? _buildCustomerTab()
          : _buildAdminTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) {
          setState(() {
            _tabIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            selectedIcon: Icon(Icons.restaurant),
            label: 'ग्राहक मेन्यू',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy),
            label: 'Admin AI',
          ),
        ],
      ),
    );
  }
}
