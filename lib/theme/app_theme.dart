import 'package:flutter/material.dart';

class AppTheme {
  static const Color forest = Color(0xFF123D2D);
  static const Color emerald = Color(0xFF1D6045);
  static const Color gold = Color(0xFFD6AD62);
  static const Color cream = Color(0xFFFFF9EF);
  static const Color ivory = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF25352D);
  static const Color muted = Color(0xFF78847B);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: forest,
        primary: forest,
        secondary: gold,
        surface: ivory,
        onPrimary: Colors.white,
        onSecondary: ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 21,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      cardTheme: const CardTheme(
        color: ivory,
        elevation: 3,
        shadowColor: Color(0x1A123D2D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: forest,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: forest,
          fontSize: 27,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        bodyLarge: TextStyle(color: ink, fontSize: 16),
        bodyMedium: TextStyle(color: muted, fontSize: 14),
      ),
    );
  }
}
