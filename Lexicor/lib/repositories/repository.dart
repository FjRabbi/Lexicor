import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../models/language_info.dart';
import '../services/translation_service.dart';

typedef Repository = SupabaseRepository;

class SupabaseRepository {
  final _client = Supabase.instance.client;
  final _translator = TranslationService();

  /// Per-language lock so concurrent sync calls never insert duplicate sentences.
  static final Map<String, Future<void>> _inFlightSyncs = {};

  Future<void> ensureUserRecordExists() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    final res = await _client.from('users').select('id').eq('id', user.id).maybeSingle();
    if (res == null) {
      try {
        await _client.from('users').upsert(
          {
            'id': user.id,
            'email': user.email ?? 'anonymous@lexicor.app',
            'native_language': 'en',
            'current_learning_language': 'es',
            'streak_count': 0,
          },
          onConflict: 'id',
          ignoreDuplicates: true,
        );
      } on PostgrestException catch (e) {
        if (e.code != '23505') rethrow;
      }
    }
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Not logged in');
    
    await ensureUserRecordExists();
    
    final res = await _client.from('users').select().eq('id', userId).single();
    return res;
  }

  Future<void> _syncUniversalLibrary(String targetLanguage) {
    final targetLang = LanguageInfo.fromCode(targetLanguage).code;
    final existing = _inFlightSyncs[targetLang];
    if (existing != null) return existing;

    final future = _runSyncUniversalLibrary(targetLang).whenComplete(() {
      _inFlightSyncs.remove(targetLang);
    });
    _inFlightSyncs[targetLang] = future;
    return future;
  }

  Future<void> _runSyncUniversalLibrary(String targetLang) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    // 1. Get ALL sentences across ALL islands to build universal concept dictionary
    final islandRes = await _client.from('language_islands').select('id').eq('user_id', userId);
    final allIslandIds = (islandRes as List).map((i) => i['id'] as String).toList();
    if (allIslandIds.isEmpty) return;

    final allSentencesData = await _client
        .from('sentences')
        .select('translated_text')
        .inFilter('island_id', allIslandIds);

    // Map normalized English concept -> canonical English string (prevents punctuation/case dupes)
    final Map<String, String> universalConcepts = {};
    for (var row in allSentencesData) {
      final txt = (row['translated_text'] as String?)?.trim() ?? '';
      final norm = _normalizeForDedup(txt);
      if (norm.isNotEmpty) {
        universalConcepts.putIfAbsent(norm, () => txt);
      }
    }

    // 2. Get target island
    final targetIsland = await getOrCreateDefaultIsland(targetLang);

    // 3. Get sentences in target island (dedupe existing, heal untranslated & backfill pronunciation)
    final targetSentencesData = await _client
        .from('sentences')
        .select('id, original_text, translated_text, audio_url')
        .eq('island_id', targetIsland.id)
        .order('created_at', ascending: true);

    final Set<String> targetNormalizedConcepts = {};
    final List<Future<void>> maintenanceFutures = [];

    for (var row in targetSentencesData) {
      final rowId = row['id'] as String;
      final orig = (row['original_text'] as String?)?.trim() ?? '';
      final trans = (row['translated_text'] as String?)?.trim() ?? '';
      final audioUrl = (row['audio_url'] as String?)?.trim() ?? '';
      final normTrans = _normalizeForDedup(trans);

      // Remove any duplicate rows that may already exist in this island
      if (normTrans.isNotEmpty && targetNormalizedConcepts.contains(normTrans)) {
        maintenanceFutures.add(_client.from('sentences').delete().eq('id', rowId));
        continue;
      }
      if (normTrans.isNotEmpty) {
        targetNormalizedConcepts.add(normTrans);
      }

      final needsTranslationHeal =
          targetLang != 'en' && orig.isNotEmpty && trans.isNotEmpty && orig.toLowerCase() == trans.toLowerCase();
      final needsPronBackfill =
          targetLang != 'en' && !audioUrl.startsWith('pron:') && trans.isNotEmpty;

      if (needsTranslationHeal || needsPronBackfill) {
        maintenanceFutures.add(() async {
          final res = await _translator.translate(trans, from: 'en', to: targetLang);
          if (res == null) return;
          final updates = <String, dynamic>{};
          if (needsTranslationHeal && res.text.toLowerCase() != orig.toLowerCase()) {
            updates['original_text'] = res.text;
          }
          if (res.pronunciation.isNotEmpty) {
            updates['audio_url'] = 'pron:${res.pronunciation}';
          }
          if (updates.isNotEmpty) {
            await _client.from('sentences').update(updates).eq('id', rowId);
          }
        }());
      }
    }

    // 4. Find missing concepts by normalized key
    final missingEntries = universalConcepts.entries
        .where((e) => !targetNormalizedConcepts.contains(e.key))
        .toList();

    // 5. Translate and insert missing concepts with pronunciation
    final insertFutures = missingEntries.map((entry) async {
      final concept = entry.value;
      final res = await _translator.translate(concept, from: 'en', to: targetLang);
      if (res != null) {
        await _client.from('sentences').insert({
          'island_id': targetIsland.id,
          'original_text': res.text,
          'translated_text': concept,
          'audio_url': res.pronunciation.isNotEmpty ? 'pron:${res.pronunciation}' : '',
        });
      }
    });

    await Future.wait([...maintenanceFutures, ...insertFutures]);
  }

  /// Smart bidirectional capture: translates input in either English or [targetLanguage],
  /// extracts pronunciation subtitle for non-Latin scripts, and saves to Supabase.
  Future<Sentence> addSmartSentence(String rawInput, String targetLanguage) async {
    final targetInfo = LanguageInfo.fromCode(targetLanguage);
    final island = await getOrCreateDefaultIsland(targetInfo.code);
    final bi = await _translator.translateBidirectional(rawInput, targetInfo.code);
    final pronTag = bi.pronunciation.isNotEmpty ? 'pron:${bi.pronunciation}' : '';
    return addSentence(island.id, bi.targetText, bi.englishText, pronTag);
  }

  Future<List<Sentence>> getSentencesForReview(String targetLanguage) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    await _syncUniversalLibrary(targetLanguage);
    
    final targetIsland = await getOrCreateDefaultIsland(targetLanguage);
    final data = await _client.from('sentences')
        .select()
        .eq('island_id', targetIsland.id)
        .order('created_at', ascending: false);
        
    final now = DateTime.now();
    final sentences = (data as List<dynamic>).map((e) => Sentence.fromJson(e)).toList();
    
    // Filter sentences due for review
    final dueSentences = sentences.where((s) => s.nextReviewDate == null || s.nextReviewDate!.isBefore(now)).toList();
    
    // Shuffle the queue for active recall variability
    dueSentences.shuffle();
    return dueSentences;
  }

  /// Fast initial fetch of existing sentences in [targetLanguage] without waiting for sync.
  Future<List<Sentence>> getFastSentences(String targetLanguage) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final targetIsland = await getOrCreateDefaultIsland(targetLanguage);
    final data = await _client
        .from('sentences')
        .select()
        .eq('island_id', targetIsland.id)
        .order('created_at', ascending: false);

    return (data as List<dynamic>).map((e) => Sentence.fromJson(e)).toList();
  }

  Future<List<Sentence>> getAllSentences([String targetLanguage = 'de']) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    await _syncUniversalLibrary(targetLanguage);
    return getFastSentences(targetLanguage);
  }

  // Applies SM-2 Spaced Repetition Algorithm and logs daily progress
  Future<void> logReview(String sentenceId, bool isEasy, int currentRepetitions, double currentEase, int currentInterval) async {
    await ensureUserRecordExists();
    
    // 1. Update Daily Goal & Streak
    final user = _client.auth.currentUser;
    final profile = await _client.from('users').select().eq('id', user!.id).single();
    
    final lastStudy = profile['last_study_date'] != null ? DateTime.parse(profile['last_study_date']) : null;
    final today = DateTime.now();
    bool isNewDay = lastStudy == null || lastStudy.year != today.year || lastStudy.month != today.month || lastStudy.day != today.day;
    
    int streak = profile['streak_count'] ?? 0;
    int reviewedToday = profile['cards_reviewed_today'] ?? 0;
    
    if (isNewDay) {
      final yesterday = today.subtract(const Duration(days: 1));
      if (lastStudy != null && lastStudy.year == yesterday.year && lastStudy.month == yesterday.month && lastStudy.day == yesterday.day) {
        streak += 1;
      } else {
        streak = 1;
      }
      reviewedToday = 1; // Reset for new day
    } else {
      reviewedToday += 1; // Increment for today
    }

    await _client.from('users').update({
      'streak_count': streak,
      'last_study_date': today.toIso8601String(),
      'cards_reviewed_today': reviewedToday,
    }).eq('id', user.id);

    // 2. Calculate SM-2 for the Sentence
    int quality = isEasy ? 5 : 2; // 5 = Perfect response, 2 = Incorrect response where correct was easy to recall
    int nextRepetitions = currentRepetitions;
    double nextEase = currentEase;
    int nextInterval = currentInterval;

    if (quality >= 3) {
      if (currentRepetitions == 0) {
        nextInterval = 1;
      } else if (currentRepetitions == 1) {
        nextInterval = 6;
      } else {
        nextInterval = (currentInterval * currentEase).round();
      }
      nextRepetitions++;
    } else {
      nextRepetitions = 0;
      nextInterval = 1;
    }

    nextEase = currentEase + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
    if (nextEase < 1.3) nextEase = 1.3;

    final nextReviewDate = today.add(Duration(days: nextInterval));

    await _client.from('sentences').update({
      'repetitions': nextRepetitions,
      'ease_factor': nextEase,
      'interval_days': nextInterval,
      'next_review_date': nextReviewDate.toIso8601String(),
    }).eq('id', sentenceId);
  }

  // Deprecated, mapped to avoid breaking existing calls
  Future<void> updateStreak() async {
    // Handled in logReview now
  }

  Future<void> updateLearningLanguage(String langCode) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    await _client.from('users').update({'current_learning_language': langCode.toLowerCase()}).eq('id', userId);
  }

  Future<void> updateDailyGoal(int newGoal) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    await _client.from('users').update({'daily_goal': newGoal}).eq('id', userId);
  }

  Future<Map<String, dynamic>> getDashboardStats(String langCode) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return {'totalReviews': 0, 'recoveryRate': 0.0};
    final normalized = langCode.toLowerCase();
    
    // We get all islands for the language (case-insensitive to avoid split islands)
    final islands = await _client.from('language_islands').select('id').eq('user_id', userId).ilike('target_language', normalized);
    final islandIds = (islands as List).map((e) => e['id']).toList();
    if (islandIds.isEmpty) return {'totalReviews': 0, 'recoveryRate': 0.0};
    
    final sentences = await _client.from('sentences').select('repetitions, ease_factor').inFilter('island_id', islandIds);
    int totalReviews = 0;
    double totalEase = 0.0;
    int reviewedCards = 0;
    
    for (var row in (sentences as List)) {
      final rep = row['repetitions'] as int? ?? 0;
      final ease = (row['ease_factor'] as num?)?.toDouble() ?? 2.5;
      totalReviews += rep;
      if (rep > 0) {
        reviewedCards++;
        totalEase += ease;
      }
    }
    
    double recoveryRate = reviewedCards > 0 ? (totalEase / reviewedCards) / 2.5 * 100 : 0.0;
    
    return {
      'totalReviews': totalReviews,
      'recoveryRate': recoveryRate.clamp(0.0, 100.0),
    };
  }

  Future<LanguageIsland> getOrCreateDefaultIsland(String langCode) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Not logged in');
    final normalized = langCode.toLowerCase();

    final res = await _client.from('language_islands')
      .select()
      .eq('user_id', userId)
      .ilike('target_language', normalized)
      .limit(1)
      .maybeSingle();
    
    if (res != null) {
      return LanguageIsland.fromJson(res);
    }

    final insertRes = await _client.from('language_islands').insert({
      'user_id': userId,
      'topic': 'General Vocabulary',
      'target_language': normalized,
    }).select().single();

    return LanguageIsland.fromJson(insertRes);
  }

  String _normalizeForDedup(String text) {
    // Strip only punctuation & symbols (Unicode-safe so Arabic, Mandarin, Japanese, etc. are preserved!)
    return text
        .replaceAll(RegExp(r'[\p{P}\p{S}]+', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase()
        .trim();
  }

  Future<Sentence> addSentence(String islandId, String original, String translated, String audioUrl) async {
    // Unicode-safe, punctuation-agnostic deduplication across BOTH original and English text
    final allSentences = await _client
        .from('sentences')
        .select('id, original_text, translated_text')
        .eq('island_id', islandId);
    final normalizedOriginal = _normalizeForDedup(original);
    final normalizedTranslated = _normalizeForDedup(translated);

    for (var s in allSentences) {
      final existingOrig = _normalizeForDedup((s['original_text'] as String?) ?? '');
      final existingTrans = _normalizeForDedup((s['translated_text'] as String?) ?? '');
      if ((normalizedOriginal.isNotEmpty && existingOrig == normalizedOriginal) ||
          (normalizedTranslated.isNotEmpty && existingTrans == normalizedTranslated)) {
        throw Exception('DUPLICATE_SENTENCE');
      }
    }

    final res = await _client.from('sentences').insert({
      'island_id': islandId,
      'original_text': original.trim(),
      'translated_text': translated.trim(),
      'audio_url': audioUrl,
    }).select().single();

    return Sentence.fromJson(res);
  }

  Future<void> updateSentence(String sentenceId, String newOriginal, String newTranslated) async {
    await _client.from('sentences').update({
      'original_text': newOriginal.trim(),
      'translated_text': newTranslated.trim(),
    }).eq('id', sentenceId);
  }

  Future<void> deleteSentence(String sentenceId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      await _client.from('sentences').delete().eq('id', sentenceId);
      return;
    }

    // Look up the English concept so deleting removes it across all languages
    // (prevents _syncUniversalLibrary from resurrecting it when switching languages)
    final row = await _client.from('sentences').select('translated_text').eq('id', sentenceId).maybeSingle();
    final concept = (row?['translated_text'] as String?)?.trim();

    if (concept != null && concept.isNotEmpty) {
      final islandRes = await _client.from('language_islands').select('id').eq('user_id', userId);
      final allIslandIds = (islandRes as List).map((i) => i['id'] as String).toList();
      if (allIslandIds.isNotEmpty) {
        await _client
            .from('sentences')
            .delete()
            .inFilter('island_id', allIslandIds)
            .eq('translated_text', concept);
        return;
      }
    }

    await _client.from('sentences').delete().eq('id', sentenceId);
  }

  Future<List<Document>> getDocuments(String targetLanguage, {String query = ''}) async {
    await ensureUserRecordExists();
    final userId = _client.auth.currentUser!.id;
    var q = _client
        .from('documents')
        .select()
        .eq('user_id', userId)
        .eq('target_language', targetLanguage);
        
    if (query.isNotEmpty) {
      q = q.ilike('title', '%$query%');
    }
    
    final res = await q.order('created_at', ascending: false);
    return (res as List).map((json) => Document.fromJson(json)).toList();
  }

  Future<Document> addDocument({
    required String title,
    required String originalContent,
    required String translatedContent,
    required String targetLanguage,
    required String documentType,
  }) async {
    await ensureUserRecordExists();
    final userId = _client.auth.currentUser!.id;
    final res = await _client.from('documents').insert({
      'user_id': userId,
      'title': title,
      'original_content': originalContent,
      'translated_content': translatedContent,
      'target_language': targetLanguage,
      'document_type': documentType,
    }).select().single();
    
    return Document.fromJson(res);
  }

}
