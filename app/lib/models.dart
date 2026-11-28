import 'dart:convert';

String newId() => DateTime.now().microsecondsSinceEpoch.toString();
const poundsPerKg = 2.2046226218;
double displayWeight(double kg, bool pounds) => pounds ? kg * poundsPerKg : kg;
double canonicalWeight(double value, bool pounds) =>
    pounds ? value / poundsPerKg : value;
String number(num value) =>
    value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
String clock(int seconds) {
  seconds = seconds.clamp(0, 9999999);
  final h = seconds ~/ 3600;
  final m = (seconds % 3600 ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

String dayLabel(DateTime d) =>
    '${d.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} ${d.year}';
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

enum ExerciseType { strength, timedHold, treadmill, bike }

extension ExerciseTypeInfo on ExerciseType {
  bool get cardio =>
      this == ExerciseType.treadmill || this == ExerciseType.bike;
  String get label =>
      ['Strength', 'Timed hold', 'Treadmill', 'Stationary bike'][index];
}

class Exercise {
  String id, name, description;
  ExerciseType type;
  List<String> muscles;
  Exercise({
    required this.id,
    required this.name,
    this.description = '',
    this.type = ExerciseType.strength,
    required this.muscles,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'type': type.name,
    'muscles': muscles,
  };
  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
    type: ExerciseType.values.byName(j['type'] ?? 'strength'),
    id: j['id'],
    name: j['name'],
    description: j['description'],
    muscles: List<String>.from(j['muscles']),
  );
}

class WorkoutSet {
  int reps, rest;
  int seconds;
  double incline, resistance;
  double kg;
  bool done;
  WorkoutSet({
    this.seconds = 30,
    this.incline = 0,
    this.resistance = 0,
    this.reps = 8,
    this.kg = 0,
    this.rest = 90,
    this.done = false,
  });
  Map<String, dynamic> toJson() => {
    'seconds': seconds,
    'incline': incline,
    'resistance': resistance,
    'reps': reps,
    'kg': kg,
    'rest': rest,
    'done': done,
  };
  factory WorkoutSet.fromJson(Map<String, dynamic> j) => WorkoutSet(
    seconds: j['seconds'] ?? 30,
    incline: (j['incline'] as num?)?.toDouble() ?? 0,
    resistance: (j['resistance'] as num?)?.toDouble() ?? 0,
    reps: j['reps'],
    kg: (j['kg'] as num).toDouble(),
    rest: j['rest'],
    done: j['done'],
  );
}

class WorkoutEntry {
  String exerciseId, name, notes;
  ExerciseType type;
  List<String> muscles;
  List<WorkoutSet> sets;
  // A timed break is an ordered entry with a duration and no sets.
  int? breakSeconds;
  WorkoutEntry({
    this.type = ExerciseType.strength,
    required this.exerciseId,
    required this.name,
    this.notes = '',
    required this.muscles,
    required this.sets,
    this.breakSeconds,
  });
  Map<String, dynamic> toJson() => {
    'type': type.name,
    'exerciseId': exerciseId,
    'name': name,
    'notes': notes,
    'muscles': muscles,
    'sets': sets.map((s) => s.toJson()).toList(),
    'breakSeconds': breakSeconds,
  };
  factory WorkoutEntry.fromJson(Map<String, dynamic> j) => WorkoutEntry(
    type: ExerciseType.values.byName(j['type'] ?? 'strength'),
    exerciseId: j['exerciseId'],
    name: j['name'],
    notes: j['notes'],
    muscles: List<String>.from(j['muscles']),
    sets: (j['sets'] as List).map((s) => WorkoutSet.fromJson(s)).toList(),
    breakSeconds: j['breakSeconds'],
  );
}

class Plan {
  String id, title, description;
  List<WorkoutEntry> entries;
  Plan({
    required this.id,
    required this.title,
    this.description = '',
    required this.entries,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'entries': entries.map((e) => e.toJson()).toList(),
  };
  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
    id: j['id'],
    title: j['title'],
    description: j['description'],
    entries: (j['entries'] as List)
        .map((e) => WorkoutEntry.fromJson(e))
        .toList(),
  );
  Plan copy() => Plan.fromJson(jsonDecode(jsonEncode(toJson())));
  int get exerciseCount => entries.where((e) => e.breakSeconds == null).length;
  String get signature {
    final j = toJson();
    for (final e in j['entries']) {
      for (final s in e['sets']) {
        s.remove('done');
      }
    }
    return jsonEncode(j);
  }
}

class Workout {
  String id;
  String? templateId, originalSignature;
  Plan plan;
  DateTime started;
  DateTime? finished, restUntil;
  Workout({
    required this.id,
    required this.plan,
    required this.started,
    this.templateId,
    this.originalSignature,
    this.finished,
    this.restUntil,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'plan': plan.toJson(),
    'started': started.toIso8601String(),
    'finished': finished?.toIso8601String(),
    'restUntil': restUntil?.toIso8601String(),
    'templateId': templateId,
    'originalSignature': originalSignature,
  };
  factory Workout.fromJson(Map<String, dynamic> j) => Workout(
    id: j['id'],
    plan: Plan.fromJson(j['plan']),
    started: DateTime.parse(j['started']),
    finished: DateTime.tryParse(j['finished'] ?? ''),
    restUntil: DateTime.tryParse(j['restUntil'] ?? ''),
    templateId: j['templateId'],
    originalSignature: j['originalSignature'],
  );
  List<WorkoutSet> get completedSets =>
      plan.entries.expand((e) => e.sets).where((s) => s.done).toList();
  double get volume => plan.entries
      .where((e) => e.type == ExerciseType.strength)
      .expand((e) => e.sets)
      .where((s) => s.done)
      .fold(0, (v, s) => v + s.reps * s.kg);
  int get completedExercises =>
      plan.entries.where((e) => e.sets.any((s) => s.done)).length;
  int get seconds => (finished ?? DateTime.now()).difference(started).inSeconds;
  bool get modified =>
      templateId != null && originalSignature != plan.signature;
  int restRemaining(DateTime now) => restUntil == null
      ? 0
      : ((restUntil!.difference(now).inMilliseconds) / 1000).ceil().clamp(
          0,
          86400,
        );
}

class Settings {
  bool dark, pounds;
  int rest, goal;
  Settings({
    this.dark = false,
    this.pounds = false,
    this.rest = 90,
    this.goal = 4,
  });
  String get unit => pounds ? 'lb' : 'kg';
  Map<String, dynamic> toJson() => {
    'dark': dark,
    'pounds': pounds,
    'rest': rest,
    'goal': goal,
  };
  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
    dark: j['dark'],
    pounds: j['pounds'],
    rest: j['rest'],
    goal: j['goal'],
  );
}

class AppData {
  List<Exercise> exercises;
  List<Plan> plans;
  List<Workout> history;
  List<String> muscles;
  Workout? active;
  Settings settings;
  bool typedExercisesMigrated;
  AppData({
    required this.exercises,
    required this.plans,
    required this.history,
    required this.muscles,
    required this.settings,
    this.active,
    this.typedExercisesMigrated = false,
  });
  Map<String, dynamic> toJson() => {
    'exercises': exercises.map((e) => e.toJson()).toList(),
    'plans': plans.map((p) => p.toJson()).toList(),
    'history': history.map((w) => w.toJson()).toList(),
    'muscles': muscles,
    'active': active?.toJson(),
    'settings': settings.toJson(),
    'typedExercisesMigrated': typedExercisesMigrated,
  };
  factory AppData.fromJson(Map<String, dynamic> j) => AppData(
    exercises: (j['exercises'] as List)
        .map((e) => Exercise.fromJson(e))
        .toList(),
    plans: (j['plans'] as List).map((p) => Plan.fromJson(p)).toList(),
    history: (j['history'] as List).map((w) => Workout.fromJson(w)).toList(),
    muscles: List<String>.from(j['muscles']),
    active: j['active'] == null ? null : Workout.fromJson(j['active']),
    settings: Settings.fromJson(j['settings']),
    typedExercisesMigrated: j['typedExercisesMigrated'] == true,
  );
  factory AppData.seed() {
    const names = [
      'Barbell bench press',
      'Incline dumbbell press',
      'Cable chest fly',
      'Push-up',
      'Chest press machine',
      'Dumbbell pullover',
      'Lat pulldown',
      'Seated cable row',
      'Overhead press',
      'Biceps curl',
      'Triceps pushdown',
      'Back squat',
      'Romanian deadlift',
      'Leg press',
      'Leg curl',
      'Calf raise',
      'Plank',
      'Deadlift',
      'Dumbbell lunge',
    ];
    const groups = [
      'Chest',
      'Chest',
      'Chest',
      'Chest',
      'Chest',
      'Chest',
      'Back',
      'Back',
      'Shoulders',
      'Arms',
      'Arms',
      'Legs',
      'Legs',
      'Legs',
      'Legs',
      'Legs',
      'Core',
      'Back',
      'Legs',
    ];
    final exercises = List.generate(
      names.length,
      (i) => Exercise(
        id: 'exercise-$i',
        name: names[i],
        description: 'Use a controlled range of motion and a weight you can move comfortably.',
        muscles: [groups[i]],
      ),
    );
    Plan seedPlan(String id, String title, List<int> indices) => Plan(
      id: id,
      title: title,
      description: 'A repeatable plan. Adjust sets and weights to suit you.',
      entries: indices
          .map(
            (i) => WorkoutEntry(
              exerciseId: exercises[i].id,
              name: names[i],
              muscles: [groups[i]],
              sets: List.generate(
                3,
                (_) => WorkoutSet(
                  kg: i == 0
                      ? 60
                      : i == 1
                      ? 18
                      : 0,
                ),
              ),
            ),
          )
          .toList(),
    );
    return AppData(
      exercises: exercises,
      plans: [
        seedPlan('upper', 'Upper Body A', [0, 1, 6, 7, 8, 10]),
        seedPlan('lower', 'Lower Body', [11, 12, 13, 15, 16]),
        seedPlan('full', 'Full Body', [11, 0, 6, 12, 8, 9, 16]),
      ],
      history: [],
      muscles: ['Chest', 'Back', 'Legs', 'Arms', 'Core', 'Shoulders'],
      settings: Settings(),
    );
  }
}
