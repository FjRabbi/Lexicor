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

  Sentence({
    required this.id,
    required this.islandId,
    required this.originalText,
    required this.translatedText,
    required this.phonetics,
    this.repetitions = 0,
    this.intervalDays = 0,
    this.easeFactor = 2.5,
  });

  factory Sentence.fromJson(Map<String, dynamic> json) {
    return Sentence(
      id: json['id'],
      islandId: json['island_id'] ?? '',
      originalText: json['original_text'] ?? '',
      translatedText: json['translated_text'] ?? '',
      phonetics: json['phonetics'] ?? '',
      repetitions: json['repetitions'] ?? 0,
      intervalDays: json['interval_days'] ?? 0,
      easeFactor: (json['ease_factor'] ?? 2.5).toDouble(),
    );
  }
}
