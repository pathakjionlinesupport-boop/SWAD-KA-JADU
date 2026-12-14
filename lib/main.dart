
import 'package:flutter/material.dart';

import 'theme/app_theme.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SwadApp());
}

class SwadApp extends StatelessWidget {
  const SwadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SWAD KA JADU',
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
    );
  }
}
