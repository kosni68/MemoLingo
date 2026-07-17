import 'package:flutter_test/flutter_test.dart';
import 'package:memolingo/domain/entities/learning_item.dart';
import 'package:memolingo/domain/entities/review_outcome.dart';
import 'package:memolingo/domain/services/spaced_repetition.dart';

void main() {
  const scheduler = SpacedRepetitionScheduler();

  LearningItem item({
    int reviews = 0,
    int interval = 0,
    double mastery = 0,
    double ease = 2.5,
    int difficulty = 1,
  }) => LearningItem(
    id: 'item-1',
    sourceText: 'bonjour',
    translation: 'hello',
    sourceLanguage: 'Français',
    targetLanguage: 'Anglais',
    createdAt: DateTime(2026),
    reviewCount: reviews,
    intervalDays: interval,
    mastery: mastery,
    easeFactor: ease,
    difficulty: difficulty,
  );

  test('une première réponse correcte programme le lendemain', () {
    final now = DateTime(2026, 7, 16, 10);
    final outcome = scheduler.schedule(
      item: item(),
      rating: ReviewRating.correct,
      responseTimeMs: 3000,
      now: now,
    );

    expect(outcome.intervalDays, 1);
    expect(outcome.nextReviewAt, DateTime(2026, 7, 17, 10));
    expect(outcome.mastery, greaterThan(0));
  });

  test('un oubli remet l’intervalle à un jour et réduit la maîtrise', () {
    final outcome = scheduler.schedule(
      item: item(reviews: 8, interval: 30, mastery: 0.8),
      rating: ReviewRating.forgotten,
      responseTimeMs: 15000,
      now: DateTime(2026, 7, 16),
    );

    expect(outcome.intervalDays, 1);
    expect(outcome.mastery, lessThan(0.8));
    expect(outcome.priority, greaterThan(0.2));
  });

  test('une réponse lente avec indices réduit le facteur de facilité', () {
    final fast = scheduler.schedule(
      item: item(reviews: 3, interval: 6),
      rating: ReviewRating.correct,
      responseTimeMs: 2500,
    );
    final assisted = scheduler.schedule(
      item: item(reviews: 3, interval: 6),
      rating: ReviewRating.correct,
      responseTimeMs: 25000,
      hintsUsed: 2,
    );

    expect(assisted.easeFactor, lessThan(fast.easeFactor));
    expect(assisted.mastery, lessThan(fast.mastery));
  });
}
