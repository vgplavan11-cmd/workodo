import 'package:flutter/material.dart';

class AppTheme {
  // Elegant Formal Palette — Warm Alabaster, Deep Slate & Champagne Gold
  static const Color background = Color(0xFFF8F7F4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFF1F0EC);
  static const Color inputFillAlt = Color(0xFFEBEAE4);
  static const Color hairline = Color(0xFFE5E2DA);

  static const Color navyDark = Color(0xFF1E293B);
  static const Color bentoDark = Color(0xFF1E293B);
  static const Color inkDark = Color(0xFF1E293B);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color inkSubtle = Color(0xFF94A3B8);

  static const Color yellowPrimary = Color(0xFFB48327); // Refined Bronze-Gold
  static const Color yellowBright = Color(0xFFD4A843); // Champagne Gold
  static const Color yellowSoft = Color(0xFFFBF5E6); // Soft Cream-Gold
  static const Color yellowBorder = Color(0xFFE8DFC8); // Subtle Gold Border
  static const Color forestGreen = Color(0xFF15803D);

  static const Color personalBadge = Color(0xFF4F46E5); // Muted Indigo
  static const Color assignedBadge = Color(0xFF0369A1); // Steel Blue
  static const Color completedBadge = Color(0xFF15803D); // Sage Green

  static const Color priorityLow = Color(0xFF15803D); // Sage
  static const Color priorityMedium = Color(0xFFB45309); // Warm Amber
  static const Color priorityHigh = Color(0xFFC2410C); // Terracotta
  static const Color priorityUrgent = Color(0xFFB91C1C); // Deep Crimson

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: navyDark.withValues(alpha: 0.04),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: navyDark.withValues(alpha: 0.02),
          blurRadius: 3,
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
      seedColor: yellowPrimary,
      brightness: Brightness.light,
      primary: navyDark,
      onPrimary: Colors.white,
      secondary: yellowBright,
      onSecondary: navyDark,
      surface: surface,
      onSurface: inkDark,
    );

    final baseTextTheme = ThemeData.light().textTheme;
    final formalTextTheme = baseTextTheme.apply(
      fontFamily: 'Inter',
      bodyColor: inkDark,
      displayColor: inkDark,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: colorScheme,
      textTheme: formalTextTheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: inkDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: formalTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: inkDark,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shadowColor: navyDark.withValues(alpha: 0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: hairline, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: navyDark,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        hintStyle: const TextStyle(color: inkSubtle, fontWeight: FontWeight.w400),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: navyDark, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: priorityUrgent, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: priorityUrgent, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: navyDark,
          foregroundColor: Colors.white,
          textStyle: formalTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: 0.1,
          ),
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: inkDark,
          backgroundColor: surface,
          side: const BorderSide(color: hairline, width: 1),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: inputFill,
        selectedColor: yellowSoft,
        labelStyle: const TextStyle(color: inkDark, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide.none,
      ),
    );
  }
}
