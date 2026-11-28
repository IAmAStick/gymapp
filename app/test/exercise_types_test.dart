import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymapp/models.dart';
import 'package:gymapp/controller.dart';
import 'package:gymapp/screens.dart';
import 'package:gymapp/storage.dart';

import 'support.dart';

void main() {
  test('legacy data defaults to strength and new starters are added once', () {
    final data = AppData.seed();
    final legacy = data.exercises.first.toJson()..remove('type');
    expect(Exercise.fromJson(legacy).type, ExerciseType.strength);
    final count = data.exercises.length;
    expect(addTypedExercises(data), isTrue);
    expect(addTypedExercises(data), isFalse);
    expect(data.exercises.length, count + 3);
    expect(data.exercises.any((e) => e.id == 'exercise-16'), isFalse);
    expect(data.exercises.any((e) => e.id == 'builtin-timed-plank'), isTrue);
  });
  test(
    'typed snapshots round trip, cardio has no rest, volume excludes holds',
    () async {
      final data = AppData.seed();
      final alerts = FakeAlerts();
      final c = GymController(MemoryRepository(), alerts, data);
      final entries = ExerciseType.values
          .map(
            (t) => WorkoutEntry(
              type: t,
              exerciseId: t.name,
              name: t.label,
              muscles: [],
              sets: [
                WorkoutSet(
                  reps: 5,
                  kg: 10,
                  seconds: 45,
                  incline: 2.5,
                  resistance: 7,
                ),
                WorkoutSet(),
              ],
            ),
          )
          .toList();
      await c.start(Plan(id: 'mixed', title: 'Mixed', entries: entries));
      final active = data.active!;
      for (final e in active.plan.entries) {
        await c.skipRest();
        await c.toggleSet(e, 0);
        expect(alerts.scheduled != null, !e.type.cardio);
      }
      expect(active.volume, 50);
      expect(active.completedSets.length, 4);
      final restored = Workout.fromJson(active.toJson());
      expect(restored.plan.entries.last.type, ExerciseType.bike);
      expect(restored.plan.entries.last.sets.first.resistance, 7);
      expect(restored.plan.entries[2].sets.first.incline, 2.5);
      expect(restored.plan.entries[1].sets.first.seconds, 45);
      c.dispose();
    },
  );
  testWidgets('inline values validate duration and survive parent refresh', (
    tester,
  ) async {
    double? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InlineSetValue(
            value: '00:30',
            duration: true,
            positiveInteger: true,
            onValue: (v) => saved = v,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '2:15');
    expect(saved, 135);
    await tester.enterText(find.byType(TextField), '2:99');
    await tester.pump();
    expect(find.text('Use m:ss'), findsOneWidget);
    expect(saved, 135);
  });
}
