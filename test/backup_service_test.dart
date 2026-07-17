import 'package:flutter_test/flutter_test.dart';
import 'package:memolingo/data/database/app_database.dart';
import 'package:memolingo/data/repositories/learning_repository_impl.dart';
import 'package:memolingo/data/services/backup_service.dart';
import 'package:memolingo/domain/entities/translation_result.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('une sauvegarde JSON peut être restaurée sans perte', () async {
    final database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    final repository = LearningRepositoryImpl(database);
    final backup = BackupService(database);
    await repository.saveTranslation(
      result: const TranslationResult(
        original: 'bonjour',
        translation: 'hello',
      ),
      sourceLanguage: 'Français',
      targetLanguage: 'Anglais',
    );
    final exported = await backup.exportJson();
    await database.database.delete('learning_items');

    final summary = await backup.restoreJson(exported);
    final items = await repository.getItems();

    expect(summary.imported, greaterThan(0));
    expect(items, hasLength(1));
    expect(items.single.translation, 'hello');
  });

  test('un fichier arbitraire est rejeté avant modification', () async {
    final database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    final backup = BackupService(database);
    expect(() => backup.restoreJson('{"hello":"world"}'), throwsException);
  });
}
