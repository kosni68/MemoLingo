import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:sqflite_common/sqlite_api.dart';

import '../../core/errors/app_exception.dart';
import '../database/app_database.dart';

class ImportSummary {
  const ImportSummary({required this.imported, required this.duplicates});

  final int imported;
  final int duplicates;
}

class BackupService {
  const BackupService(this._database);

  final AppDatabase _database;
  static const _tables = [
    'users',
    'learning_items',
    'learning_sessions',
    'user_answers',
    'settings',
  ];

  Future<String> exportJson() async {
    final payload = <String, dynamic>{
      'format': 'memolingo-backup',
      'version': AppDatabase.schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'tables': <String, dynamic>{},
    };
    final tables = payload['tables']! as Map<String, dynamic>;
    for (final table in _tables) {
      tables[table] = await _database.database.query(table);
    }
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<ImportSummary> restoreJson(String content) async {
    try {
      final decoded = jsonDecode(content);
      if (decoded is! Map || decoded['format'] != 'memolingo-backup') {
        throw const ValidationException(
          'Ce fichier n’est pas une sauvegarde MemoLingo.',
        );
      }
      final version = (decoded['version'] as num?)?.toInt() ?? 0;
      if (version < 1 || version > AppDatabase.schemaVersion) {
        throw ValidationException(
          'Version de sauvegarde non prise en charge : $version.',
        );
      }
      final rawTables = decoded['tables'];
      if (rawTables is! Map || rawTables['learning_items'] is! List) {
        throw const ValidationException(
          'La sauvegarde ne contient pas les données attendues.',
        );
      }
      final validated = <String, List<Map<String, Object?>>>{};
      for (final table in _tables) {
        final rawRows = rawTables[table] ?? const [];
        if (rawRows is! List) {
          throw ValidationException('Table « $table » invalide.');
        }
        validated[table] = rawRows.map((row) {
          if (row is! Map) {
            throw ValidationException('Ligne invalide dans « $table ».');
          }
          return Map<String, Object?>.from(row);
        }).toList();
      }

      var imported = 0;
      var duplicates = 0;
      await _database.database.transaction((txn) async {
        await txn.execute('PRAGMA defer_foreign_keys = ON');
        for (final table in _tables.reversed) {
          await txn.delete(table);
        }
        for (final table in _tables) {
          for (final row in validated[table]!) {
            final result = await txn.insert(
              table,
              row,
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
            if (result == 0) {
              duplicates++;
            } else {
              imported++;
            }
          }
        }
      });
      return ImportSummary(imported: imported, duplicates: duplicates);
    } on AppException {
      rethrow;
    } on FormatException catch (error) {
      throw ValidationException('Le fichier JSON est invalide.', cause: error);
    } catch (error) {
      throw StorageException(
        'La restauration a échoué. Aucune donnée partielle n’a été conservée.',
        cause: error,
      );
    }
  }

  Future<String> exportLibraryCsv() async {
    final rows = await _database.database.query(
      'learning_items',
      where: "status != 'archived'",
      orderBy: 'created_at DESC',
    );
    final csvRows = <List<dynamic>>[
      [
        'id',
        'source_text',
        'translation',
        'source_language',
        'target_language',
        'theme',
        'difficulty',
        'status',
        'created_at',
      ],
      ...rows.map(
        (row) => [
          row['id'],
          row['source_text'],
          row['translation'],
          row['source_language'],
          row['target_language'],
          row['theme'],
          row['difficulty'],
          row['status'],
          row['created_at'],
        ],
      ),
    ];
    return csv.encode(csvRows);
  }
}
