import 'dart:math';

import '../entities/learning_item.dart';
import '../entities/review_outcome.dart';

class SpacedRepetitionScheduler {
  const SpacedRepetitionScheduler();

  ReviewOutcome schedule({
    required LearningItem item,
    required ReviewRating rating,
    required int responseTimeMs,
    int hintsUsed = 0,
    DateTime? now,
  }) {
    final reviewedAt = now ?? DateTime.now();
    final responsePenalty = responseTimeMs > 20000
        ? 0.25
        : responseTimeMs > 10000
        ? 0.12
        : 0.0;
    final hintPenalty = min(hintsUsed * 0.12, 0.36);
    final difficultyPenalty = (item.difficulty - 1) * 0.04;

    final baseQuality = switch (rating) {
      ReviewRating.forgotten => 1.0,
      ReviewRating.hard => 3.0,
      ReviewRating.correct => 4.2,
      ReviewRating.easy => 5.0,
    };
    final quality = (baseQuality - responsePenalty - hintPenalty).clamp(0, 5);
    final easeDelta = 0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02);
    final easeFactor = (item.easeFactor + easeDelta - difficultyPenalty).clamp(
      1.3,
      3.0,
    );

    final int interval;
    if (rating == ReviewRating.forgotten) {
      interval = 1;
    } else if (item.reviewCount == 0) {
      interval = rating == ReviewRating.easy ? 4 : 1;
    } else if (item.intervalDays <= 1) {
      interval = rating == ReviewRating.hard ? 2 : 6;
    } else {
      final ratingMultiplier = switch (rating) {
        ReviewRating.hard => 0.75,
        ReviewRating.correct => 1.0,
        ReviewRating.easy => 1.3,
        ReviewRating.forgotten => 0.0,
      };
      interval = max(
        1,
        (item.intervalDays * easeFactor * ratingMultiplier).round(),
      );
    }

    final masteryDelta = switch (rating) {
      ReviewRating.forgotten => -0.2,
      ReviewRating.hard => 0.04,
      ReviewRating.correct => 0.1,
      ReviewRating.easy => 0.16,
    };
    final mastery = (item.mastery + masteryDelta - hintPenalty * 0.2).clamp(
      0.0,
      1.0,
    );
    final repeatedErrorBoost = item.lapseCount * 0.08;
    final priority = (1 - mastery + difficultyPenalty + repeatedErrorBoost)
        .clamp(0.0, 2.0);

    return ReviewOutcome(
      rating: rating,
      reviewedAt: reviewedAt,
      nextReviewAt: reviewedAt.add(Duration(days: interval)),
      intervalDays: interval,
      easeFactor: easeFactor,
      mastery: mastery,
      priority: priority,
      responseTimeMs: responseTimeMs,
      hintsUsed: hintsUsed,
    );
  }
}
