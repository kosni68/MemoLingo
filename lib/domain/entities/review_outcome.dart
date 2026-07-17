enum ReviewRating { forgotten, hard, correct, easy }

extension ReviewRatingLabel on ReviewRating {
  String get label => switch (this) {
    ReviewRating.forgotten => 'Oublié',
    ReviewRating.hard => 'Difficile',
    ReviewRating.correct => 'Correct',
    ReviewRating.easy => 'Facile',
  };

  bool get isCorrect => this != ReviewRating.forgotten;
}

class ReviewOutcome {
  const ReviewOutcome({
    required this.rating,
    required this.reviewedAt,
    required this.nextReviewAt,
    required this.intervalDays,
    required this.easeFactor,
    required this.mastery,
    required this.priority,
    required this.responseTimeMs,
    required this.hintsUsed,
  });

  final ReviewRating rating;
  final DateTime reviewedAt;
  final DateTime nextReviewAt;
  final int intervalDays;
  final double easeFactor;
  final double mastery;
  final double priority;
  final int responseTimeMs;
  final int hintsUsed;
}
