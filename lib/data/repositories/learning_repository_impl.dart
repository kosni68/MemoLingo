import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/learning_item.dart';
import '../../domain/entities/review_outcome.dart';
import '../../domain/entities/translation_result.dart';
import '../../domain/repositories/learning_repository.dart';
import '../database/app_database.dart';

class LearningRepositoryImpl implements LearningRepository {
  LearningRepositoryImpl(this._database, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final AppDatabase _database;
  final Uuid _uuid;

  @override
  Future<LearningItem> saveTranslation({
    required TranslationResult result,
    required String sourceLanguage,
    required String targetLanguage,
    String? theme,
  }) async {
    final item = LearningItem(
      id: _uuid.v4(),
      sourceText: result.original,
      translation: result.translation,
      sourceLanguage: result.detectedLanguage ?? sourceLanguage,
      targetLanguage: targetLanguage,
      explanation: result.explanation,
      examples: result.examples,
      alternatives: result.alternatives,
      theme: theme,
      difficulty: result.difficulty,
      createdAt: DateTime.now(),
    );
    final inserted = await _database.database.insert(
      'learning_items',
      item.toDatabase(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    if (inserted != 0) return item;

    final duplicate = await _database.database.query(
      'learning_items',
      where:
          'source_text = ? AND translation = ? AND source_language = ? AND target_language = ?',
      whereArgs: [
        item.sourceText,
        item.translation,
        item.sourceLanguage,
        item.targetLanguage,
      ],
      limit: 1,
    );
    return LearningItem.fromDatabase(duplicate.single);
  }

  @override
  Future<List<LearningItem>> getItems({String query = ''}) async {
    final normalized = query.trim();
    final rows = await _database.database.query(
      'learning_items',
      where: normalized.isEmpty
          ? 'status != ?'
          : 'status != ? AND (source_text LIKE ? OR translation LIKE ? OR theme LIKE ?)',
      whereArgs: normalized.isEmpty
          ? ['archived']
          : ['archived', '%$normalized%', '%$normalized%', '%$normalized%'],
      orderBy: 'created_at DESC',
    );
    return rows.map(LearningItem.fromDatabase).toList();
  }

  @override
  Future<List<LearningItem>> getDueItems({int limit = 20}) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await _database.database.query(
      'learning_items',
      where:
          "status != 'archived' AND (next_review_at IS NULL OR next_review_at <= ?)",
      whereArgs: [now],
      orderBy:
          'CASE status WHEN \'review\' THEN 0 WHEN \'learning\' THEN 1 ELSE 2 END, review_priority DESC, created_at ASC',
      limit: limit,
    );
    return rows.map(LearningItem.fromDatabase).toList();
  }

  @override
  Future<List<LearningItem>> getRecentItems({int limit = 5}) async {
    final rows = await _database.database.query(
      'learning_items',
      where: "status != 'archived'",
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(LearningItem.fromDatabase).toList();
  }

  @override
  Future<void> recordReview(LearningItem item, ReviewOutcome outcome) async {
    final correct = outcome.rating.isCorrect;
    final nextStatus = outcome.mastery >= 0.85 && outcome.intervalDays >= 21
        ? LearningStatus.mastered
        : correct
        ? LearningStatus.learning
        : LearningStatus.review;
    final sessionId = _uuid.v4();
    await _database.database.transaction((txn) async {
      await txn.update(
        'learning_items',
        {
          'last_reviewed_at': outcome.reviewedAt.toUtc().toIso8601String(),
          'next_review_at': outcome.nextReviewAt.toUtc().toIso8601String(),
          'review_count': item.reviewCount + 1,
          'correct_count': item.correctCount + (correct ? 1 : 0),
          'incorrect_count': item.incorrectCount + (correct ? 0 : 1),
          'mastery': outcome.mastery,
          'review_priority': outcome.priority,
          'status': nextStatus.databaseValue,
          'ease_factor': outcome.easeFactor,
          'interval_days': outcome.intervalDays,
          'lapse_count': item.lapseCount + (correct ? 0 : 1),
        },
        where: 'id = ?',
        whereArgs: [item.id],
      );
      await txn.insert('learning_sessions', {
        'id': sessionId,
        'started_at': outcome.reviewedAt.toUtc().toIso8601String(),
        'duration_seconds': (outcome.responseTimeMs / 1000).ceil().clamp(
          1,
          86400,
        ),
        'exercise_type': 'flashcard',
        'studied_language': item.targetLanguage,
        'question_count': 1,
        'correct_answers': correct ? 1 : 0,
        'incorrect_answers': correct ? 0 : 1,
        'score': correct ? 1.0 : 0.0,
        'item_ids_json': jsonEncode([item.id]),
      });
      await txn.insert('user_answers', {
        'id': _uuid.v4(),
        'session_id': sessionId,
        'learning_item_id': item.id,
        'question': item.sourceText,
        'expected_answer': item.translation,
        'given_answer': outcome.rating.label,
        'result': correct ? 'correct' : 'incorrect',
        'response_time_ms': outcome.responseTimeMs,
        'hints_used': outcome.hintsUsed,
        'error_type': correct ? null : 'forgotten',
        'answered_at': outcome.reviewedAt.toUtc().toIso8601String(),
      });
    });
  }

  @override
  Future<void> deleteItem(String id) async {
    await _database.database.update(
      'learning_items',
      {'status': 'archived'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<DashboardStats> getDashboardStats() async {
    final now = DateTime.now().toUtc().toIso8601String();
    final itemRows = await _database.database.rawQuery(
      '''
      SELECT
        COUNT(*) AS total,
        SUM(CASE WHEN status = 'mastered' THEN 1 ELSE 0 END) AS mastered,
        SUM(CASE WHEN status IN ('learning', 'review') THEN 1 ELSE 0 END) AS learning,
        SUM(CASE WHEN status != 'archived' AND (next_review_at IS NULL OR next_review_at <= ?) THEN 1 ELSE 0 END) AS due
      FROM learning_items WHERE status != 'archived'
    ''',
      [now],
    );
    final sessionRows = await _database.database.rawQuery('''
      SELECT COALESCE(SUM(question_count), 0) AS reviews,
        COALESCE(SUM(correct_answers), 0) AS correct,
        COALESCE(SUM(duration_seconds), 0) AS seconds
      FROM learning_sessions
    ''');
    final activityRows = await _database.database.query(
      'learning_sessions',
      columns: ['started_at'],
      orderBy: 'started_at DESC',
    );
    final activeDays = activityRows
        .map((row) => DateTime.parse(row['started_at']! as String).toLocal())
        .map((date) => DateTime(date.year, date.month, date.day))
        .toSet();
    var cursor = DateTime.now();
    cursor = DateTime(cursor.year, cursor.month, cursor.day);
    if (!activeDays.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (activeDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final items = itemRows.single;
    final sessions = sessionRows.single;
    return DashboardStats(
      totalItems: (items['total'] as num?)?.toInt() ?? 0,
      masteredItems: (items['mastered'] as num?)?.toInt() ?? 0,
      learningItems: (items['learning'] as num?)?.toInt() ?? 0,
      dueItems: (items['due'] as num?)?.toInt() ?? 0,
      totalReviews: (sessions['reviews'] as num?)?.toInt() ?? 0,
      correctReviews: (sessions['correct'] as num?)?.toInt() ?? 0,
      totalMinutes: (((sessions['seconds'] as num?)?.toInt() ?? 0) / 60)
          .round(),
      currentStreak: streak,
    );
  }
}
