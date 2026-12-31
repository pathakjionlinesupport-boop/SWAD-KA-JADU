import 'package:flutter/material.dart';

/// Customer navigation is intentionally consolidated into the Services screen.
/// Settings is opened from the Services app bar; retired Home and Cart tabs are
/// not exposed to customers.
class CustomerBottomNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const CustomerBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
