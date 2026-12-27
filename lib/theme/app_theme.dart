import 'package:flutter/material.dart';

class AppTheme {
  // Updated by the root MaterialApp builder whenever the active brightness changes.
  static bool isDarkMode = false;
  static Color adaptiveTextColor(Color lightModeColor) => isDarkMode ? Colors.white : lightModeColor;
  static Color get adaptiveSurfaceColor => isDarkMode ? const Color(0xFF14211B) : cream;

  // SEVA SANGAM's shared premium forest, emerald, gold and cream brand palette.
  static const Color forest = Color(0xFF123D32);
  static const Color emerald = Color(0xFF16815E);
  static const Color crimson = Color(0xFFC62828);
  static const Color gold = Color(0xFFD6A63A);
  static const Color cream = Color(0xFFF7F2E8);
  static const Color ivory = Color(0xFFFFFEFC);
  static const Color ink = Color(0xFF17231D);
  static const Color muted = Color(0xFF5E6B63);
  static const Color border = Color(0xFFE5E0D5);

  static ThemeData get darkTheme {
    const black = Color(0xFF0B1210);
    const surface = Color(0xFF14211B);
    const white = Color(0xFFF7FFF9);
    const mutedText = Color(0xFFB7C9BE);
    const outline = Color(0xFF31463A);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: emerald,
        onPrimary: white,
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
        backgroundColor: forest,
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
          backgroundColor: emerald,
          foregroundColor: white,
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
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: gold)),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: emerald,
        foregroundColor: white,
        elevation: 2,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: const Color(0xFF244B38),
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
        indicatorColor: const Color(0xFF244B38),
        elevation: 8,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          color: white,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? gold : mutedText,
          size: 23,
        )),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: surface,
        contentTextStyle: TextStyle(color: white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: emerald),
    );
  }

  static ThemeData get lightTheme {
    const canvas = Color(0xFFF7F5EF);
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
        backgroundColor: forest, foregroundColor: Colors.white, elevation: 0,
        centerTitle: false, surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: .15),
        iconTheme: IconThemeData(color: Colors.white, size: 24),
      ),
      // Keep any legacy Card widgets visually flat; screens use clear sections and dividers.
      cardTheme: const CardTheme(
        color: Colors.white, surfaceTintColor: Colors.transparent,
        shadowColor: forest, elevation: 1,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18)), side: BorderSide(color: border, width: .8)),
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
