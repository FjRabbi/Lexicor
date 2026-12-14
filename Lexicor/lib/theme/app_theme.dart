import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color googleBlue = Color(0xFF1A73E8);
  static const Color googleBlueDark = Color(0xFF8AB4F8);
  static const Color googleGreen = Color(0xFF188038);
  static const Color googleAmber = Color(0xFFE37400);
  static const Color googleRed = Color(0xFFD93025);

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    const scheme = ColorScheme.light(
      primary: googleBlue,
      onPrimary: Colors.white,
      secondary: Color(0xFFE8F0FE),
      onSecondary: googleBlue,
      surface: Colors.white,
      onSurface: Color(0xFF202124),
      onSurfaceVariant: Color(0xFF5F6368),
      outline: Color(0xFFDADCE0),
      outlineVariant: Color(0xFFE8EAED),
      error: googleRed,
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF1F3F4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: googleBlue, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    const scheme = ColorScheme.dark(
      primary: googleBlueDark,
      onPrimary: Color(0xFF041E49),
      secondary: Color(0xFF1F2A3C),
      onSecondary: googleBlueDark,
      surface: Color(0xFF1E2025),
      onSurface: Color(0xFFE8EAED),
      onSurfaceVariant: Color(0xFF9AA0A6),
      outline: Color(0xFF3C4043),
      outlineVariant: Color(0xFF2D3035),
      error: Color(0xFFF28B82),
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF121417),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF282B30),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: googleBlueDark, width: 1.5),
        ),
      ),
    );
  }
}
