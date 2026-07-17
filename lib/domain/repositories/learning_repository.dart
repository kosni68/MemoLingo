import '../entities/dashboard_stats.dart';
import '../entities/learning_item.dart';
import '../entities/review_outcome.dart';
import '../entities/translation_result.dart';

abstract interface class LearningRepository {
  Future<LearningItem> saveTranslation({
    required TranslationResult result,
    required String sourceLanguage,
    required String targetLanguage,
    String? theme,
  });

  Future<List<LearningItem>> getItems({String query = ''});
  Future<List<LearningItem>> getDueItems({int limit = 20});
  Future<List<LearningItem>> getRecentItems({int limit = 5});
  Future<void> recordReview(LearningItem item, ReviewOutcome outcome);
  Future<void> deleteItem(String id);
  Future<DashboardStats> getDashboardStats();
}
