import 'package:flutter/material.dart';

class AppTheme {
  // A warm, premium Indian-food palette used consistently across the app.
  static const Color forest = Color(0xFF24172D);
  static const Color emerald = Color(0xFF65465F);
  static const Color crimson = Color(0xFF9D4B48);
  static const Color gold = Color(0xFFC69A55);
  static const Color cream = Color(0xFFF7F1E8);
  static const Color ivory = Color(0xFFFFFCF8);
  static const Color ink = Color(0xFF2D2730);
  static const Color muted = Color(0xFF77717A);
  static const Color border = Color(0xFFE6DCCF);

  static ThemeData get darkTheme => lightTheme;

  static ThemeData get lightTheme {
    const canvas = cream;
    const surface = Colors.white;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: forest, onPrimary: Colors.white,
        secondary: gold, onSecondary: forest,
        surface: surface, onSurface: ink,
        error: crimson, onError: Colors.white,
      ),
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: surface,
      dividerColor: border,
      visualDensity: VisualDensity.standard,
      appBarTheme: const AppBarTheme(
        backgroundColor: canvas, foregroundColor: forest, elevation: 0,
        centerTitle: false, surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: forest, fontSize: 20, fontWeight: FontWeight.w800),
        iconTheme: IconThemeData(color: forest, size: 24),
      ),
      // Keep any legacy Card widgets visually flat; screens use clear sections and dividers.
      cardTheme: const CardTheme(
        color: Colors.transparent, surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent, elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide.none),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: forest, foregroundColor: Colors.white,
          disabledBackgroundColor: forest.withOpacity(.25),
          disabledForegroundColor: Colors.white70,
          minimumSize: const Size(48, 50), elevation: 1,
          shadowColor: forest.withOpacity(.18),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: forest, side: const BorderSide(color: border, width: 1.2),
          minimumSize: const Size(44, 48),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: forest)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: ivory,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: const TextStyle(color: muted, fontSize: 14),
        labelStyle: const TextStyle(color: muted, fontSize: 14),
        prefixIconColor: emerald, suffixIconColor: emerald,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: emerald, width: 1.6)),
      ),
      iconTheme: const IconThemeData(color: forest, size: 23),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: forest, foregroundColor: Colors.white, elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(17))),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cream, selectedColor: gold.withOpacity(.22),
        side: const BorderSide(color: border),
        labelStyle: const TextStyle(color: forest, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: ivory, surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: const TextStyle(color: forest, fontSize: 20, fontWeight: FontWeight.w800),
        contentTextStyle: const TextStyle(color: ink, fontSize: 15, height: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: ivory, surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white, indicatorColor: gold.withOpacity(.20),
        elevation: 8, height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          color: states.contains(WidgetState.selected) ? forest : muted,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? forest : muted, size: 23,
        )),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: forest,
        contentTextStyle: TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
      ),
      textTheme: ThemeData.light().textTheme.apply(bodyColor: ink, displayColor: forest),
    );
  }
}
