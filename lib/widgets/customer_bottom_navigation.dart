import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CustomerBottomNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const CustomerBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final hi = Localizations.localeOf(context).languageCode != 'en';
    return NavigationBar(
      // Let ThemeData control the bar surface, indicator, labels and icons.
      // Hardcoded ivory made white night-mode labels disappear.
      elevation: 5,
      height: 70,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home_rounded),
          label: hi ? 'होम' : 'Home',
        ),
        NavigationDestination(
          icon: const Icon(Icons.restaurant_menu_outlined),
          selectedIcon: const Icon(Icons.restaurant_menu_rounded),
          label: hi ? 'मेन्यू' : 'Menu',
        ),
        NavigationDestination(
          icon: const Icon(Icons.receipt_long_outlined),
          selectedIcon: const Icon(Icons.receipt_long_rounded),
          label: hi ? 'ऑर्डर' : 'Orders',
        ),
        NavigationDestination(
          icon: const Icon(Icons.room_service_outlined),
          selectedIcon: const Icon(Icons.room_service_rounded),
          label: hi ? 'कैटरर्स' : 'Caterers',
        ),
        NavigationDestination(
          icon: const Icon(Icons.shopping_bag_outlined),
          selectedIcon: const Icon(Icons.shopping_bag_rounded),
          label: hi ? 'कार्ट' : 'Cart',
        ),
      ],
    );
  }
}
