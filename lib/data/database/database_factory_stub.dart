import 'package:sqflite_common/sqlite_api.dart';

Future<DatabaseFactory> databaseFactoryForPlatform() async {
  throw UnsupportedError(
    'SQLite n’est pas encore configuré pour le web. Utilisez une cible desktop ou mobile.',
  );
}
