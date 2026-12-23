import 'package:flutter_test/flutter_test.dart';
import 'package:lexicor/main.dart';
import 'package:lexicor/models/language_info.dart';
import 'package:lexicor/models/models.dart';
import 'package:lexicor/services/pronunciation_scorer.dart';

void main() {
  testWidgets('LexicorApp instantiates cleanly', (WidgetTester tester) async {
    expect(const LexicorApp(), isNotNull);
  });

  test('Supported languages are sorted lexicographically and include Dutch', () {
    final names = LanguageInfo.supported.map((l) => l.name).toList();
    final sorted = [...names]..sort();
    expect(names, equals(sorted));
    expect(LanguageInfo.fromCode('nl').name, equals('Dutch'));
    expect(LanguageInfo.fromCode('ar').isRtl, isTrue);
    expect(LanguageInfo.fromCode('zh').hasNonLatinScript, isTrue);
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

  test('PronunciationScorer scores exact, partial, and unspaced scripts cleanly', () {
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
  });
}
