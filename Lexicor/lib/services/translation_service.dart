import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/language_info.dart';

class TranslationResult {
  final String text;
  final String pronunciation;
  final String detectedLanguage;

  const TranslationResult({
    required this.text,
    this.pronunciation = '',
    this.detectedLanguage = 'en',
  });
}

class BidirectionalTranslation {
  final String targetText;
  final String englishText;
  final String pronunciation;

  const BidirectionalTranslation({
    required this.targetText,
    required this.englishText,
    this.pronunciation = '',
  });
}

class TranslationService {
  static final TranslationService _instance = TranslationService._internal();
  factory TranslationService() => _instance;
  TranslationService._internal();

  /// Calls the Supabase Gemini `translate` Edge Function for natural, idiomatic translation
  /// that preserves proper nouns/names and produces an English-readable pronunciation guide.
  Future<BidirectionalTranslation?> _translateViaGeminiEdge(
    String input,
    String targetLangCode, {
    String mode = 'auto',
  }) async {
    try {
      final res = await Supabase.instance.client.functions.invoke(
        'translate',
        body: {
          'text': input.trim(),
          'targetLang': targetLangCode.toLowerCase(),
          'mode': mode,
        },
      );
      if (res.status == 200 && res.data is Map) {
        final map = Map<String, dynamic>.from(res.data as Map);
        final translation = (map['translation'] as String?)?.trim() ?? '';
        final english = (map['english'] as String?)?.trim() ?? '';
        final pron = (map['pronunciation'] as String?)?.trim() ?? '';
        if (translation.isNotEmpty &&
            !translation.startsWith('[Translation Failed]') &&
            english.isNotEmpty) {
          return BidirectionalTranslation(
            targetText: translation,
            englishText: english,
            pronunciation: pron.isNotEmpty
                ? pron
                : buildEnglishPronunciation(translation, targetLangCode),
          );
        }
      }
    } catch (e) {
      debugPrint('Gemini Edge translate fallback: $e');
    }
    return null;
  }

  /// Translates [input] from [from] into [to] (uses Gemini AI first for natural phrasing &
  /// name preservation, falling back to Google Translate if needed).
  Future<TranslationResult?> translate(
    String input, {
    required String from,
    required String to,
  }) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    final isEnglishTarget = to.toLowerCase() == 'en';
    final targetInfo = isEnglishTarget ? null : LanguageInfo.fromCode(to);

    if (!isEnglishTarget && from == 'en' && targetInfo != null) {
      final ai = await _translateViaGeminiEdge(
        trimmed,
        targetInfo.code,
        mode: 'en_to_target',
      );
      if (ai != null) {
        return TranslationResult(
          text: ai.targetText,
          pronunciation: ai.pronunciation,
          detectedLanguage: 'en',
        );
      }
    }

