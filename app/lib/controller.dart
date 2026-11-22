import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'storage.dart';
import 'notifications.dart';

class GymController extends ChangeNotifier {
  final AppRepository repository;
  final RestAlerts alerts;
  AppData data;
  String? storageError, alertMessage;
  Future<void> _pending = Future.value();
  GymController(this.repository, this.alerts, this.data);
  Settings get settings => data.settings;
  Future<void> save() {
    notifyListeners();
    // Capture now so queued writes cannot see later mutable changes.
    final snapshot = AppData.fromJson(data.toJson());
    _pending = _pending.then((_) async {
      try {
        await repository.save(snapshot);
        storageError = null;
      } catch (_) {
        storageError =
            'Could not save your changes. Free up storage and tap Retry.';
      }
      notifyListeners();
    });
    return _pending;
  }

  Future<void> start(Plan? template) async {
    if (data.active != null) return;
    final plan =
        template?.copy() ??
        Plan(id: newId(), title: 'Empty session', entries: []);
    for (final e in plan.entries) {
      for (final s in e.sets) {
        s.done = false;
      }
    }
    data.active = Workout(
      id: newId(),
      plan: plan,
      started: DateTime.now(),
      templateId: template?.id,
      originalSignature: template?.signature,
    );
    await save();
  }

  Future<void> toggleSet(WorkoutEntry entry, int index) async {
    final s = entry.sets[index];
    s.done = !s.done;
    await save();
    if (!entry.type.cardio &&
        s.done &&
        index < entry.sets.length - 1 &&
        s.rest > 0) {
      await startRest(s.rest);
    }
  }

  Future<void> startRest(int seconds) async {
    if (seconds <= 0) {
      await skipRest();
      return;
    }
    final active = data.active;
    if (active == null) return;
    await alerts.cancel();
    active.restUntil = DateTime.now().add(Duration(seconds: seconds));
    await save();
    await restoreRestAlert();
  }

  Future<void> restoreRestAlert() async {
    final deadline = data.active?.restUntil;
    if (deadline == null || !deadline.isAfter(DateTime.now())) return;
    try {
      alertMessage = await alerts.schedule(deadline);
    } catch (_) {
      alertMessage = 'Rest timer is running. Background alerts are unavailable; check GymApp notification and alarm permissions.';
    }
    notifyListeners();
  }

  Future<void> skipRest() async {
    await alerts.cancel();
    data.active?.restUntil = null;
    await save();
  }

  Future<Workout?> finish({required bool updateTemplate}) async {
    final active = data.active;
    if (active == null) return null;
    await alerts.cancel();
    active.finished = DateTime.now();
    active.restUntil = null;
    if (updateTemplate && active.templateId != null) {
      final i = data.plans.indexWhere((p) => p.id == active.templateId);
      if (i >= 0) {
        final plan = active.plan.copy();
        for (final e in plan.entries) {
          for (final s in e.sets) {
            s.done = false;
          }
        }
        data.plans[i] = plan;
      }
    }
    data.history.insert(0, Workout.fromJson(active.toJson()));
    data.active = null;
    await save();
    return active;
  }

  Future<void> discard() async {
    await alerts.cancel();
    data.active = null;
    await save();
  }

  Map<String, ({String name, double kg, DateTime date})> get records {
    final result = <String, ({String name, double kg, DateTime date})>{};
    for (final w in data.history.reversed) {
      for (final e in w.plan.entries.where(
        (e) => e.type == ExerciseType.strength,
      )) {
        for (final s in e.sets.where((s) => s.done)) {
          if (!result.containsKey(e.exerciseId) ||
              s.kg > result[e.exerciseId]!.kg) {
            result[e.exerciseId] = (name: e.name, kg: s.kg, date: w.finished!);
          }
        }
      }
    }
    return result;
  }
}
