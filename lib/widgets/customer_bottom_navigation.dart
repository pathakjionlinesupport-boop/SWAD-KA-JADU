import 'package:flutter/material.dart';
import '../screens/customer_flow.dart' show CartScreen;
import '../screens/customer_settings_screen.dart';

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
      onDestinationSelected: (index) {
        if (index == selectedIndex) return;
        if (index == 2 || index == 4) {
          final Widget page = index == 2 ? CartScreen() : CustomerSettingsScreen();
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
          return;
        }
        onDestinationSelected(index);
      },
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
          icon: const Icon(Icons.shopping_bag_outlined),
          selectedIcon: const Icon(Icons.shopping_bag_rounded),
          label: hi ? 'कार्ट' : 'Cart',
        ),
        NavigationDestination(
          icon: const Icon(Icons.room_service_outlined),
          selectedIcon: const Icon(Icons.room_service_rounded),
          label: hi ? 'कैटरर्स' : 'Caterers',
        ),
        NavigationDestination(
          icon: const Icon(Icons.settings_outlined),
          selectedIcon: const Icon(Icons.settings_rounded),
          label: hi ? 'सेटिंग्स' : 'Settings',
        ),
      ],
    );
  }
}
