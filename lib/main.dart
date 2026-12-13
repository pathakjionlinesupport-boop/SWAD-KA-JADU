
import 'package:flutter/material.dart';

void main() {
  runApp(const SwadApp());
}

const orange = Color(0xFFFF6B00);
const dark = Color(0xFF24170F);

class SwadApp extends StatelessWidget {
  const SwadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SWAD KA JADU',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFFFAF3),
        colorScheme: ColorScheme.fromSeed(seedColor: orange),
        fontFamily: 'Roboto',
      ),
      home: const MainScreen(),
    );
  }
}

class Food {
  final String name, detail, emoji;
  final int price;
  const Food(this.name, this.detail, this.emoji, this.price);
}

const foods = [
  Food('शाही पनीर', 'क्रीमी और लाजवाब स्वाद', '🍛', 220),
  Food('मसाला डोसा', 'दक्षिण भारतीय खास स्वाद', '🥞', 110),
  Food('पनीर सैंडविच', 'ताज़ा और स्वादिष्ट', '🥪', 90),
  Food('वेज मंचूरियन', 'चटपटा चाइनीज़ स्वाद', '🥘', 140),
  Food('समोसा', 'कुरकुरा देसी नाश्ता', '🥟', 20),
  Food('मसाला चाय', 'ताज़गी भरी चाय', '☕', 20),
];

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int tab = 0;
  final Map<Food, int> cart = {};

  int get total => cart.entries
      .fold(0, (sum, e) => sum + e.key.price * e.value);

  void add(Food food) {
    setState(() => cart[food] = (cart[food] ?? 0) + 1);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${food.name} कार्ट में जुड़ गया')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(onMenu: () => setState(() => tab = 1)),
      MenuPage(onAdd: add),
      CartPage(cart: cart, total: total),
      const ProfilePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: dark,
        foregroundColor: Colors.white,
        title: const Text('SWAD KA JADU',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            onPressed: () => setState(() => tab = 2),
            icon: Badge(
              label: Text('${cart.values.fold(0, (a, b) => a + b)}'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
        ],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined),
              label: 'होम'),
          NavigationDestination(icon: Icon(Icons.restaurant_menu),
              label: 'मेन्यू'),
          NavigationDestination(icon: Icon(Icons.shopping_cart_outlined),
              label: 'कार्ट'),
          NavigationDestination(icon: Icon(Icons.person_outline),
              label: 'प्रोफाइल'),
        ],
      ),
    );
  }
}
class HomePage extends StatelessWidget {
  final VoidCallback onMenu;
  const HomePage({super.key, required this.onMenu});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF8A00), Color(0xFFE84900)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('स्वाद का जादू',
                    style: TextStyle(color: Colors.white,
                        fontSize: 30, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Har zubaan par karein kaabu',
                    style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onMenu,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: orange,
                  ),
                  child: const Text('मेन्यू देखें  →'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('आज क्या खाने का मन है?',
              style: TextStyle(fontSize: 22,
                  fontWeight: FontWeight.bold, color: dark)),
          const SizedBox(height: 15),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              CategoryIcon('🍛', 'भारतीय'),
              CategoryIcon('🥪', 'फास्ट फूड'),
              CategoryIcon('🥟', 'स्नैक्स'),
              CategoryIcon('🥞', 'साउथ इंडियन'),
            ],
          ),
          const SizedBox(height: 25),
          const Text('हमारे खास व्यंजन',
              style: TextStyle(fontSize: 21,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...foods.take(3).map((food) => FoodTile(
                food: food,
                onAdd: onMenu,
              )),
        ],
      ),
    );
  }
}

class CategoryIcon extends StatelessWidget {
  final String emoji, label;
  const CategoryIcon(this.emoji, this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 27,
          backgroundColor: const Color(0xFFFFE5CE),
          child: Text(emoji, style: const TextStyle(fontSize: 25)),
        ),
        const SizedBox(height: 7),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class MenuPage extends StatelessWidget {
  final Function(Food) onAdd;
  const MenuPage({super.key, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('हमारा स्वादिष्ट मेन्यू',
            style: TextStyle(fontSize: 24,
                fontWeight: FontWeight.bold, color: dark)),
        const SizedBox(height: 14),
        ...foods.map((food) => FoodTile(
              food: food,
              onAdd: () => onAdd(food),
            )),
      ],
    );
  }
}

class FoodTile extends StatelessWidget {
  final Food food;
  final VoidCallback onAdd;
  const FoodTile({super.key, required this.food, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          radius: 28,
          backgroundColor: const Color(0xFFFFE9D5),
          child: Text(food.emoji,
              style: const TextStyle(fontSize: 27)),
        ),
        title: Text(food.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${food.detail}\n₹${food.price}',
            style: const TextStyle(height: 1.6)),
        isThreeLine: true,
        trailing: IconButton(
          onPressed: onAdd,
          icon: const Icon(Icons.add_circle,
              color: orange, size: 32),
        ),
      ),
    );
  }
}
class CartPage extends StatelessWidget {
  final Map<Food, int> cart;
  final int total;

  const CartPage({
    super.key,
    required this.cart,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    if (cart.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag_outlined,
                size: 75, color: orange),
            SizedBox(height: 12),
            Text('आपका कार्ट अभी खाली है',
                style: TextStyle(fontSize: 20,
                    fontWeight: FontWeight.bold)),
            Text('मेन्यू से अपना पसंदीदा खाना चुनें।'),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('आपका कार्ट',
            style: TextStyle(fontSize: 25,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 15),
        ...cart.entries.map((entry) => Card(
          child: ListTile(
            leading: Text(entry.key.emoji,
                style: const TextStyle(fontSize: 30)),
            title: Text(entry.key.name),
            subtitle: Text(
                '₹${entry.key.price} × ${entry.value}'),
            trailing: Text(
                '₹${entry.key.price * entry.value}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold)),
          ),
        )),
        const SizedBox(height: 20),
        Text('कुल राशि: ₹$total',
            style: const TextStyle(fontSize: 23,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        const Text(
          'भुगतान और ऑर्डर की असली सुविधा जोड़ने के लिए सुरक्षित सर्वर और भुगतान सत्यापन जरूरी है।',
          style: TextStyle(color: Colors.black54),
        ),
      ],
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 20),
        const CircleAvatar(
          radius: 48,
          backgroundColor: Color(0xFFFFE5CE),
          child: Icon(Icons.person,
              size: 55, color: orange),
        ),
        const SizedBox(height: 15),
        const Center(
          child: Text('स्वाद का जादू परिवार',
              style: TextStyle(fontSize: 22,
                  fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 25),
        const Card(
          child: ListTile(
            leading: Icon(Icons.support_agent, color: orange),
            title: Text('ग्राहक सहायता'),
            subtitle: Text('WhatsApp: 9311519518'),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.email_outlined, color: orange),
            title: Text('ईमेल सहायता'),
            subtitle: Text('swadkajaaduindia@gmail.com'),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.restaurant, color: orange),
            title: Text('हमारा नारा'),
            subtitle: Text('Har zubaan par karein kaabu'),
          ),
        ),
        const SizedBox(height: 20),
        const Center(
          child: Text('SWAD KA JADU',
              style: TextStyle(fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: orange)),
        ),
        const Center(
          child: Text('Made with ❤️ in India'),
        ),
      ],
    );
  }
}
