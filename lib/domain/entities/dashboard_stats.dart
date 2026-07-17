class DashboardStats {
  const DashboardStats({
    required this.totalItems,
    required this.masteredItems,
    required this.learningItems,
    required this.dueItems,
    required this.totalReviews,
    required this.correctReviews,
    required this.totalMinutes,
    required this.currentStreak,
  });

  final int totalItems;
  final int masteredItems;
  final int learningItems;
  final int dueItems;
  final int totalReviews;
  final int correctReviews;
  final int totalMinutes;
  final int currentStreak;

  double get successRate =>
      totalReviews == 0 ? 0 : correctReviews / totalReviews;
}
