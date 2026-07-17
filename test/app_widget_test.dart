import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memolingo/domain/entities/app_settings.dart';
import 'package:memolingo/domain/entities/dashboard_stats.dart';
import 'package:memolingo/domain/entities/learning_item.dart';
import 'package:memolingo/domain/entities/review_outcome.dart';
import 'package:memolingo/domain/entities/translation_result.dart';
import 'package:memolingo/domain/repositories/learning_repository.dart';
import 'package:memolingo/domain/repositories/settings_repository.dart';
import 'package:memolingo/presentation/app.dart';
import 'package:memolingo/presentation/providers.dart';

void main() {
  testWidgets('affiche le tableau de bord vide', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(),
          ),
          learningRepositoryProvider.overrideWithValue(
            _FakeLearningRepository(),
          ),
        ],
        child: const MemoLingoApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Bonjour 👋'), findsOneWidget);
    expect(find.text('À réviser'), findsOneWidget);
    expect(
      find.textContaining('Commencez dans l’onglet Traduire'),
      findsOneWidget,
    );
  });
}

class _FakeSettingsRepository implements SettingsRepository {
  @override
  Future<AppSettings> load() async => const AppSettings();

  @override
  Future<void> save(AppSettings settings) async {}
}

class _FakeLearningRepository implements LearningRepository {
  @override
  Future<void> deleteItem(String id) async {}

  @override
  Future<DashboardStats> getDashboardStats() async => const DashboardStats(
    totalItems: 0,
    masteredItems: 0,
    learningItems: 0,
    dueItems: 0,
    totalReviews: 0,
    correctReviews: 0,
    totalMinutes: 0,
    currentStreak: 0,
  );

  @override
  Future<List<LearningItem>> getDueItems({int limit = 20}) async => const [];

  @override
  Future<List<LearningItem>> getItems({String query = ''}) async => const [];

  @override
  Future<List<LearningItem>> getRecentItems({int limit = 5}) async => const [];

  @override
  Future<void> recordReview(LearningItem item, ReviewOutcome outcome) async {}

  @override
  Future<LearningItem> saveTranslation({
    required TranslationResult result,
    required String sourceLanguage,
    required String targetLanguage,
    String? theme,
  }) {
    throw UnimplementedError();
  }
}
