import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import '../data/repositories/learning_repository_impl.dart';
import '../data/repositories/settings_repository_impl.dart';
import '../data/services/backup_service.dart';
import '../data/services/lm_studio_client.dart';
import '../domain/entities/app_settings.dart';
import '../domain/entities/dashboard_stats.dart';
import '../domain/entities/learning_item.dart';
import '../domain/repositories/learning_repository.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/services/spaced_repetition.dart';
import '../domain/services/translation_engine.dart';

final databaseProvider = Provider<AppDatabase>(
  (ref) =>
      throw StateError('databaseProvider doit être remplacé au démarrage.'),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepositoryImpl(ref.watch(databaseProvider)),
);

final learningRepositoryProvider = Provider<LearningRepository>(
  (ref) => LearningRepositoryImpl(ref.watch(databaseProvider)),
);

final translationEngineProvider = Provider<TranslationEngine>(
  (ref) => LmStudioClient(),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);

final schedulerProvider = Provider<SpacedRepetitionScheduler>(
  (ref) => const SpacedRepetitionScheduler(),
);

final appSettingsProvider = FutureProvider<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).load(),
);

final dashboardStatsProvider = FutureProvider<DashboardStats>(
  (ref) => ref.watch(learningRepositoryProvider).getDashboardStats(),
);

final recentItemsProvider = FutureProvider<List<LearningItem>>(
  (ref) => ref.watch(learningRepositoryProvider).getRecentItems(),
);

final itemsProvider = FutureProvider.family<List<LearningItem>, String>(
  (ref, query) => ref.watch(learningRepositoryProvider).getItems(query: query),
);

void invalidateLearningData(WidgetRef ref) {
  ref.invalidate(dashboardStatsProvider);
  ref.invalidate(recentItemsProvider);
  ref.invalidate(itemsProvider);
}
