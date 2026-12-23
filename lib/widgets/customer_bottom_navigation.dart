import 'package:flutter/material.dart';
import '../screens/customer_flow.dart' show CartScreen;
import '../screens/customer_settings_screen.dart';
import '../screens/customer_services_screen.dart';
import '../services/app_screen_visibility_store.dart';

class _CustomerNavItem {
  const _CustomerNavItem(this.id, this.originalIndex, this.destination);
  final String id;
  final int originalIndex;
  final NavigationDestination destination;
}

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
    const allItems = <_CustomerNavItem>[
      _CustomerNavItem('home', 0, NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'होम',
      )),
      _CustomerNavItem('menu', 1, NavigationDestination(
        icon: Icon(Icons.restaurant_menu_outlined),
        selectedIcon: Icon(Icons.restaurant_menu_rounded),
        label: 'मेन्यू',
      )),
      _CustomerNavItem('cart', 2, NavigationDestination(
        icon: Icon(Icons.shopping_bag_outlined),
        selectedIcon: Icon(Icons.shopping_bag_rounded),
        label: 'कार्ट',
      )),
      _CustomerNavItem('my_shop', 3, NavigationDestination(
        icon: Icon(Icons.storefront_outlined),
        selectedIcon: Icon(Icons.storefront_rounded),
        label: 'माय शॉप',
      )),
      _CustomerNavItem('settings', 4, NavigationDestination(
        icon: Icon(Icons.settings_outlined),
        selectedIcon: Icon(Icons.settings_rounded),
        label: 'सेटिंग्स',
      )),
      _CustomerNavItem('services', 5, NavigationDestination(
        icon: Icon(Icons.grid_view_outlined),
        selectedIcon: Icon(Icons.grid_view_rounded),
        label: 'सर्विसेज',
      )),
    ];

    final localizedItems = allItems.map((item) {
      final label = switch (item.id) {
        'home' => hi ? 'होम' : 'Home',
        'menu' => hi ? 'मेन्यू' : 'Menu',
        'cart' => hi ? 'कार्ट' : 'Cart',
        'my_shop' => hi ? 'माय शॉप' : 'My Shop',
        'settings' => hi ? 'सेटिंग्स' : 'Settings',
        _ => hi ? 'सर्विसेज' : 'Services',
      };
      return _CustomerNavItem(item.id, item.originalIndex, NavigationDestination(
        icon: item.destination.icon,
        selectedIcon: item.destination.selectedIcon,
        label: label,
      ));
    }).toList();

    return StreamBuilder<Set<String>>(
      stream: AppScreenVisibilityStore.instance.watchHiddenScreens(),
      builder: (context, snapshot) {
        final hidden = snapshot.data ?? <String>{};
        final visibleItems = localizedItems.where((item) => !hidden.contains(item.id)).toList();
        final safeItems = visibleItems.isEmpty ? [localizedItems.first] : visibleItems;
        var visibleSelectedIndex = safeItems.indexWhere((item) => item.originalIndex == selectedIndex);
        if (visibleSelectedIndex < 0) visibleSelectedIndex = 0;

        return NavigationBar(
          elevation: 5,
          height: 70,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          selectedIndex: visibleSelectedIndex,
          onDestinationSelected: (visibleIndex) {
            final originalIndex = safeItems[visibleIndex].originalIndex;
            if (originalIndex == selectedIndex) return;
            if (originalIndex == 2 || originalIndex == 4 || originalIndex == 5) {
              final Widget page = originalIndex == 2 ? CartScreen()
                : originalIndex == 4 ? CustomerSettingsScreen() : const CustomerServicesScreen();
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
              return;
            }
            onDestinationSelected(originalIndex);
          },
          destinations: safeItems.map((item) => item.destination).toList(),
        );
      },
    );
  }
}
