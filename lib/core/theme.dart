import 'package:flutter/material.dart';

/// Fixly design system, taken from the wireframe mockups in `wireframes/`.
class FixlyColors {
  FixlyColors._();

  static const Color dark = Color(0xFF142C24);
  static const Color green = Color(0xFF215A42);
  static const Color lime = Color(0xFFD8F780);
  static const Color mint = Color(0xFFE6F2E5);
  static const Color paper = Color(0xFFF5F7F2);
  static const Color ink = Color(0xFF13251E);
  static const Color sub = Color(0xFF52625A);
  static const Color amber = Color(0xFFF7EBCF);
  static const Color rust = Color(0xFF803E24);
  static const Color line = Color(0xFFDEE6DE);
  static const Color cardDark = Color(0xFF1D3A2F);
  static const Color blockedBg = Color(0xFFFCECE4);
}

ThemeData buildFixlyTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: FixlyColors.green,
    primary: FixlyColors.green,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: FixlyColors.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: FixlyColors.paper,
      foregroundColor: FixlyColors.ink,
      elevation: 0,
      centerTitle: false,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w800,
        color: FixlyColors.ink,
        height: 1.1,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        color: FixlyColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: FixlyColors.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: FixlyColors.ink,
      ),
      bodyMedium: TextStyle(fontSize: 15, color: FixlyColors.ink),
      bodySmall: TextStyle(fontSize: 13, color: FixlyColors.sub),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: FixlyColors.sub),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: FixlyColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: FixlyColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: FixlyColors.green, width: 1.6),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: FixlyColors.mint,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontWeight: FontWeight.w700,
          color: selected ? FixlyColors.green : FixlyColors.sub,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? FixlyColors.green : FixlyColors.sub,
        );
      }),
    ),
  );
}
