import 'package:flutter/material.dart';

/// Executive Precision color palette for Lexicor.
///
/// All surfaces are 100% solid opacity. Elevation is achieved through
/// tonal surface tiers and crisp 1px keylines, never through blur or
/// diffuse drop-shadows.
abstract final class AppColors {
  // ── Surface Hierarchy ──────────────────────────────────────────
  /// Deepest structural void — root canvas, full-bleed viewport bg.
  static const Color canvas = Color(0xFF090D14);

  /// Global nav bars, persistent rails, header bands.
  static const Color surfaceDim = Color(0xFF0F141C);

  /// Standard card containers, flashcard planes, list item bg.
  static const Color surfaceLow = Color(0xFF121722);

  /// Nested modules, input backgrounds, table sub-rows.
  static const Color surfaceContainer = Color(0xFF1B2028);

  /// Elevated interactive tiles, selected items, hover planes.
  static const Color surfaceHigh = Color(0xFF252A33);

  /// Highest tonal elevation, badge backgrounds, active segments.
  static const Color surfaceHighest = Color(0xFF30353E);

  // ── Keylines & Borders ─────────────────────────────────────────
  /// Default 1px card border, divider lines, table rules.
  static const Color border = Color(0xFF222D3E);

  /// Active borders, focused cards, secondary icons.
  static const Color borderStrong = Color(0xFF3B4B64);

  /// Direct focus states and key metric boundaries.
  static const Color borderAccent = Color(0xFF0066FF);

  // ── Text ───────────────────────────────────────────────────────
  /// Maximum readability — headlines, primary targets, key figures.
  static const Color onSurface = Color(0xFFF1F5F9);

  /// Contextual — translations, metadata, sub-headings.
  static const Color onSurfaceVariant = Color(0xFF94A3B8);

  /// Muted — placeholders, inactive items, structural labels.
  static const Color onSurfaceMuted = Color(0xFF64748B);

  // ── Accents ────────────────────────────────────────────────────
  /// Executive Cobalt — primary CTA, active tabs, progress bars.
  static const Color primary = Color(0xFF0066FF);

  /// Primary hover / pressed state.
  static const Color primaryHover = Color(0xFF0052CC);

  /// Highlighted words, tag accents, brand letter-marks.
  static const Color primaryLight = Color(0xFF3B82F6);

  /// Primary tint — PRO badge text, soft highlights.
  static const Color primaryTint = Color(0xFFB3C5FF);

  /// Electric Cyan — live sync dots, keyword highlights, retention counters.
  static const Color cyan = Color(0xFF00D2FF);

  /// Muted cyan — informational tags, sub-metric trends.
  static const Color cyanMuted = Color(0xFF0EA5E9);

  /// Light cyan — secondary text highlights, feature badge icons.
  static const Color cyanLight = Color(0xFFA5E7FF);

  /// Tertiary deep blue — tertiary containers.
  static const Color tertiaryContainer = Color(0xFF0079AD);

  // ── Semantic ───────────────────────────────────────────────────
  /// Mastered status, high retention, success indicators.
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFF34D399);

  /// Learning status, due-soon, streak fire, decay warnings.
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFBBF24);

  /// Struggling cards, missed cadence, destructive actions.
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFF87171);
  static const Color errorMuted = Color(0xFFFFB4AB);

  // ── Aliases ────────────────────────────────────────────────────
  static const Color background = canvas;
  static const Color surface = surfaceLow;
  static const Color textPrimary = onSurface;
  static const Color textSecondary = onSurfaceVariant;
  static const Color textMuted = onSurfaceMuted;
  static const Color emerald = success;
  static const Color amber = warning;
  static const Color tertiary = tertiaryContainer;
}
