import 'package:flutter/material.dart';

class AppTheme {
  // SWAD KA JADU — brand palette inspired by the green, gold and ivory identity.
  static const Color forest = Color(0xFF07552E);
  static const Color emerald = Color(0xFF168447);
  static const Color crimson = Color(0xFFB51F2B);
  static const Color gold = Color(0xFFFFC928);
  static const Color cream = Color(0xFFFFF8E5);
  static const Color ivory = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF26352B);
  static const Color muted = Color(0xFF68766B);
  static const Color border = Color(0xFFE9D9A8);

  static ThemeData get darkTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: gold,
      brightness: Brightness.dark,
      primary: const Color(0xFFFFC928),
      secondary: const Color(0xFF168447),
      surface: const Color(0xFF14291D),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF101B14),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF07552E), foregroundColor: Colors.white, surfaceTintColor: Colors.transparent, elevation: 0, iconTheme: IconThemeData(color: gold)),
      cardTheme: CardTheme(color: const Color(0xFF182D20), surfaceTintColor: Colors.transparent, elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFF385542), width: 0.65)), margin: EdgeInsets.zero),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xFF21392A), labelStyle: const TextStyle(color: Color(0xFFC9BBC4)), hintStyle: const TextStyle(color: Color(0xFFB8AAB4)), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF45634D))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: gold, width: 1.6))),
      dividerTheme: const DividerThemeData(color: Color(0xFF494047)),
      snackBarTheme: const SnackBarThemeData(backgroundColor: Color(0xFF07552E), contentTextStyle: TextStyle(color: Colors.white), behavior: SnackBarBehavior.floating),
      textTheme: ThemeData.dark().textTheme.apply(
        bodyColor: const Color(0xFFF2F7EF),
        displayColor: const Color(0xFFFFF8E5),
      ),
    );
  }

  static ThemeData get lightTheme {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: forest,
      onPrimary: Colors.white,
      secondary: gold,
      onSecondary: ink,
      error: Color(0xFFB3261E),
      onError: Colors.white,
      surface: ivory,
      onSurface: ink,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: cream,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 2,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.35,
        ),
        iconTheme: IconThemeData(color: gold),
      ),
      cardTheme: const CardTheme(
        color: ivory,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: Color(0x18123D2D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          side: BorderSide(color: border, width: 0.65),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE3E6E1),
          disabledForegroundColor: muted,
          elevation: 1,
          shadowColor: forest.withOpacity(0.18),
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: forest,
          minimumSize: const Size(44, 48),
          side: const BorderSide(color: gold, width: 1.1),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: emerald,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ivory,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: const TextStyle(color: muted, fontSize: 14),
        labelStyle: const TextStyle(color: muted, fontSize: 14),
        prefixIconColor: emerald,
        suffixIconColor: emerald,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: emerald, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFB3261E)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFB3261E), width: 1.5),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: gold.withOpacity(0.14),
        selectedColor: emerald.withOpacity(0.14),
        side: BorderSide(color: gold.withOpacity(0.35)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(color: forest, fontWeight: FontWeight.w700),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: cream,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: const TextStyle(color: forest, fontSize: 20, fontWeight: FontWeight.w800),
        contentTextStyle: const TextStyle(color: ink, fontSize: 14, height: 1.45),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: cream,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: forest,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(color: forest, fontSize: 30, fontWeight: FontWeight.w900, height: 1.15),
        headlineMedium: TextStyle(color: forest, fontSize: 27, fontWeight: FontWeight.w800, height: 1.2),
        titleLarge: TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.w800),
        titleMedium: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(color: ink, fontSize: 16, height: 1.45),
        bodyMedium: TextStyle(color: muted, fontSize: 14, height: 1.4),
        labelLarge: TextStyle(color: forest, fontSize: 14, fontWeight: FontWeight.w800),
      ),
    );
  }
}
