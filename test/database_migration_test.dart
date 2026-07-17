import 'package:flutter_test/flutter_test.dart';
import 'package:memolingo/data/database/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'la migration v1 vers v2 ajoute les données de répétition espacée',
    () async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await AppDatabase.createSchemaV1(db);
      await AppDatabase.migrateV1ToV2(db);

      final columns = await db.rawQuery('PRAGMA table_info(learning_items)');
      final names = columns.map((column) => column['name']).toSet();
      expect(
        names,
        containsAll(['ease_factor', 'interval_days', 'lapse_count']),
      );
    },
  );

  test('le schéma courant est créé avec ses tables essentielles', () async {
    final database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final tables = await database.database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final names = tables.map((table) => table['name']).toSet();
    expect(
      names,
      containsAll([
        'users',
        'learning_items',
        'learning_sessions',
        'user_answers',
        'settings',
      ]),
    );
  });
}
