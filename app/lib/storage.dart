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
      final data = AppData.fromJson(
        jsonDecode(rows.first['document'] as String),
      );
      if (!data.typedExercisesMigrated) {
        addTypedExercises(data);
        data.typedExercisesMigrated = true;
        await save(data);
      }
      return data;
    }
    final data = AppData.seed();
    addTypedExercises(data);
    data.typedExercisesMigrated = true;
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

bool addTypedExercises(AppData data) {
  var changed = false;
  // Retire only the seeded library item; preserve template and workout snapshots.
  final beforeCount = data.exercises.length;
  data.exercises.removeWhere(
    (e) =>
        e.id == 'exercise-16' &&
        e.name == 'Plank' &&
        e.type == ExerciseType.strength,
  );
  if (data.exercises.length != beforeCount) {
    changed = true;
  }
  for (final spec in [
    ('timed-plank', 'Plank (timed)', ExerciseType.timedHold),
    ('wall-sit', 'Wall sit', ExerciseType.timedHold),
    ('treadmill', 'Treadmill', ExerciseType.treadmill),
    ('stationary-bike', 'Stationary bike', ExerciseType.bike),
  ]) {
    final id = 'builtin-${spec.$1}';
    if (!data.exercises.any((e) => e.id == id)) {
      data.exercises.add(
        Exercise(
          id: id,
          name: spec.$2,
          type: spec.$3,
          muscles: [spec.$1 == 'timed-plank' ? 'Core' : 'Legs'],
        ),
      );
      changed = true;
    }
  }
  return changed;
}
