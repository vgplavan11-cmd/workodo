import 'package:flutter/material.dart';

class AppTheme {
  static const Color background = Color(0xFFFFFBEB); // Warm sunny cream
  static const Color surface = Colors.white;
  static const Color yellowPrimary = Color(0xFFF59E0B); // Vibrant Amber-Yellow
  static const Color yellowBright = Color(0xFFFACC15); // Bright Sunshine Yellow
  static const Color yellowSoft = Color(0xFFFEF3C7); // Soft Butter Yellow
  static const Color yellowBorder = Color(0xFFFDE68A); // Warm Amber Border
  static const Color inkDark = Color(0xFF1F2937); // Deep Charcoal

  static const Color personalBadge = Color(0xFF7C3AED); // Vibrant Violet
  static const Color assignedBadge = Color(0xFF0284C7); // Sky Blue
  static const Color completedBadge = Color(0xFF10B981); // Emerald Green

  static const Color priorityLow = Color(0xFF10B981); // Emerald
  static const Color priorityMedium = Color(0xFFF59E0B); // Amber
  static const Color priorityHigh = Color(0xFFF97316); // Orange
  static const Color priorityUrgent = Color(0xFFEF4444); // Coral Red

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: yellowPrimary,
      brightness: Brightness.light,
      primary: const Color(0xFFD97706),
      onPrimary: Colors.white,
      secondary: yellowBright,
      onSecondary: inkDark,
      surface: surface,
      onSurface: inkDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFEF3C7),
        foregroundColor: inkDark,
        elevation: 0,
        scrolledUnderElevation: 2,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 1,
        shadowColor: yellowPrimary.withValues(alpha: 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: yellowBorder, width: 1.2),
        ),
        margin: EdgeInsets.zero,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: yellowBright,
        foregroundColor: inkDark,
        elevation: 3,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: yellowBorder, width: 1.3),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: yellowBorder, width: 1.3),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD97706), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: yellowBright,
          foregroundColor: inkDark,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 1,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: inkDark,
          side: const BorderSide(color: yellowPrimary, width: 1.4),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: yellowSoft,
        selectedColor: yellowBright,
        labelStyle: const TextStyle(color: inkDark, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
