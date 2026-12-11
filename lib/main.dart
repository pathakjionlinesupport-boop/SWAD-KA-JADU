import 'package:flutter/material.dart';

void main() {
  runApp(const SwadKaJaduApp());
}

class SwadKaJaduApp extends StatefulWidget {
  const SwadKaJaduApp({super.key});

  @override
  State<SwadKaJaduApp> createState() => _SwadKaJaduAppState();
}

class _SwadKaJaduAppState extends State<SwadKaJaduApp> {
  final List<FoodCategoryItem> _categories = [
    const FoodCategoryItem(title: 'इंडियन खाना', icon: Icons.dinner_dining),
    const FoodCategoryItem(title: 'इंडियन नाश्ता', icon: Icons.breakfast_dining),
    const FoodCategoryItem(title: 'इंडियन स्नेक्स', icon: Icons.fastfood),
    const FoodCategoryItem(title: 'सभी प्रकार की चाय', icon: Icons.emoji_food_beverage),
    const FoodCategoryItem(title: 'सभी प्रकार की कॉफी', icon: Icons.coffee),
    const FoodCategoryItem(title: 'इंडियन सभी प्रकार का चाट', icon: Icons.tapas),
    const FoodCategoryItem(title: 'चाइनीज़ फास्ट फूड', icon: Icons.takeout_dining),
    const FoodCategoryItem(title: 'साउथ इंडियन फास्ट फूड', icon: Icons.flatware),
    const FoodCategoryItem(title: 'साउथ इंडियन फूड', icon: Icons.ramen_dining),
    const FoodCategoryItem(title: 'चाइनीज़ वेज', icon: Icons.rice_bowl),
    const FoodCategoryItem(title: 'फास्ट फूड वेज', icon: Icons.lunch_dining),
    const FoodCategoryItem(title: 'रोटी, पराठा और नान', icon: Icons.bakery_dining),
    const FoodCategoryItem(title: 'दाल और सब्ज़ी', icon: Icons.soup_kitchen),
    const FoodCategoryItem(title: 'चावल और पुलाव', icon: Icons.rice_bowl_outlined),
    const FoodCategoryItem(title: 'रायता, सलाद और अचार', icon: Icons.eco),
    const FoodCategoryItem(title: 'मिठाई और डेज़र्ट', icon: Icons.cake),
    const FoodCategoryItem(title: 'व्रत और उपवास फूड', icon: Icons.spa),
    const FoodCategoryItem(title: 'ठंडे पेय, जूस और शेक', icon: Icons.local_drink),
  ];

  void _addCategory(String title) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;
    setState(() {
      _categories.add(
        FoodCategoryItem(title: cleanTitle, icon: Icons.restaurant),
      );
    });
  }

  void _removeCategory(int index) {
    if (index < 0 || index >= _categories.length) return;
    setState(() {
      _categories.removeAt(index);
    });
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
      ),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  final List<FoodCategoryItem> categories;
  final void Function(String) onAddCategory;
  final void Function(int) onRemoveCategory;

  const WelcomeScreen({
    super.key,
    required this.categories,
    required this.onAddCategory,
    required this.onRemoveCategory,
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

  const LoginScreen({
    super.key,
    required this.categories,
    required this.onAddCategory,
    required this.onRemoveCategory,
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

class HomeScreen extends StatelessWidget {
  final String userName;
  final List<FoodCategoryItem> categories;
  final void Function(String) onAddCategory;
  final void Function(int) onRemoveCategory;

  const HomeScreen({
    super.key,
    required this.userName,
    required this.categories,
    required this.onAddCategory,
    required this.onRemoveCategory,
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
                              'सभी शाकाहारी कैटेगरी (आइटम अभी खाली हैं)',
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
                                '${category.title} — इसमें अभी कोई आइटम नहीं जोड़ा गया है',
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

  const AdminPanelScreen({
    super.key,
    required this.categories,
    required this.onAddCategory,
    required this.onRemoveCategory,
  });

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final TextEditingController _newCategoryController = TextEditingController();

  @override
  void dispose() {
    _newCategoryController.dispose();
    super.dispose();
  }

  void _handleAdd() {
    final text = _newCategoryController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('कृपया कैटेगरी का नाम लिखें')),
      );
      return;
    }
    widget.onAddCategory(text);
    _newCategoryController.clear();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"$text" कैटेगरी जोड़ी गई')),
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
          'एडमिन पैनल',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 2,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'नई वेज कैटेगरी जोड़ें',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _newCategoryController,
                        decoration: InputDecoration(
                          labelText: 'कैटेगरी का नाम',
                          hintText: 'उदाहरण: पंजाबी वेज या स्ट्रीट वेज',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _handleAdd,
                        icon: const Icon(Icons.add),
                        label: const Text('कैटेगरी जोड़ें'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE65100),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'मौजूदा वेज कैटेगरी (${widget.categories.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  itemCount: widget.categories.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = widget.categories[index];
                    return Card(
                      elevation: 1,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        leading: Icon(
                          item.icon,
                          color: const Color(0xFFE65100),
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () {
                            widget.onRemoveCategory(index);
                            setState(() {});
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
