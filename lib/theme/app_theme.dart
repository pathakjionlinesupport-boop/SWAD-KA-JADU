import 'package:flutter/material.dart';

class AppTheme {
  // Legacy constants remain available to existing screens; their values are
  // mapped to the new monochrome palette instead of removing old references.
  static const Color forest = Colors.black;
  static const Color emerald = Colors.black;
  static const Color crimson = Colors.black;
  static const Color gold = Colors.white;
  static const Color cream = Colors.white;
  static const Color ivory = Colors.white;
  static const Color ink = Colors.black;
  static const Color muted = Colors.black;
  static const Color border = Colors.black;

  static ThemeData get darkTheme {
    const w = Colors.white, b = Colors.black;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: w, onPrimary: b, secondary: w, onSecondary: b,
        surface: b, onSurface: w, error: w, onError: b,
      ),
      scaffoldBackgroundColor: b, canvasColor: b, cardColor: b,
      dividerColor: w, visualDensity: VisualDensity.standard,
      appBarTheme: const AppBarTheme(
        backgroundColor: b, foregroundColor: w, elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: w, fontSize: 21, fontWeight: FontWeight.w800),
        iconTheme: IconThemeData(color: w, size: 24),
      ),
      cardTheme: CardTheme(
        color: b, surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: w),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: b, foregroundColor: w,
          minimumSize: const Size(48, 50), side: const BorderSide(color: w),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: w, side: const BorderSide(color: w),
          minimumSize: const Size(44, 48),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: w)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: b,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: w, fontSize: 15),
        labelStyle: const TextStyle(color: w, fontSize: 15),
        prefixIconColor: w, suffixIconColor: w,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: w)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: w)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: w, width: 2)),
      ),
      iconTheme: const IconThemeData(color: w, size: 24),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: b, foregroundColor: w, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)), side: BorderSide(color: w)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: b, selectedColor: b, side: const BorderSide(color: w),
        labelStyle: const TextStyle(color: w, fontWeight: FontWeight.w700),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: b, surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: w)),
        titleTextStyle: const TextStyle(color: w, fontSize: 21, fontWeight: FontWeight.w800),
        contentTextStyle: const TextStyle(color: w, fontSize: 16, height: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: b, surfaceTintColor: Colors.transparent),
      dividerTheme: const DividerThemeData(color: w, thickness: 1),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: b, contentTextStyle: TextStyle(color: w, fontSize: 15),
        behavior: SnackBarBehavior.floating,
      ),
      textTheme: ThemeData.dark().textTheme.apply(bodyColor: w, displayColor: w, fontSizeFactor: 1.08),
    );
  }

  static ThemeData get lightTheme {
    const w = Colors.white, b = Colors.black;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: b, onPrimary: w, secondary: b, onSecondary: w,
        surface: w, onSurface: b, error: b, onError: w,
      ),
      scaffoldBackgroundColor: w, canvasColor: w, cardColor: w,
      dividerColor: b, visualDensity: VisualDensity.standard,
      appBarTheme: const AppBarTheme(
        backgroundColor: w, foregroundColor: b, elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: b, fontSize: 21, fontWeight: FontWeight.w800),
        iconTheme: IconThemeData(color: b, size: 24),
      ),
      cardTheme: CardTheme(
        color: w, surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: b),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: w, foregroundColor: b,
          minimumSize: const Size(48, 50), side: const BorderSide(color: b),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: b, side: const BorderSide(color: b),
          minimumSize: const Size(44, 48),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: b)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: w,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: b, fontSize: 15),
        labelStyle: const TextStyle(color: b, fontSize: 15),
        prefixIconColor: b, suffixIconColor: b,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: b)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: b)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: b, width: 2)),
      ),
      iconTheme: const IconThemeData(color: b, size: 24),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: w, foregroundColor: b, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)), side: BorderSide(color: b)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: w, selectedColor: w, side: const BorderSide(color: b),
        labelStyle: const TextStyle(color: b, fontWeight: FontWeight.w700),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: w, surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: b)),
        titleTextStyle: const TextStyle(color: b, fontSize: 21, fontWeight: FontWeight.w800),
        contentTextStyle: const TextStyle(color: b, fontSize: 16, height: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: w, surfaceTintColor: Colors.transparent),
      dividerTheme: const DividerThemeData(color: b, thickness: 1),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: b, contentTextStyle: TextStyle(color: w, fontSize: 15),
        behavior: SnackBarBehavior.floating,
      ),
      textTheme: ThemeData.light().textTheme.apply(bodyColor: b, displayColor: b, fontSizeFactor: 1.08),
    );
  }
}