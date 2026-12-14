import 'package:flutter/material.dart';

void main() {
  runApp(const SwadApp());
}

class SwadApp extends StatelessWidget {
  const SwadApp({super.key});

  static const Color maroon = Color(0xFF174A35);
  static const Color gold = Color(0xFFD6A64F);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SWAD KA JADU',
      theme: ThemeData(
        colorSchemeSeed: maroon,
        useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(
          backgroundColor: maroon,
          title: const Text(
            'SWAD KA JADU',
            style: TextStyle(color: Colors.white),
          ),
        ),
        body: const Center(
          child: Text(
            'स्वाद का जादू',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: maroon,
            ),
          ),
        ),
      ),
    );
  }
}
