import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/home_components.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const HomeHeader(),
              const SizedBox(height: 25),
              Text(
                'नमस्ते! आपका स्वागत है',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              const Text(
                'आज क्या स्वादिष्ट खाना पसंद करेंगे?',
                style: TextStyle(color: AppTheme.muted, fontSize: 14),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: AppTheme.gold.withOpacity(0.35),
                  ),
                ),
                child: const TextField(
                  decoration: InputDecoration(
                    icon: Icon(
                      Icons.search_rounded,
                      color: AppTheme.emerald,
                    ),
                    hintText: 'अपना पसंदीदा खाना खोजें...',
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 23),
              const FeaturedFoodCard(),
              const SizedBox(height: 27),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'हमारी खास कैटेगरी',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppTheme.gold,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 13,
                mainAxisSpacing: 13,
                childAspectRatio: 1.18,
                children: const [
                  CategoryCard(
                    title: 'इंडियन नाश्ता',
                    subtitle: 'सुबह का स्वाद',
                    icon: Icons.free_breakfast_rounded,
                  ),
                  CategoryCard(
                    title: 'इंडियन फूड',
                    subtitle: 'देसी जायका',
                    icon: Icons.restaurant_rounded,
                  ),
                  CategoryCard(
                    title: 'फास्ट फूड',
                    subtitle: 'झटपट स्वाद',
                    icon: Icons.fastfood_rounded,
                  ),
                  CategoryCard(
                    title: 'चाइनीज',
                    subtitle: 'मसालेदार मजा',
                    icon: Icons.ramen_dining_rounded,
                  ),
                  CategoryCard(
                    title: 'साउथ इंडियन',
                    subtitle: 'दक्षिण भारतीय स्वाद',
                    icon: Icons.dinner_dining_rounded,
                  ),
                  CategoryCard(
                    title: 'स्नैक्स',
                    subtitle: 'हल्की भूख का साथी',
                    icon: Icons.tapas_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 25),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'स्वाद का जादू',
                      style: TextStyle(
                        color: AppTheme.forest,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'हर जुबान पर करें काबू',
                      style: TextStyle(color: AppTheme.muted, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}
