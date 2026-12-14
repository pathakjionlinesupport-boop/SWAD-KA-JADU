import 'package:flutter/material.dart';
import '../screens/admin_gate_screen.dart' as admin_gate;
import 'home_components.dart';

/// Reserved owner-entry surface. Keep mounted outside the customer scroll view.
class PermanentAdminBanner extends StatefulWidget {
  const PermanentAdminBanner({super.key});

  @override
  State<PermanentAdminBanner> createState() => _PermanentAdminBannerState();
}

class _PermanentAdminBannerState extends State<PermanentAdminBanner> {
  int _taps = 0;
  DateTime? _lastTap;

  void _onTap() {
    final now = DateTime.now();
    if (_lastTap == null || now.difference(_lastTap!) > const Duration(seconds: 3)) {
      _taps = 0;
    }
    _lastTap = now;
    _taps++;
    if (_taps >= 7) {
      _taps = 0;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const admin_gate.AdminGateScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const ValueKey('permanent_owner_entry_banner'),
    behavior: HitTestBehavior.opaque,
    onTap: _onTap,
    child: const HomeHeader(),
  );
}
