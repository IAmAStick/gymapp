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
}
