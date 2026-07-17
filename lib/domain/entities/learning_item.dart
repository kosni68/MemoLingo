import 'dart:convert';

import 'translation_result.dart';

enum LearningStatus { newItem, learning, review, mastered, archived }

extension LearningStatusLabel on LearningStatus {
  String get databaseValue => switch (this) {
    LearningStatus.newItem => 'new',
    LearningStatus.learning => 'learning',
    LearningStatus.review => 'review',
    LearningStatus.mastered => 'mastered',
    LearningStatus.archived => 'archived',
  };

  String get label => switch (this) {
    LearningStatus.newItem => 'Nouveau',
    LearningStatus.learning => 'En apprentissage',
    LearningStatus.review => 'À réviser',
    LearningStatus.mastered => 'Maîtrisé',
    LearningStatus.archived => 'Archivé',
  };

  static LearningStatus fromDatabase(String? value) {
    return LearningStatus.values.firstWhere(
      (status) => status.databaseValue == value,
      orElse: () => LearningStatus.newItem,
    );
  }
}

class LearningItem {
  const LearningItem({
    required this.id,
    required this.sourceText,
    required this.translation,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.createdAt,
    this.explanation,
    this.examples = const [],
    this.alternatives = const [],
    this.category,
    this.theme,
    this.difficulty = 1,
    this.lastReviewedAt,
    this.nextReviewAt,
    this.reviewCount = 0,
    this.correctCount = 0,
    this.incorrectCount = 0,
    this.mastery = 0,
    this.reviewPriority = 0,
    this.status = LearningStatus.newItem,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.lapseCount = 0,
  });

  final String id;
  final String sourceText;
  final String translation;
  final String sourceLanguage;
  final String targetLanguage;
  final String? explanation;
  final List<TranslationExample> examples;
  final List<String> alternatives;
  final String? category;
  final String? theme;
  final int difficulty;
  final DateTime createdAt;
  final DateTime? lastReviewedAt;
  final DateTime? nextReviewAt;
  final int reviewCount;
  final int correctCount;
  final int incorrectCount;
  final double mastery;
  final double reviewPriority;
  final LearningStatus status;
  final double easeFactor;
  final int intervalDays;
  final int lapseCount;

  double get successRate => reviewCount == 0 ? 0 : correctCount / reviewCount;

  bool isDue(DateTime now) =>
      status != LearningStatus.archived &&
      (nextReviewAt == null || !nextReviewAt!.isAfter(now));

  LearningItem copyWith({
    DateTime? lastReviewedAt,
    DateTime? nextReviewAt,
    int? reviewCount,
    int? correctCount,
    int? incorrectCount,
    double? mastery,
    double? reviewPriority,
    LearningStatus? status,
    double? easeFactor,
    int? intervalDays,
    int? lapseCount,
  }) => LearningItem(
    id: id,
    sourceText: sourceText,
    translation: translation,
    sourceLanguage: sourceLanguage,
    targetLanguage: targetLanguage,
    explanation: explanation,
    examples: examples,
    alternatives: alternatives,
    category: category,
    theme: theme,
    difficulty: difficulty,
    createdAt: createdAt,
    lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
    nextReviewAt: nextReviewAt ?? this.nextReviewAt,
    reviewCount: reviewCount ?? this.reviewCount,
    correctCount: correctCount ?? this.correctCount,
    incorrectCount: incorrectCount ?? this.incorrectCount,
    mastery: mastery ?? this.mastery,
    reviewPriority: reviewPriority ?? this.reviewPriority,
    status: status ?? this.status,
    easeFactor: easeFactor ?? this.easeFactor,
    intervalDays: intervalDays ?? this.intervalDays,
    lapseCount: lapseCount ?? this.lapseCount,
  );

  Map<String, Object?> toDatabase() => {
    'id': id,
    'source_text': sourceText,
    'translation': translation,
    'source_language': sourceLanguage,
    'target_language': targetLanguage,
    'explanation': explanation,
    'examples_json': jsonEncode(
      examples.map((entry) => entry.toJson()).toList(),
    ),
    'alternatives_json': jsonEncode(alternatives),
    'category': category,
    'theme': theme,
    'difficulty': difficulty,
    'created_at': createdAt.toUtc().toIso8601String(),
    'last_reviewed_at': lastReviewedAt?.toUtc().toIso8601String(),
    'next_review_at': nextReviewAt?.toUtc().toIso8601String(),
    'review_count': reviewCount,
    'correct_count': correctCount,
    'incorrect_count': incorrectCount,
    'mastery': mastery,
    'review_priority': reviewPriority,
    'status': status.databaseValue,
    'ease_factor': easeFactor,
    'interval_days': intervalDays,
    'lapse_count': lapseCount,
  };

  Map<String, dynamic> toJson() => {
    ...toDatabase(),
    'examples': examples.map((entry) => entry.toJson()).toList(),
    'alternatives': alternatives,
  }..removeWhere((key, _) => key.endsWith('_json'));

  factory LearningItem.fromDatabase(Map<String, Object?> map) {
    List<dynamic> decodeList(String key) {
      final value = map[key] as String?;
      return value == null || value.isEmpty
          ? const []
          : jsonDecode(value) as List<dynamic>;
    }

    return LearningItem(
      id: map['id']! as String,
      sourceText: map['source_text']! as String,
      translation: map['translation']! as String,
      sourceLanguage: map['source_language']! as String,
      targetLanguage: map['target_language']! as String,
      explanation: map['explanation'] as String?,
      examples: decodeList('examples_json')
          .whereType<Map>()
          .map(
            (entry) =>
                TranslationExample.fromJson(Map<String, dynamic>.from(entry)),
          )
          .toList(),
      alternatives: decodeList(
        'alternatives_json',
      ).map((entry) => entry.toString()).toList(),
      category: map['category'] as String?,
      theme: map['theme'] as String?,
      difficulty: (map['difficulty'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.parse(map['created_at']! as String).toLocal(),
      lastReviewedAt: map['last_reviewed_at'] == null
          ? null
          : DateTime.parse(map['last_reviewed_at']! as String).toLocal(),
      nextReviewAt: map['next_review_at'] == null
          ? null
          : DateTime.parse(map['next_review_at']! as String).toLocal(),
      reviewCount: (map['review_count'] as num?)?.toInt() ?? 0,
      correctCount: (map['correct_count'] as num?)?.toInt() ?? 0,
      incorrectCount: (map['incorrect_count'] as num?)?.toInt() ?? 0,
      mastery: (map['mastery'] as num?)?.toDouble() ?? 0,
      reviewPriority: (map['review_priority'] as num?)?.toDouble() ?? 0,
      status: LearningStatusLabel.fromDatabase(map['status'] as String?),
      easeFactor: (map['ease_factor'] as num?)?.toDouble() ?? 2.5,
      intervalDays: (map['interval_days'] as num?)?.toInt() ?? 0,
      lapseCount: (map['lapse_count'] as num?)?.toInt() ?? 0,
    );
  }
}
