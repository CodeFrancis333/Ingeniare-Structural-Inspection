import 'package:flutter/material.dart';

class AppTheme {
  static const _seed = Color(0xFF1E5C66);
  static const _canvas = Color(0xFFF3F1EA);
  static const _panel = Color(0xFFFBFAF6);
  static const _panelElevated = Color(0xFFFFFFFF);
  static const _ink = Color(0xFF172328);
  static const _muted = Color(0xFF51626A);
  static const _line = Color(0xFFD5DDD8);
  static const _accent = Color(0xFFE39B3A);
  static const _accentSoft = Color(0xFFF3D6AA);

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
      surface: _panel,
      primary: _seed,
      secondary: const Color(0xFF5A7882),
      tertiary: _accent,
    ),
    scaffoldBackgroundColor: _canvas,
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme(
      displaySmall: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -1.4, height: 0.96),
      headlineMedium: TextStyle(fontSize: 29, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -1.0),
      headlineSmall: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.5),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink),
      bodyLarge: TextStyle(fontSize: 14, color: _ink, height: 1.42),
      bodyMedium: TextStyle(fontSize: 13, color: _muted, height: 1.42),
      labelLarge: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink, letterSpacing: 0.18),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: _ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.3),
    ),
    cardTheme: CardThemeData(
      color: _panelElevated,
      elevation: 0,
      margin: EdgeInsets.zero,
      shadowColor: Colors.black.withAlpha(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: _line),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? _seed.withAlpha(20) : _panelElevated,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? _seed : _ink,
        ),
        side: WidgetStateProperty.all(const BorderSide(color: _line)),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        textStyle: WidgetStateProperty.all(const TextStyle(fontWeight: FontWeight.w700)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _panelElevated,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: _seed, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _seed,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _ink,
        side: const BorderSide(color: _line),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: _panelElevated,
      selectedColor: _accentSoft.withAlpha(120),
      side: const BorderSide(color: _line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: _panelElevated,
      elevation: 12,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _line),
      ),
    ),
    dividerTheme: const DividerThemeData(color: _line),
    bottomAppBarTheme: const BottomAppBarThemeData(color: _panel, elevation: 0),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: _ink,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
