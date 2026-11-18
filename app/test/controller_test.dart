import 'package:flutter_test/flutter_test.dart';
import 'package:gymapp/controller.dart';
import 'package:gymapp/models.dart';

import 'support.dart';

void main() {
  late MemoryRepository repo;
  late FakeAlerts alerts;
  late GymController c;
  setUp(() {
    repo = MemoryRepository();
    alerts = FakeAlerts();
    c = GymController(repo, alerts, AppData.seed());
  });
  test(
    'weight conversions preserve canonical data and clock formats hours',
    () {
      expect(
        canonicalWeight(displayWeight(72.5, true), true),
        closeTo(72.5, 1e-9),
      );
      expect(number(60), '60');
      expect(number(0), '0');
      expect(clock(3661), '1:01:01');
    },
  );
  test('completing a set starts rest except on final set, undo does not start rest', () async {
    await c.start(c.data.plans.first);
    final entry = c.data.active!.plan.entries.first;
    await c.toggleSet(entry, 0);
    expect(alerts.scheduled, isNotNull);
    final deadline = alerts.scheduled!;
    expect(
      c.data.active!.restRemaining(
        deadline.subtract(const Duration(seconds: 17)),
      ),
      17,
    );
    expect(
      c.data.active!.restRemaining(deadline.add(const Duration(seconds: 3))),
      0,
    );
    await c.skipRest();
    await c.toggleSet(entry, 0);
    expect(alerts.scheduled, isNull);
    await c.toggleSet(entry, entry.sets.length - 1);
    expect(alerts.scheduled, isNull);
  });
  test('finish uses completed sets only, snapshots history and keeps original template', () async {
    final template = c.data.plans.first;
    final originalKg = template.entries.first.sets.first.kg;
    await c.start(template);
    final w = c.data.active!;
    final s = w.plan.entries.first.sets.first;
    s.kg = 75;
    s.reps = 5;
    await c.toggleSet(w.plan.entries.first, 0);
    expect(w.modified, isTrue);
    final saved = await c.finish(updateTemplate: false);
    expect(saved!.volume, 375);
    expect(saved.completedSets.length, 1);
    expect(saved.completedExercises, 1);
    expect(c.data.active, isNull);
    expect(template.entries.first.sets.first.kg, originalKg);
    expect(c.records.values.first.kg, 75);
    expect(alerts.scheduled, isNull);
    template.title = 'Changed later';
    expect(c.data.history.first.plan.title, 'Upper Body A');
    expect(repo.saved!.history.length, 1);
  });
  test('completion status alone never marks template modified; updating clears checks', () async {
    await c.start(c.data.plans.first);
    final w = c.data.active!;
    await c.toggleSet(w.plan.entries.first, 0);
    expect(w.modified, isFalse);
    w.plan.entries.first.sets.first.kg = 82.5;
    await c.finish(updateTemplate: true);
    expect(c.data.plans.first.entries.first.sets.first.kg, 82.5);
    expect(c.data.plans.first.entries.first.sets.any((s) => s.done), isFalse);
    expect(c.data.history.first.plan.entries.first.sets.first.done, isTrue);
  });
  test('restart recovers active workout, settings, edits and absolute timer deadline', () async {
    await c.start(null);
    c.data.active!.plan.title = 'Custom workout';
    c.settings.pounds = true;
    await c.startRest(90);
    final restored = GymController(repo, alerts, await repo.load());
    expect(restored.data.active!.plan.title, 'Custom workout');
    expect(restored.settings.pounds, isTrue);
    expect(restored.data.active!.restUntil, c.data.active!.restUntil);
    await restored.discard();
    expect(repo.saved!.active, isNull);
    expect(repo.saved!.history, isEmpty);
  });
  test('unit switches do not mutate weights and historical records ignore incomplete sets', () async {
    await c.start(c.data.plans.first);
    final e = c.data.active!.plan.entries.first;
    e.sets[0].kg = 50;
    e.sets[1].kg = 500;
    await c.toggleSet(e, 0);
    await c.finish(updateTemplate: false);
    c.settings.pounds = true;
    await c.save();
    c.settings.pounds = false;
    await c.save();
    expect(c.records.values.first.kg, 50);
    expect(c.data.history.first.volume, 400);
  });
  test(
    'resuming restores a cleared future alarm without moving its deadline',
    () async {
      await c.start(null);
      await c.startRest(90);
      final deadline = c.data.active!.restUntil!;
      await alerts.cancel();
      final restored = GymController(repo, alerts, await repo.load());
      await restored.restoreRestAlert();
      expect(alerts.scheduled, deadline);
      expect(restored.data.active!.restUntil, deadline);
      restored.data.active!.restUntil = DateTime.now().subtract(
        const Duration(seconds: 1),
      );
      await alerts.cancel();
      await restored.restoreRestAlert();
      expect(alerts.scheduled, isNull);
    },
  );
}
