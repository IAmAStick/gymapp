import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

abstract class AppRepository {
  Future<AppData> load();
  Future<void> save(AppData data);
  Future<void> close();
}

// One atomic document keeps active workout, history and template updates consistent.
// Version 1 is deliberately small; future schema migrations use onUpgrade.
class SqliteRepository implements AppRepository {
  final Database db;
  SqliteRepository(this.db);
  static Future<SqliteRepository> open({String? databasePath}) async {
    final db = await openDatabase(
      databasePath ?? path.join(await getDatabasesPath(), 'gymapp.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE app_state (id INTEGER PRIMARY KEY CHECK(id = 1), document TEXT NOT NULL)',
        );
      },
    );
    return SqliteRepository(db);
  }

  @override
  Future<AppData> load() async {
    final rows = await db.query('app_state', where: 'id = 1');
    if (rows.isNotEmpty) {
      return AppData.fromJson(jsonDecode(rows.first['document'] as String));
    }
    final data = AppData.seed();
    await save(data);
    return data;
  }

  @override
  Future<void> save(AppData data) async {
    final document = jsonEncode(data.toJson());
    await db.insert('app_state', {
      'id': 1,
      'document': document,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> close() => db.close();
}
