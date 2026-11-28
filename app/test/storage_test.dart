import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymapp/storage.dart';
import 'package:gymapp/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('SQLite reopens snapshots and seeds only once', () async {
    final dir = await Directory.systemTemp.createTemp('gymapp-test-');
    final file = '${dir.path}/gym.db';
    var repo = await SqliteRepository.open(databasePath: file);
    final data = await repo.load();
    expect(data.plans.length, 3);
    expect(data.history, isEmpty);
    data.plans.clear();
    data.settings.dark = true;
    data.active = Workout(
      id: 'active',
      plan: Plan(id: 'plan', title: 'Recovery', entries: []),
      started: DateTime(2026, 11, 14),
      restUntil: DateTime(2026, 11, 14, 12),
    );
    await repo.save(data);
    await repo.close();
    repo = await SqliteRepository.open(databasePath: file);
    final restored = await repo.load();
    expect(restored.plans, isEmpty);
    expect(restored.settings.dark, isTrue);
    expect(restored.active!.plan.title, 'Recovery');
    expect(restored.active!.restUntil, DateTime(2026, 11, 14, 12));
    await repo.close();
    await dir.delete(recursive: true);
  });

  test('SQLite load skips writing when already up to date', () async {
    final dir = await Directory.systemTemp.createTemp('gymapp-test-');
    final file = '${dir.path}/gym.db';
    var base = await SqliteRepository.open(databasePath: file);
    var repo = _CountingSqliteRepository(base.db);
    await repo.load();
    expect(repo.saveCount, 1);
    await repo.close();

    base = await SqliteRepository.open(databasePath: file);
    repo = _CountingSqliteRepository(base.db);
    await repo.load();
    expect(repo.saveCount, 0);
    await repo.close();
    await dir.delete(recursive: true);
  });

  test('deleted builtin typed exercises stay deleted after reopen', () async {
    final dir = await Directory.systemTemp.createTemp('gymapp-test-');
    final file = '${dir.path}/gym.db';
    var repo = await SqliteRepository.open(databasePath: file);
    final data = await repo.load();
    expect(data.exercises.any((e) => e.id == 'builtin-wall-sit'), isTrue);
    data.exercises.removeWhere((e) => e.id == 'builtin-wall-sit');
    await repo.save(data);
    await repo.close();

    repo = await SqliteRepository.open(databasePath: file);
    final restored = await repo.load();
    expect(restored.exercises.any((e) => e.id == 'builtin-wall-sit'), isFalse);
    await repo.close();
    await dir.delete(recursive: true);
  });
}

class _CountingSqliteRepository extends SqliteRepository {
  int saveCount = 0;
  _CountingSqliteRepository(super.db);

  @override
  Future<void> save(AppData data) {
    saveCount++;
    return super.save(data);
  }
}