    return _translateViaGoogleFallback(trimmed, from: from, to: to);
  }

  Future<TranslationResult?> _translateViaGoogleFallback(
    String trimmed, {
    required String from,
    required String to,
  }) async {
    final isEnglishTarget = to.toLowerCase() == 'en';
    final targetInfo = isEnglishTarget ? null : LanguageInfo.fromCode(to);
    final tl = targetInfo?.translateCode ?? to.toLowerCase();

    try {
      final url =
          'https://translate.googleapis.com/translate_a/single?client=gtx&sl=$from&tl=$tl&dt=t&dt=rm&q=${Uri.encodeComponent(trimmed)}';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body);
      if (data is! List || data.isEmpty || data[0] is! List) return null;

      final chunks = data[0] as List;
      final translatedBuffer = StringBuffer();
      final pronBuffer = StringBuffer();

      for (final item in chunks) {
        if (item is List) {
          if (item.isNotEmpty && item[0] is String) {
            translatedBuffer.write(item[0] as String);
          }
          if (item.length > 2 && item[2] is String && (item[2] as String).trim().isNotEmpty) {
            if (pronBuffer.isNotEmpty) pronBuffer.write(' ');
            pronBuffer.write((item[2] as String).trim());
          }
        }
      }

      final detected = (data.length > 2 && data[2] is String)
          ? (data[2] as String).toLowerCase()
          : 'en';

      final translated = translatedBuffer.toString().trim();
      if (translated.isEmpty) return null;

      String pronunciation = pronBuffer.toString().trim();
      if (!isEnglishTarget && pronunciation.isEmpty && targetInfo != null) {
        pronunciation = buildEnglishPronunciation(translated, targetInfo.code);
      }

      return TranslationResult(
        text: translated,
        pronunciation: pronunciation,
        detectedLanguage: detected,
      );
    } catch (e) {
      debugPrint('TranslationService fallback error: $e');
      return null;
    }
  }

  Future<BidirectionalTranslation> translateBidirectional(
    String input,
    String targetLangCode,
  ) async {
    final trimmed = input.trim();
    final targetInfo = LanguageInfo.fromCode(targetLangCode);
    final targetCode = targetInfo.code;

    // 1. Try natural AI translation via Gemini Edge Function first
    final ai = await _translateViaGeminiEdge(trimmed, targetCode, mode: 'auto');
    if (ai != null) return ai;

    // 2. Fallback to Google Translate
    final enResult = await _translateViaGoogleFallback(trimmed, from: 'auto', to: 'en');
    final detected = enResult?.detectedLanguage ?? 'en';
    final enText = enResult?.text ?? trimmed;

    final typedTargetLanguage =
        detected == targetCode || detected.startsWith('$targetCode-');

    if (typedTargetLanguage) {
      String pron = '';
      if (targetInfo.hasNonLatinScript) {
        final pronResult = await _translateViaGoogleFallback(enText, from: 'en', to: targetCode);
        pron = pronResult?.pronunciation ?? '';
      }
      if (pron.isEmpty) {
        pron = buildEnglishPronunciation(trimmed, targetCode);
      }
      return BidirectionalTranslation(
        targetText: trimmed,
        englishText: enText,
        pronunciation: pron,
      );
    }

    final englishSource = enText.isNotEmpty ? enText : trimmed;
    final sl = englishSource.toLowerCase() == trimmed.toLowerCase() ? 'en' : 'auto';
    final targetResult = await _translateViaGoogleFallback(englishSource, from: sl, to: targetCode);
    final finalTarget = targetResult?.text ?? trimmed;
    final finalPron = (targetResult?.pronunciation.isNotEmpty ?? false)
        ? targetResult!.pronunciation
        : buildEnglishPronunciation(finalTarget, targetCode);

    return BidirectionalTranslation(
      targetText: finalTarget,
      englishText: englishSource,
      pronunciation: finalPron,
    );
  }

  /// Generates an English-readable phonetic pronunciation guide for Latin-script languages.
  static String buildEnglishPronunciation(String text, String langCode) {
    final code = langCode.toLowerCase();
    final words = text.trim().split(RegExp(r'\s+'));
    if (words.isEmpty) return text;

    return words.map((raw) {
      final match = RegExp(r'^([^A-Za-zÀ-ÿ]*)([A-Za-zÀ-ÿ]+)([^A-Za-zÀ-ÿ]*)$').firstMatch(raw);
      if (match == null) return raw;
      final prefix = match.group(1)!;
      final word = match.group(2)!;
      final suffix = match.group(3)!;
      final lower = word.toLowerCase();

      String p;
      switch (code) {
        case 'de':
          p = _phoneticGerman(lower);
          break;
        case 'nl':
          p = _phoneticDutch(lower);
          break;
        case 'fr':
          p = _phoneticFrench(lower);
          break;
        case 'es':
          p = _phoneticSpanish(lower);
          break;
        case 'it':
          p = _phoneticItalian(lower);
          break;
        case 'pt':
          p = _phoneticPortuguese(lower);
          break;
        case 'id':
          p = _phoneticIndonesian(lower);
          break;
        default:
          p = lower;
      }

      if (word[0] == word[0].toUpperCase() && p.isNotEmpty) {
        p = p[0].toUpperCase() + p.substring(1);
      }
      return '$prefix$p$suffix';
    }).join(' ');
  }

  static String _phoneticGerman(String w) {
    var s = w;
    s = s.replaceAll('sch', 'sh');
    s = s.replaceAll('tsch', 'ch');
    s = s.replaceAll('ch', 'kh');
    s = s.replaceAll('ei', 'eye');
    s = s.replaceAll('ie', 'ee');
    s = s.replaceAll('eu', 'oy');
    s = s.replaceAll('äu', 'oy');
    s = s.replaceAll('ä', 'eh');
    s = s.replaceAll('ö', 'uh');
    s = s.replaceAll('ü', 'ue');
    s = s.replaceAll('ß', 'ss');
    s = s.replaceAll('qu', 'kv');
    s = s.replaceAll('w', 'v');
    s = s.replaceAll('j', 'y');
    s = s.replaceAll('z', 'ts');
    s = s.replaceAll(RegExp(r'^v'), 'f');
    s = s.replaceAll(RegExp(r'^sp'), 'shp');
    s = s.replaceAll(RegExp(r'^st'), 'sht');
    return s;
  }

  static String _phoneticDutch(String w) {
    var s = w;
    s = s.replaceAll('sch', 'skh');
    s = s.replaceAll('ch', 'kh');
    s = s.replaceAll('ij', 'eye');
    s = s.replaceAll('ei', 'eye');
    s = s.replaceAll('oe', 'oo');
    s = s.replaceAll('ui', 'ow');
    s = s.replaceAll('eu', 'uh');
    s = s.replaceAll('ie', 'ee');
    s = s.replaceAll('aa', 'ah');
    s = s.replaceAll('oo', 'oh');
    s = s.replaceAll('ee', 'ay');
    s = s.replaceAll('uu', 'ue');
    s = s.replaceAll('j', 'y');
    s = s.replaceAll(RegExp(r'^g'), 'kh');
    return s;
  }

  static String _phoneticFrench(String w) {
    var s = w;
    s = s.replaceAll('eau', 'oh');
    s = s.replaceAll('au', 'oh');
    s = s.replaceAll('ou', 'oo');
    s = s.replaceAll('oi', 'wah');
    s = s.replaceAll('ch', 'sh');
    s = s.replaceAll('gn', 'ny');
    s = s.replaceAll('qu', 'k');
    s = s.replaceAll('ç', 's');
    s = s.replaceAll('é', 'ay');
    s = s.replaceAll('è', 'eh');
    s = s.replaceAll('ê', 'eh');
    s = s.replaceAll('j', 'zh');
    if (s.length > 2 && RegExp(r'[stx]$').hasMatch(s)) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  static String _phoneticSpanish(String w) {
    var s = w;
    s = s.replaceAll('ll', 'y');
    s = s.replaceAll('ñ', 'ny');
    s = s.replaceAll('qu', 'k');
    s = s.replaceAll('j', 'h');
    s = s.replaceAll('ge', 'heh');
    s = s.replaceAll('gi', 'hee');
    s = s.replaceAll('á', 'ah');
    s = s.replaceAll('é', 'eh');
    s = s.replaceAll('í', 'ee');
    s = s.replaceAll('ó', 'oh');
    s = s.replaceAll('ú', 'oo');
    s = s.replaceAll(RegExp(r'^h'), '');
    return s;
  }

  static String _phoneticItalian(String w) {
    var s = w;
    s = s.replaceAll('gli', 'lyee');
    s = s.replaceAll('gn', 'ny');
    s = s.replaceAll('scie', 'sheh');
    s = s.replaceAll('sci', 'shee');
    s = s.replaceAll('sce', 'sheh');
    s = s.replaceAll('ch', 'k');
    s = s.replaceAll('gh', 'g');
    s = s.replaceAll('ci', 'chee');
    s = s.replaceAll('ce', 'cheh');
    s = s.replaceAll('gi', 'jee');
    s = s.replaceAll('ge', 'jeh');
    return s;
  }

  static String _phoneticPortuguese(String w) {
    var s = w;
    s = s.replaceAll('ão', 'owng');
    s = s.replaceAll('õe', 'oyng');
    s = s.replaceAll('lh', 'ly');
    s = s.replaceAll('nh', 'ny');
    s = s.replaceAll('ch', 'sh');
    s = s.replaceAll('qu', 'k');
    s = s.replaceAll('ç', 's');
    s = s.replaceAll('j', 'zh');
    return s;
  }

  static String _phoneticIndonesian(String w) {
    var s = w;
    s = s.replaceAll('sy', 'sh');
    s = s.replaceAll('ny', 'ny');
    s = s.replaceAll('c', 'ch');
    return s;
  }
}
