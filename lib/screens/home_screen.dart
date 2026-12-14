import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';
import '../widgets/permanent_admin_banner.dart';
import 'category_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: PermanentAdminBanner(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 27),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withOpacity(0.17),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.spa_rounded,
                      size: 15,
                      color: AppTheme.emerald,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'शाकाहारी स्वाद की खास दुनिया',
                      style: TextStyle(
                        color: AppTheme.emerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              Text(
                'नमस्ते! आपका स्वागत है',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 25,
                      height: 1.25,
                    ),
              ),
              const SizedBox(height: 6),
              const Text(
                'आज क्या स्वादिष्ट खाना पसंद करेंगे?',
                style: TextStyle(
                  color: AppTheme.muted,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 19),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.gold.withOpacity(0.38),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.forest.withOpacity(0.045),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  textInputAction: TextInputAction.search,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: const InputDecoration(
                    icon: Icon(
                      Icons.search_rounded,
                      color: AppTheme.emerald,
                      size: 23,
                    ),
                    hintText: 'अपना पसंदीदा खाना खोजें...',
                    hintStyle: TextStyle(
                      color: AppTheme.muted,
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 23),
              const FeaturedFoodCard(),
              const SizedBox(height: 29),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'हमारी खास कैटेगरी',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'अपने मनपसंद स्वाद को चुनें',
                          style: TextStyle(
                            color: AppTheme.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '06 विकल्प',
                      style: TextStyle(
                        color: AppTheme.forest,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Builder(
                builder: (context) {
                  final categories = [
                    {
                      'title': 'इंडियन नाश्ता',
                      'subtitle': 'सुबह का स्वाद',
                      'icon': Icons.free_breakfast_rounded,
                    },
                    {
                      'title': 'इंडियन फूड',
                      'subtitle': 'देसी जायका',
                      'icon': Icons.restaurant_rounded,
                    },
                    {
                      'title': 'फास्ट फूड',
                      'subtitle': 'झटपट स्वाद',
                      'icon': Icons.fastfood_rounded,
                    },
                    {
                      'title': 'चाइनीज',
                      'subtitle': 'मसालेदार मजा',
                      'icon': Icons.ramen_dining_rounded,
                    },
                    {
                      'title': 'साउथ इंडियन',
                      'subtitle': 'दक्षिण भारतीय स्वाद',
                      'icon': Icons.dinner_dining_rounded,
                    },
                    {
                      'title': 'स्नैक्स',
                      'subtitle': 'हल्की भूख का साथी',
                      'icon': Icons.tapas_rounded,
                    },
                  ];
                  final query = _searchQuery.trim().toLowerCase();
                  final filteredCategories = categories.where((category) {
                    final title = category['title'] as String;
                    final subtitle = category['subtitle'] as String;
                    return '$title $subtitle'.toLowerCase().contains(query);
                  }).toList();

                  if (filteredCategories.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppTheme.gold.withOpacity(0.28),
                        ),
                      ),
                      child: const Text(
                        'इस नाम से कोई कैटेगरी नहीं मिली।',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.muted,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }

                  return GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 13,
                    mainAxisSpacing: 13,
                    childAspectRatio: 1.12,
                    children: filteredCategories.map((category) {
                      return CategoryCard(
                        title: category['title'] as String,
                        subtitle: category['subtitle'] as String,
                        icon: category['icon'] as IconData,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CategoryScreen(
                                categoryName: category['title'] as String,
                                subtitle: category['subtitle'] as String,
                                icon: category['icon'] as IconData,
                              ),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 25),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.gold.withOpacity(0.30),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'स्वाद का जादू',
                      style: TextStyle(
                        color: AppTheme.forest,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'हर जुबान पर करें काबू',
                      style: TextStyle(
                        color: AppTheme.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'प्यार से बना स्वाद, हर बार खास',
                  style: TextStyle(
                    color: AppTheme.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
