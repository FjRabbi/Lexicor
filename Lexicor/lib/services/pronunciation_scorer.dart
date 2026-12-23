class WordMatch {
  final String word;
  final bool matched;

  const WordMatch({required this.word, required this.matched});
}

class PronunciationScore {
  final int percent;
  final String label;
  final String spoken;
  final List<WordMatch> wordMatches;

  const PronunciationScore({
    required this.percent,
    required this.label,
    required this.spoken,
    required this.wordMatches,
  });
}

/// Pure on-device pronunciation comparison helper (zero API cost or storage).
class PronunciationScorer {
  static const Set<String> _unspacedLanguages = {'zh', 'ja', 'th'};

  static String normalize(String text, {bool stripSpaces = false}) {
    var cleaned = text
        .replaceAll(RegExp(r'[\p{P}\p{S}]+', unicode: true), ' ')
        .toLowerCase()
        .trim();
    if (stripSpaces) {
      return cleaned.replaceAll(RegExp(r'\s+'), '');
    }
    return cleaned.replaceAll(RegExp(r'\s+'), ' ');
  }

  static PronunciationScore score({
    required String target,
    required String spoken,
    required String langCode,
  }) {
    final code = langCode.toLowerCase().split(RegExp(r'[-_]')).first;
    final unspaced = _unspacedLanguages.contains(code);

    final normTarget = normalize(target, stripSpaces: unspaced);
    final normSpoken = normalize(spoken, stripSpaces: unspaced);

    if (normTarget.isEmpty || normSpoken.isEmpty) {
      return PronunciationScore(
        percent: 0,
        label: 'Try again',
        spoken: spoken.trim(),
        wordMatches: const [],
      );
    }

    if (normTarget == normSpoken) {
      final words = unspaced
          ? const <WordMatch>[]
          : normTarget.split(' ').map((w) => WordMatch(word: w, matched: true)).toList();
      return PronunciationScore(
        percent: 100,
        label: 'Great!',
        spoken: spoken.trim(),
        wordMatches: words,
      );
    }

    final charSim = _levenshteinSimilarity(normTarget, normSpoken);
    int pct;
    List<WordMatch> matches = const [];

    if (unspaced) {
      pct = (charSim * 100).round().clamp(0, 100);
    } else {
      final targetWords = normTarget.split(' ');
      final spokenSet = normSpoken.split(' ').toSet();
      int hitCount = 0;
      matches = targetWords.map((w) {
        final hit = spokenSet.contains(w);
        if (hit) hitCount++;
        return WordMatch(word: w, matched: hit);
      }).toList();
      final wordSim = hitCount / targetWords.length;
      pct = (((wordSim * 0.6) + (charSim * 0.4)) * 100).round().clamp(0, 100);
    }

    final label = pct >= 85
        ? 'Great!'
        : (pct >= 60 ? 'Close' : 'Try again');

    return PronunciationScore(
      percent: pct,
      label: label,
      spoken: spoken.trim(),
      wordMatches: matches,
    );
  }

  static double _levenshteinSimilarity(String a, String b) {
    final maxLen = a.length > b.length ? a.length : b.length;
    if (maxLen == 0) return 1.0;
    final dist = _levenshtein(a, b);
    return 1.0 - (dist / maxLen);
  }

  static int _levenshtein(String a, String b) {
    final aRunes = a.runes.toList();
    final bRunes = b.runes.toList();
    final m = aRunes.length;
    final n = bRunes.length;
    if (m == 0) return n;
    if (n == 0) return m;

    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = aRunes[i - 1] == bRunes[j - 1] ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        curr[j] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
