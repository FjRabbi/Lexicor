import 'package:flutter/material.dart';

class LanguageInfo {
  final String code;
  final String name;
  final String translateCode;
  final String ttsLocale;
  final bool isRtl;
  final bool hasNonLatinScript;
  final List<Color> flagColors;

  const LanguageInfo({
    required this.code,
    required this.name,
    required this.translateCode,
    required this.ttsLocale,
    this.isRtl = false,
    this.hasNonLatinScript = false,
    required this.flagColors,
  });

  /// All supported target languages, sorted lexicographically by display name.
  static const List<LanguageInfo> supported = [
    LanguageInfo(
      code: 'ar',
      name: 'Arabic',
      translateCode: 'ar',
      ttsLocale: 'ar-SA',
      isRtl: true,
      hasNonLatinScript: true,
      flagColors: [Color(0xFF159654), Color(0xFF159654), Color(0xFF159654)],
    ),
    LanguageInfo(
      code: 'nl',
      name: 'Dutch',
      translateCode: 'nl',
      ttsLocale: 'nl-NL',
      flagColors: [Color(0xFFAE1C28), Color(0xFFFFFFFF), Color(0xFF21468B)],
    ),
    LanguageInfo(
      code: 'fr',
      name: 'French',
      translateCode: 'fr',
      ttsLocale: 'fr-FR',
      flagColors: [Color(0xFF002395), Color(0xFFFFFFFF), Color(0xFFED2939)],
    ),
    LanguageInfo(
      code: 'de',
      name: 'German',
      translateCode: 'de',
      ttsLocale: 'de-DE',
      flagColors: [Color(0xFF000000), Color(0xFFDD0000), Color(0xFFFFCE00)],
    ),
    LanguageInfo(
      code: 'id',
      name: 'Indonesian',
      translateCode: 'id',
      ttsLocale: 'id-ID',
      flagColors: [Color(0xFFFF0000), Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    ),
    LanguageInfo(
      code: 'it',
      name: 'Italian',
      translateCode: 'it',
      ttsLocale: 'it-IT',
      flagColors: [Color(0xFF009246), Color(0xFFFFFFFF), Color(0xFFCE2B37)],
    ),
    LanguageInfo(
      code: 'ja',
      name: 'Japanese',
      translateCode: 'ja',
      ttsLocale: 'ja-JP',
      hasNonLatinScript: true,
      flagColors: [Color(0xFFFFFFFF), Color(0xFFBC002D), Color(0xFFFFFFFF)],
    ),
    LanguageInfo(
      code: 'zh',
      name: 'Mandarin',
      translateCode: 'zh-CN',
      ttsLocale: 'zh-CN',
      hasNonLatinScript: true,
      flagColors: [Color(0xFFDE2910), Color(0xFFDE2910), Color(0xFFDE2910)],
    ),
    LanguageInfo(
      code: 'pt',
      name: 'Portuguese',
      translateCode: 'pt',
      ttsLocale: 'pt-PT',
      flagColors: [Color(0xFF006600), Color(0xFFFF0000), Color(0xFF006600)],
    ),
    LanguageInfo(
      code: 'ru',
      name: 'Russian',
      translateCode: 'ru',
      ttsLocale: 'ru-RU',
      hasNonLatinScript: true,
      flagColors: [Color(0xFFFFFFFF), Color(0xFF0039A6), Color(0xFFD52B1E)],
    ),
    LanguageInfo(
      code: 'es',
      name: 'Spanish',
      translateCode: 'es',
      ttsLocale: 'es-ES',
      flagColors: [Color(0xFFAA151B), Color(0xFFF1BF00), Color(0xFFAA151B)],
    ),
    LanguageInfo(
      code: 'th',
      name: 'Thai',
      translateCode: 'th',
      ttsLocale: 'th-TH',
      hasNonLatinScript: true,
      flagColors: [Color(0xFFED1C24), Color(0xFF241D4F), Color(0xFFED1C24)],
    ),
  ];

  static LanguageInfo fromCode(String code) {
    final normalized = code.toLowerCase();
    return supported.firstWhere(
      (l) => l.code == normalized || l.translateCode.toLowerCase() == normalized,
      orElse: () => supported.firstWhere((l) => l.code == 'de'),
    );
  }
}
