import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lexicor/main.dart';
import 'package:lexicor/models/language_info.dart';
import 'package:lexicor/models/models.dart';
import 'package:lexicor/services/audio_cache.dart';
import 'package:lexicor/services/pronunciation_scorer.dart';
import 'package:lexicor/services/translation_service.dart';
import 'package:lexicor/theme/app_theme.dart';

void main() {
  testWidgets('LexicorApp instantiates cleanly', (WidgetTester tester) async {
    expect(const LexicorApp(), isNotNull);
  });

  testWidgets('LoginScreen validates email and 8-char password on sign-up',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    // Switch to sign-up mode
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    // Invalid email rejected
    await tester.enterText(find.byType(TextField).first, 'not-an-email');
    await tester.enterText(find.byType(TextField).last, '12345678');
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('Please enter a valid email address.'), findsOneWidget);

    // Short password rejected on sign-up
    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.enterText(find.byType(TextField).last, 'short');
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(
      find.text('Password must be at least 8 characters long.'),
      findsOneWidget,
    );
  });

  test('Supported languages are sorted lexicographically and include Dutch', () {
    final names = LanguageInfo.supported.map((l) => l.name).toList();
    final sorted = [...names]..sort();
    expect(names, equals(sorted));
    expect(LanguageInfo.fromCode('nl').name, equals('Dutch'));
    expect(LanguageInfo.fromCode('ar').isRtl, isTrue);
    expect(LanguageInfo.fromCode('zh').hasNonLatinScript, isTrue);
    expect(LanguageInfo.fromCode('th').hasNonLatinScript, isTrue);
  });

  test('Sentence.fromJson extracts pronunciation subtitle from audio_url pron: prefix', () {
    final s = Sentence.fromJson({
      'id': '1',
      'island_id': '2',
      'original_text': '我是法兹莱',
      'translated_text': 'I am Fazlay',
      'audio_url': 'pron:Wǒ shì fǎ zī lái',
    });
    expect(s.targetText, equals('我是法兹莱'));
    expect(s.englishText, equals('I am Fazlay'));
    expect(s.phonetics, equals('Wǒ shì fǎ zī lái'));
  });

  test('UserProfile.effectiveCardsReviewedToday resets on previous days', () {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    final todayProfile = UserProfile(
      cardsReviewedToday: 12,
      lastStudyDate: now.toUtc().toIso8601String(),
    );
    expect(todayProfile.effectiveCardsReviewedToday, equals(12));

    final staleProfile = UserProfile(
      cardsReviewedToday: 18,
      lastStudyDate: yesterday.toUtc().toIso8601String(),
    );
    expect(staleProfile.effectiveCardsReviewedToday, equals(0));

    final freshProfile = UserProfile(cardsReviewedToday: 5, lastStudyDate: null);
    expect(freshProfile.effectiveCardsReviewedToday, equals(0));
  });

  test('PronunciationScorer scores exact, partial, empty, and unspaced scripts cleanly', () {
    final exact = PronunciationScorer.score(
      target: 'Guten Morgen!',
      spoken: 'guten morgen',
      langCode: 'de',
    );
    expect(exact.percent, equals(100));
    expect(exact.label, equals('Great!'));

    final partial = PronunciationScorer.score(
      target: 'My name is Khan',
      spoken: 'my name Khan',
      langCode: 'en',
    );
    expect(partial.percent, inInclusiveRange(60, 95));
    expect(partial.wordMatches.where((w) => w.matched).length, equals(3));

    final thai = PronunciationScorer.score(
      target: 'ฉันสบายดี',
      spoken: 'ฉัน สบายดี',
      langCode: 'th',
    );
    expect(thai.percent, equals(100));

    final empty = PronunciationScorer.score(
      target: 'Hello',
      spoken: '',
      langCode: 'en',
    );
    expect(empty.percent, equals(0));
  });

  test('AudioCache builds deterministic keys and caches/clears clips cleanly', () async {
    SharedPreferences.setMockInitialValues({});
    final cache = AudioCache();
    await cache.clear();

    final k1 = AudioCache.buildKey('th', 'สวัสดี');
    final k2 = AudioCache.buildKey('TH', '  สวัสดี  ');
    final k3 = AudioCache.buildKey('de', 'Hallo');
    expect(k1, equals(k2));
    expect(k1, isNot(equals(k3)));

    final sampleBytes = Uint8List.fromList([0x49, 0x44, 0x33, 0x03, 0x00]);
    final uri = await cache.putBytes(k1, sampleBytes);
    expect(uri.startsWith('data:audio/mpeg;base64,'), isTrue);

    final hit = await cache.getDataUri(k1);
    expect(hit, equals(uri));
    expect(await cache.getCachedCount(), equals(1));

    await cache.clear();
    expect(await cache.getCachedCount(), equals(0));
    expect(await cache.getDataUri(k1), isNull);
  });

  test('TranslationService builds English-readable pronunciation for Latin languages', () {
    expect(
      TranslationService.buildEnglishPronunciation('Guten Morgen', 'de'),
      isNotEmpty,
    );
    expect(
      TranslationService.buildEnglishPronunciation('Goedemorgen', 'nl'),
      isNotEmpty,
    );
    expect(
      TranslationService.buildEnglishPronunciation('Bonjour', 'fr'),
      isNotEmpty,
    );
  });

  test('AppTheme light and dark palettes build cleanly with cohesive surfaces', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();
    expect(light.brightness, equals(Brightness.light));
    expect(dark.brightness, equals(Brightness.dark));
    expect(light.scaffoldBackgroundColor, isNot(equals(light.colorScheme.surface)));
    expect(dark.scaffoldBackgroundColor, isNot(equals(dark.colorScheme.surface)));
  });
}
