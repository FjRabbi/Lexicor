import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

typedef Repository = SupabaseRepository;

class SupabaseRepository {
  final _client = Supabase.instance.client;

  Future<void> ensureUserRecordExists() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    
    final res = await _client.from('users').select('id').eq('id', user.id).maybeSingle();
    if (res == null) {
      await _client.from('users').insert({
        'id': user.id,
        'email': user.email ?? 'anonymous@lexicor.app',
        'native_language': 'en',
        'current_learning_language': 'es',
        'streak_count': 0
      });
    }
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Not logged in');
    
    await ensureUserRecordExists();
    
    final res = await _client.from('users').select().eq('id', userId).single();
    return res;
  }

  Future<List<Sentence>> getSentencesForReview(String targetLanguage) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    // Fetch all island IDs for the user
    final islandRes = await _client.from('language_islands').select('id').eq('user_id', userId);
    final islandIds = (islandRes as List).map((i) => i['id'] as String).toList();

    if (islandIds.isEmpty) return [];

    // Fetch sentences across ALL islands for this user (acting as a universal pool for UI testing)
    final data = await _client.from('sentences')
        .select()
        .inFilter('island_id', islandIds)
        .or('next_review_date.lte.${DateTime.now().toIso8601String()},next_review_date.is.null')
        .limit(30);
    
    final List<Sentence> sentences = (data as List<dynamic>).map((e) => Sentence.fromJson(e)).toList();
    sentences.shuffle();
    return sentences;
  }

  Future<List<Sentence>> getAllSentences([String targetLanguage = 'de']) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final islandRes = await _client.from('language_islands').select('id').eq('user_id', userId);
    final islandIds = (islandRes as List).map((i) => i['id'] as String).toList();

    if (islandIds.isEmpty) return [];

    final data = await _client.from('sentences')
        .select()
        .inFilter('island_id', islandIds)
        .order('created_at', ascending: false);
    return (data as List<dynamic>).map((e) => Sentence.fromJson(e)).toList();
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
    await _client.from('users').update({'current_learning_language': langCode}).eq('id', userId);
  }

  Future<LanguageIsland> getOrCreateDefaultIsland(String langCode) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Not logged in');

    final res = await _client.from('language_islands')
      .select()
      .eq('user_id', userId)
      .eq('target_language', langCode)
      .limit(1)
      .maybeSingle();
    
    if (res != null) {
      return LanguageIsland.fromJson(res);
    }

    final insertRes = await _client.from('language_islands').insert({
      'user_id': userId,
      'topic': 'General Vocabulary',
      'target_language': langCode,
    }).select().single();

    return LanguageIsland.fromJson(insertRes);
  }

  Future<Sentence> addSentence(String islandId, String original, String translated, String audioUrl) async {
    // Punctuation-agnostic deduplication
    final allSentences = await _client.from('sentences').select('id, original_text').eq('island_id', islandId);
    final normalizedOriginal = original.replaceAll(RegExp(r'[^\w\s]+'), '').toLowerCase().trim();
    
    for (var s in allSentences) {
      final normalizedExisting = (s['original_text'] as String).replaceAll(RegExp(r'[^\w\s]+'), '').toLowerCase().trim();
      if (normalizedExisting == normalizedOriginal) {
         throw Exception('DUPLICATE_SENTENCE');
      }
    }

    final res = await _client.from('sentences').insert({
      'island_id': islandId,
      'original_text': original.trim(),
      'translated_text': translated,
      'audio_url': audioUrl,
    }).select().single();

    return Sentence.fromJson(res);
  }

  Future<void> deleteSentence(String sentenceId) async {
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
