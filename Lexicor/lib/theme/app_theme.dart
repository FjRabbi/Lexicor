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
    const mistCanvas = Color(0xFFEDF0F4);
    const mistCard = Color(0xFFF6F8FA);
    const mistInput = Color(0xFFE6EAEF);
    const mistContainerHighest = Color(0xFFE1E5EB);
    const slateBlue = Color(0xFF2563EB);
    const mistBorder = Color(0xFFD5DBE3);
    const mistDivider = Color(0xFFE2E6EC);

    const scheme = ColorScheme.light(
      primary: slateBlue,
      onPrimary: Colors.white,
      secondary: Color(0xFFDCE8FD),
      onSecondary: slateBlue,
      surface: mistCard,
      surfaceContainerHighest: mistContainerHighest,
      onSurface: Color(0xFF17202E),
      onSurfaceVariant: Color(0xFF5A6577),
      outline: mistBorder,
      outlineVariant: mistDivider,
      error: Color(0xFFDC2626),
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: mistCanvas,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        color: mistCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: mistBorder, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(color: mistDivider, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mistInput,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: mistBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: mistBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: slateBlue, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: const BorderSide(color: mistBorder),
        ),
        selectedColor: const Color(0xFFDCE8FD),
        backgroundColor: mistCard,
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
