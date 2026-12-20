import 'package:flutter/material.dart';

class AppTheme {
  // Updated by the root MaterialApp builder whenever the active brightness changes.
  static bool isDarkMode = false;
  static Color adaptiveTextColor(Color lightModeColor) => isDarkMode ? Colors.white : lightModeColor;
  static Color get adaptiveSurfaceColor => isDarkMode ? const Color(0xFF000000) : cream;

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

  static ThemeData get darkTheme {
    const black = Color(0xFF000000);
    const surface = Color(0xFF000000);
    const white = Color(0xFFFFFFFF);
    const mutedText = Color(0xFFFFFFFF);
    const outline = Color(0xFF424242);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: white,
        onPrimary: black,
        secondary: gold,
        onSecondary: black,
        surface: surface,
        onSurface: white,
        error: Color(0xFFFF6B6B),
        onError: black,
      ),
      scaffoldBackgroundColor: black,
      canvasColor: black,
      cardColor: surface,
      dividerColor: outline,
      visualDensity: VisualDensity.standard,
      appBarTheme: const AppBarTheme(
        backgroundColor: black,
        foregroundColor: white,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: white, fontSize: 20, fontWeight: FontWeight.w800),
        iconTheme: IconThemeData(color: white, size: 24),
      ),
      cardTheme: const CardTheme(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          side: BorderSide(color: outline),
        ),
      ),
      textTheme: ThemeData.dark().textTheme.apply(
        bodyColor: white,
        displayColor: white,
      ),
      iconTheme: const IconThemeData(color: white, size: 23),
      listTileTheme: const ListTileThemeData(
        textColor: white,
        iconColor: white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: const TextStyle(color: white, fontSize: 14),
        labelStyle: const TextStyle(color: white, fontSize: 14),
        prefixIconColor: white,
        suffixIconColor: white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: outline)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: outline)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: white, width: 1.6)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: white,
          foregroundColor: black,
          disabledBackgroundColor: outline,
          disabledForegroundColor: mutedText,
          minimumSize: const Size(48, 50),
          elevation: 0,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: white,
          side: const BorderSide(color: outline, width: 1.2),
          minimumSize: const Size(44, 48),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: white)),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: white,
        foregroundColor: black,
        elevation: 2,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: const Color(0xFF303030),
        side: const BorderSide(color: outline),
        labelStyle: const TextStyle(color: white, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: outline)),
        titleTextStyle: const TextStyle(color: white, fontSize: 20, fontWeight: FontWeight.w800),
        contentTextStyle: const TextStyle(color: white, fontSize: 15, height: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      ),
      dividerTheme: const DividerThemeData(color: outline, thickness: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: black,
        indicatorColor: const Color(0xFF303030),
        elevation: 8,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          color: white,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? white : mutedText,
          size: 23,
        )),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: surface,
        contentTextStyle: TextStyle(color: white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: white),
    );
  }

  static ThemeData get lightTheme {
    const canvas = Colors.white;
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
