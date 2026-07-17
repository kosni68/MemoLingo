import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../database/app_database.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._database);

  final AppDatabase _database;

  @override
  Future<AppSettings> load() async {
    final rows = await _database.database.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['app'],
      limit: 1,
    );
    if (rows.isEmpty) return const AppSettings();
    final decoded = jsonDecode(rows.first['value_json']! as String);
    return AppSettings.fromJson(Map<String, dynamic>.from(decoded as Map));
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _database.database.insert('settings', {
      'key': 'app',
      'value_json': jsonEncode(settings.toJson()),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
