import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common/sqlite_api.dart';

import 'database_factory_provider.dart';

class AppDatabase {
  AppDatabase._(this.database);

  static const schemaVersion = 2;
  final Database database;

  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final selectedFactory = factory ?? await databaseFactoryForPlatform();
    final databasePath =
        path ??
        p.join((await getApplicationSupportDirectory()).path, 'memolingo.db');
    final database = await selectedFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await createSchemaV1(db);
          if (version >= 2) await migrateV1ToV2(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2 && newVersion >= 2) {
            await migrateV1ToV2(db);
          }
        },
      ),
    );
    return AppDatabase._(database);
  }

  static Future<void> createSchemaV1(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT,
        primary_language TEXT NOT NULL,
        studied_languages_json TEXT NOT NULL DEFAULT '[]',
        language_levels_json TEXT NOT NULL DEFAULT '{}',
        learning_preferences_json TEXT NOT NULL DEFAULT '{}',
        daily_goal INTEGER NOT NULL DEFAULT 10,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE learning_items (
        id TEXT PRIMARY KEY,
        source_text TEXT NOT NULL,
        translation TEXT NOT NULL,
        source_language TEXT NOT NULL,
        target_language TEXT NOT NULL,
        explanation TEXT,
        examples_json TEXT NOT NULL DEFAULT '[]',
        alternatives_json TEXT NOT NULL DEFAULT '[]',
        category TEXT,
        theme TEXT,
        difficulty INTEGER NOT NULL DEFAULT 1 CHECK(difficulty BETWEEN 1 AND 5),
        created_at TEXT NOT NULL,
        last_reviewed_at TEXT,
        next_review_at TEXT,
        review_count INTEGER NOT NULL DEFAULT 0,
        correct_count INTEGER NOT NULL DEFAULT 0,
        incorrect_count INTEGER NOT NULL DEFAULT 0,
        mastery REAL NOT NULL DEFAULT 0 CHECK(mastery BETWEEN 0 AND 1),
        review_priority REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'new'
          CHECK(status IN ('new', 'learning', 'review', 'mastered', 'archived')),
        UNIQUE(source_text, translation, source_language, target_language)
      )
    ''');
    await db.execute('''
      CREATE TABLE learning_sessions (
        id TEXT PRIMARY KEY,
        started_at TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        exercise_type TEXT NOT NULL,
        studied_language TEXT NOT NULL,
        question_count INTEGER NOT NULL,
        correct_answers INTEGER NOT NULL,
        incorrect_answers INTEGER NOT NULL,
        score REAL NOT NULL,
        item_ids_json TEXT NOT NULL DEFAULT '[]'
      )
    ''');
    await db.execute('''
      CREATE TABLE user_answers (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        learning_item_id TEXT,
        question TEXT NOT NULL,
        expected_answer TEXT NOT NULL,
        given_answer TEXT NOT NULL,
        result TEXT NOT NULL,
        response_time_ms INTEGER NOT NULL,
        hints_used INTEGER NOT NULL DEFAULT 0,
        error_type TEXT,
        answered_at TEXT NOT NULL,
        FOREIGN KEY(session_id) REFERENCES learning_sessions(id) ON DELETE CASCADE,
        FOREIGN KEY(learning_item_id) REFERENCES learning_items(id) ON DELETE SET NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> migrateV1ToV2(Database db) async {
    await db.execute(
      'ALTER TABLE learning_items ADD COLUMN ease_factor REAL NOT NULL DEFAULT 2.5',
    );
    await db.execute(
      'ALTER TABLE learning_items ADD COLUMN interval_days INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE learning_items ADD COLUMN lapse_count INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'CREATE INDEX idx_learning_items_due ON learning_items(status, next_review_at)',
    );
    await db.execute(
      'CREATE INDEX idx_learning_items_languages ON learning_items(source_language, target_language)',
    );
    await db.execute(
      'CREATE INDEX idx_answers_date ON user_answers(answered_at)',
    );
  }

  Future<void> close() => database.close();
}
