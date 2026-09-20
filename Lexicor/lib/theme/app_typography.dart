import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Executive Precision typography scale for Lexicor.
///
/// Powered entirely by Plus Jakarta Sans. Only two weights are permitted:
/// Regular (400) for descriptive narrative and SemiBold (600) for headers,
/// actionable triggers, and visual hierarchy anchors.
abstract final class AppTypography {
  static String get _fontFamily => GoogleFonts.plusJakartaSans().fontFamily!;

  // ── Display ────────────────────────────────────────────────────
  /// 40px — Paywall main headline, hero titles (desktop).
  static TextStyle get displayLg => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 40,
        height: 48 / 40,
        letterSpacing: -0.8, // -0.02em
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      );

  /// 30px — Dashboard gauge main count, hero cards (mobile).
  static TextStyle get displayLgMobile => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 30,
        height: 38 / 30,
        letterSpacing: -0.6, // -0.02em
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      );

  // ── Headline ───────────────────────────────────────────────────
  /// 28px — Flashcard target lexeme, page titles.
  static TextStyle get headlineXl => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 28,
        height: 36 / 28,
        letterSpacing: -0.42, // -0.015em
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      );

  /// 22px — Section hero headers, profile name.
  static TextStyle get headlineLg => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 22,
        height: 28 / 22,
        letterSpacing: -0.22, // -0.01em
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      );

  /// 18px — Card sub-headings, definition targets, app bar titles.
  static TextStyle get headlineSm => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 18,
        height: 24 / 18,
        letterSpacing: -0.09, // -0.005em
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      );

  // ── Body ───────────────────────────────────────────────────────
  /// 18px — Prominent example sentences, large reading passages.
  static TextStyle get bodyLg => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 18,
        height: 28 / 18,
        fontWeight: FontWeight.w400,
        color: AppColors.onSurface,
      );

  /// 15px — Context usage sentences, body copy, inputs.
  static TextStyle get bodyMd => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 15,
        height: 24 / 15,
        fontWeight: FontWeight.w400,
        color: AppColors.onSurface,
      );

  /// 13px — Sub-translations, grammar notes, footnotes.
  static TextStyle get bodySm => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 13,
        height: 20 / 13,
        fontWeight: FontWeight.w400,
        color: AppColors.onSurfaceVariant,
      );

  // ── Label ──────────────────────────────────────────────────────
  /// 14px — Primary button labels, nav link text, settings titles.
  static TextStyle get labelLg => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0.14, // +0.01em
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      );

  /// 12px — Table badges, phonetic guides, filter chips.
  static TextStyle get labelMd => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.24, // +0.02em
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      );

  /// 11px — Micro metadata tags, status pills, bottom nav labels.
  static TextStyle get labelSm => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 11,
        height: 14 / 11,
        letterSpacing: 0.44, // +0.04em
        fontWeight: FontWeight.w600,
        color: AppColors.onSurfaceVariant,
      );

  // ── Aliases ────────────────────────────────────────────────────
  static TextStyle get headingSm => headlineSm;
  static TextStyle get headingMd => headlineLg;
  static TextStyle get headingLg => headlineLg;
  static TextStyle get headingXl => headlineXl;
  static TextStyle get headlineMedium => headlineLg;
  static TextStyle get labelLarge => labelLg;
  static TextStyle get labelMedium => labelMd;
  static TextStyle get labelSmall => labelSm;
  static TextStyle get labelXs => labelSm;
  static TextStyle get bodyLarge => bodyLg;
  static TextStyle get bodyMedium => bodyMd;
  static TextStyle get bodySmall => bodySm;
  static TextStyle get displaySm => headlineLg;
  static TextStyle get h3 => headlineSm;
}
