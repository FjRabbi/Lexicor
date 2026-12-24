class LanguageIsland {
  final String id;
  final String userId;
  final String topic;
  final String targetLanguage;

  LanguageIsland({required this.id, required this.userId, required this.topic, required this.targetLanguage});

  factory LanguageIsland.fromJson(Map<String, dynamic> json) {
    return LanguageIsland(
      id: json['id'],
      userId: json['user_id'],
      topic: json['topic'],
      targetLanguage: json['target_language'],
    );
  }
}

class Sentence {
  final String id;
  final String islandId;
  final String originalText;
  final String translatedText;
  final String phonetics;
  
  // SM-2 fields
  final int repetitions;
  final int intervalDays;
  final double easeFactor;
  final DateTime? nextReviewDate;

  // Getters for design compatibility
  String get targetText => originalText;
  String get englishText => translatedText;
  String get topic => 'General';

  Sentence({
    required this.id,
    required this.islandId,
    required this.originalText,
    required this.translatedText,
    required this.phonetics,
    this.repetitions = 0,
    this.intervalDays = 0,
    this.easeFactor = 2.5,
    this.nextReviewDate,
  });

  factory Sentence.fromJson(Map<String, dynamic> json) {
    String extractedPhonetics = (json['phonetics'] as String?)?.trim() ?? '';
    if (extractedPhonetics.isEmpty) {
      final audioUrl = (json['audio_url'] as String?)?.trim() ?? '';
      if (audioUrl.startsWith('pron:')) {
        extractedPhonetics = audioUrl.substring(5).trim();
      }
    }
    return Sentence(
      id: json['id'] ?? '',
      islandId: json['island_id'] ?? '',
      originalText: json['original_text'] ?? '',
      translatedText: json['translated_text'] ?? '',
      phonetics: extractedPhonetics,
      repetitions: json['repetitions'] ?? 0,
      intervalDays: json['interval_days'] ?? 0,
      easeFactor: (json['ease_factor'] ?? 2.5).toDouble(),
      nextReviewDate: json['next_review_date'] != null
          ? DateTime.parse(json['next_review_date'])
          : null,
    );
  }
}

class UserProfile {
  final String id;
  final String email;
  final String nativeLanguage;
  final String currentLearningLanguage;
  final int streakCount;
  final int dailyGoal;
  final int cardsReviewedToday;
  final String? lastStudyDate;

  String get displayName => email.split('@').first;
  int get streakDays => streakCount;

  /// Returns today's review count, or 0 if [lastStudyDate] was on a previous day.
  int get effectiveCardsReviewedToday {
    if (lastStudyDate == null) return 0;
    final parsed = DateTime.tryParse(lastStudyDate!)?.toLocal();
    if (parsed == null) return 0;
    final now = DateTime.now();
    final isToday = parsed.year == now.year &&
        parsed.month == now.month &&
        parsed.day == now.day;
    return isToday ? cardsReviewedToday : 0;
  }

  UserProfile({
    this.id = '',
    this.email = 'anonymous@lexicor.app',
    this.nativeLanguage = 'en',
    this.currentLearningLanguage = 'de',
    this.streakCount = 0,
    this.dailyGoal = 20,
    this.cardsReviewedToday = 0,
    this.lastStudyDate,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] ?? '',
      email: json['email'] ?? 'anonymous@lexicor.app',
      nativeLanguage: json['native_language'] ?? 'en',
      currentLearningLanguage: json['current_learning_language'] ?? 'de',
      streakCount: json['streak_count'] ?? 0,
      dailyGoal: json['daily_goal'] ?? 20,
      cardsReviewedToday: json['cards_reviewed_today'] ?? 0,
      lastStudyDate: json['last_study_date'],
    );
  }
}

class Document {
  final String id;
  final String userId;
  final String title;
  final String originalContent;
  final String translatedContent;
  final String targetLanguage;
  final String documentType;
  final DateTime createdAt;

  Document({
    required this.id,
    required this.userId,
    required this.title,
    required this.originalContent,
    required this.translatedContent,
    required this.targetLanguage,
    required this.documentType,
    required this.createdAt,
  });

  factory Document.fromJson(Map<String, dynamic> json) {
    return Document(
      id: json['id'],
      userId: json['user_id'],
      title: json['title'] ?? '',
      originalContent: json['original_content'] ?? '',
      translatedContent: json['translated_content'] ?? '',
      targetLanguage: json['target_language'] ?? '',
      documentType: json['document_type'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
