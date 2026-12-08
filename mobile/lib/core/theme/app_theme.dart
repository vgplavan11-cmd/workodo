import 'package:flutter/material.dart';

class AppTheme {
  // Tactile Bento Palette
  static const Color background = Color(0xFFFDFBF7); // Warm alabaster cream
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFEEF1F6); // Soft light-gray tint
  static const Color inputFillAlt = Color(0xFFF1F3F5);

  static const Color navyDark = Color(0xFF0F172A); // Deep navy
  static const Color bentoDark = Color(0xFF12151C); // Bento dark anchor
  static const Color inkDark = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color inkSubtle = Color(0xFF94A3B8);

  static const Color yellowPrimary = Color(0xFFFFC400); // Exact logo gold/yellow
  static const Color yellowBright = Color(0xFFFFC400); // Exact logo gold/yellow
  static const Color yellowSoft = Color(0xFFFEF9C3); // Soft warm yellow tint
  static const Color yellowBorder = Color(0xFFFDE68A);
  static const Color forestGreen = Color(0xFF14532D); // High-contrast forest green

  static const Color personalBadge = Color(0xFF7C3AED); // Violet
  static const Color assignedBadge = Color(0xFF0284C7); // Sky Blue
  static const Color completedBadge = Color(0xFF10B981); // Soft Emerald Green

  static const Color priorityLow = Color(0xFF10B981); // Emerald
  static const Color priorityMedium = Color(0xFFF59E0B); // Amber
  static const Color priorityHigh = Color(0xFFF97316); // Muted Orange
  static const Color priorityUrgent = Color(0xFFEF4444); // Coral Red

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: navyDark.withValues(alpha: 0.05),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: navyDark.withValues(alpha: 0.02),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static TextStyle tnum(TextStyle? base) {
    return (base ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: yellowBright,
      brightness: Brightness.light,
      primary: navyDark,
      onPrimary: Colors.white,
      secondary: yellowBright,
      onSecondary: navyDark,
      surface: surface,
      onSurface: inkDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: inkDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shadowColor: navyDark.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        margin: EdgeInsets.zero,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: yellowBright,
        foregroundColor: navyDark,
        elevation: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        hintStyle: const TextStyle(color: inkSubtle, fontWeight: FontWeight.w500),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: navyDark, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: priorityUrgent, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: priorityUrgent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: navyDark,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          minimumSize: const Size.fromHeight(54),
          shape: const StadiumBorder(),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: inkDark,
          backgroundColor: surface,
          side: BorderSide(color: navyDark.withValues(alpha: 0.08), width: 1),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: inputFill,
        selectedColor: yellowSoft,
        labelStyle: const TextStyle(color: inkDark, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
        side: BorderSide.none,
      ),
    );
  }
}
