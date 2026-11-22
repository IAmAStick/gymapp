import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controller.dart';
import 'models.dart';

const green = Color(0xFF183C35),
    lime = Color(0xFFD7FF59),
    cream = Color(0xFFF5F5F0),
    ink = Color(0xFF17211E);
ThemeData gymTheme(bool dark) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: green,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? lime : green,
        onPrimary: dark ? ink : Colors.white,
        secondary: lime,
        surface: dark ? const Color(0xFF17211E) : cream,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Manrope',
    textTheme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light)
        .textTheme
        .apply(fontFamily: 'Manrope'),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Manrope',
        fontWeight: FontWeight.w800,
        fontSize: 24,
        color: scheme.onSurface,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF23332C) : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.all(16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: dark ? const Color(0xFF23332C) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

class Section extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const Section(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

Widget gap([double h = 12]) => SizedBox(height: h);
Widget action(
  String label,
  VoidCallback onPressed, {
  IconData? icon,
  bool limeStyle = false,
}) => FilledButton.icon(
  onPressed: onPressed,
  style: limeStyle
      ? FilledButton.styleFrom(backgroundColor: lime, foregroundColor: ink)
      : null,
  icon: Icon(icon ?? Icons.arrow_forward_rounded, size: 20),
  label: Text(label),
);
Future<bool> confirm(
  BuildContext context,
  String title,
  String message, {
  String yes = 'Discard',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;
Future<String?> textInput(
  BuildContext context,
  String title, {
  String initial = '',
  String hint = '',
  bool multiline = false,
}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLines: multiline ? 4 : 1,
        maxLength: multiline ? 1000 : 100,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  // The dialog's reverse transition may still hold the field controller.
  return result;
}

Future<int?> durationInput(
  BuildContext context,
  String title,
  int initial, {
  int max = 3600,
  int min = 0,
}) async {
  final controller = TextEditingController(text: '$initial');
  String? error;
  return showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Seconds', errorText: error),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(controller.text);
              if (n == null || n < min || n > max) {
                setState(() => error = 'Enter $min–$max seconds');
                return;
              }
              Navigator.pop(ctx, n);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

class GymHome extends StatefulWidget {
  final GymController c;
  const GymHome({super.key, required this.c});
  @override
  State<GymHome> createState() => _GymHomeState();
}

class _GymHomeState extends State<GymHome> with WidgetsBindingObserver {
  GymController get c => widget.c;
  int tab = 0;
  String? selected;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && c.data.active != null) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (c.data.active != null) _recover();
    });
  }

  Future<void> _recover() async {
    final resume = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Resume your workout?'),
        content: Text(
          'Your ${c.data.active!.plan.title} session was saved. Continue where you left off.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Discard workout'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Resume'),
          ),
        ],
      ),
    );
    if (resume == false &&
        mounted &&
        await confirm(
          context,
          'Discard saved workout?',
          'This workout has not been added to history.',
        )) {
      await c.discard();
    }
    await c.restoreRestAlert();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      c.data.active?.plan.title ?? 'Current session',
      'Your sessions',
      'Your progress',
      'Exercise library',
      'Settings',
    ];
    final subtitles = [
      'READY WHEN YOU ARE',
      'TRAINING PLANS',
      'CONSISTENCY BUILDS',
      'MOVE WITH INTENTION',
      'MAKE IT YOURS',
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: lime,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: ink, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titles[tab],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    tab == 0 && c.data.active != null
                        ? dayLabel(DateTime.now()).toUpperCase()
                        : subtitles[tab],
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (c.storageError != null)
              MaterialBanner(
                content: Text(c.storageError!),
                actions: [
                  TextButton(onPressed: c.save, child: const Text('Retry')),
                ],
              ),
            Expanded(
              child: IndexedStack(
                index: tab,
                children: [
                  current(),
                  sessions(),
                  HistoryView(c: c),
                  ExerciseLibrary(c: c),
                  SettingsView(c: c),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 76,
        selectedIndex: tab,
        indicatorColor: lime,
        onDestinationSelected: (i) => setState(() => tab = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.play_circle_outline),
            label: 'Current',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center),
            label: 'Sessions',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Exercises',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Future<void> start(Plan? p) async {
    await c.start(p);
    if (mounted) setState(() => tab = 0);
  }

  Future<void> editPlan([Plan? p]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TemplateEditor(c: c, original: p),
      ),
    );
    if (mounted) setState(() {});
  }

  Widget current() {
    final active = c.data.active;
    if (active != null) return live(active);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
      children: [
        const Text(
          'Let’s get stronger.',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        gap(4),
        const Text('Pick a plan or start fresh.'),
        Section(
          'Your saved sessions',
          trailing: TextButton(
            onPressed: () => setState(() => tab = 1),
            child: const Text('See all →'),
          ),
        ),
        for (final p in c.data.plans) ...[
          planCard(
            p,
            () => setState(() => selected = selected == p.id ? null : p.id),
            selected == p.id,
          ),
          if (selected == p.id) ...[
            gap(8),
            action('Start session', () => start(p), limeStyle: true),
          ],
          gap(8),
        ],
        gap(12),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              backgroundColor: lime,
              child: Icon(Icons.add, color: green),
            ),
            title: const Text(
              'Start an empty session',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('Build a workout as you go'),
            onTap: () => start(null),
          ),
        ),
        if (c.data.plans.isEmpty)
          TextButton(
            onPressed: () => editPlan(),
            child: const Text('Create your first plan'),
          ),
      ],
    );
  }

  Widget planCard(Plan p, VoidCallback tap, [bool chosen = false]) => Material(
    color: green,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 80),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: chosen ? Border.all(color: lime, width: 2) : null,
        ),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: lime,
              foregroundColor: green,
              child: Icon(Icons.north_east),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  gap(4),
                  Text(
                    '${p.exerciseCount} exercises · ${p.entries.fold<int>(0, (n, e) => n + e.sets.length)} sets',
                    style: const TextStyle(
                      color: Color(0xFFCFD8D1),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              chosen ? Icons.check_circle : Icons.chevron_right,
              color: lime,
            ),
          ],
        ),
      ),
    ),
  );
  Widget sessions() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text('Repeat what works. Edit anytime.'),
      gap(20),
      action(
        'Create a session',
        () => editPlan(),
        icon: Icons.add,
        limeStyle: true,
      ),
      Section('Saved plans', trailing: Text('${c.data.plans.length}')),
      for (final p in c.data.plans) ...[
        planCard(
          p,
          () => showModalBottomSheet(
            context: context,
            showDragHandle: true,
            builder: (ctx) => SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      p.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    gap(),
                    action('Edit template', () {
                      Navigator.pop(ctx);
                      editPlan(p);
                    }, icon: Icons.edit_outlined),
                    gap(),
                    action(
                      c.data.active == null
                          ? 'Start session'
                          : 'Resume current workout',
                      () {
                        Navigator.pop(ctx);
                        if (c.data.active == null) {
                          start(p);
                        } else {
                          setState(() => tab = 0);
                        }
                      },
                      icon: Icons.play_arrow,
                      limeStyle: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        gap(),
      ],
    ],
  );
  Widget live(Workout w) {
    final remaining = w.restRemaining(DateTime.now());
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: green,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SESSION TIME',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    clock(w.seconds),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'IN PROGRESS',
                    style: TextStyle(
                      color: lime,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  gap(4),
                  Text(
                    '${w.completedExercises} / ${w.plan.exerciseCount} EXERCISES',
                    style: const TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (w.restUntil != null) ...[
          gap(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      remaining > 0
                          ? 'Rest · ${clock(remaining)}'
                          : 'Rest complete — next set',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Change rest duration',
                    onPressed: () async {
                      final s = await durationInput(
                        context,
                        'Rest duration',
                        remaining > 0 ? remaining : c.settings.rest,
                        min: 1,
                      );
                      if (s != null) await c.startRest(s);
                    },
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  TextButton(
                    onPressed: c.skipRest,
                    child: Text(remaining > 0 ? 'Skip' : 'Done'),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (c.alertMessage != null) ...[
          gap(),
          Text(c.alertMessage!, style: const TextStyle(fontSize: 12)),
          TextButton(
            onPressed: () {
              c.alertMessage = null;
              c.save();
            },
            child: const Text('Dismiss'),
          ),
        ],
        const Section('Workout'),
        for (int i = 0; i < w.plan.entries.length; i++) ...[
          EntryCard(
            key: ValueKey(w.plan.entries[i]),
            c: c,
            entry: w.plan.entries[i],
            index: i,
            live: true,
            onChanged: c.save,
            onRemove: () {
              w.plan.entries.removeAt(i);
              c.save();
            },
            onMove: i == 0
                ? null
                : () {
                    final e = w.plan.entries.removeAt(i);
                    w.plan.entries.insert(i - 1, e);
                    c.save();
                  },
          ),
          gap(),
        ],
        action('Add exercise', () async {
          final e = await pickExercise(context, c);
          if (e != null) {
            w.plan.entries.add(entryFor(e, c.settings.rest));
            await c.save();
          }
        }, icon: Icons.add),
        gap(),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => addBreak(context, w.plan, c, c.save),
                icon: const Icon(Icons.timer_outlined),
                label: const Text('Add break'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: action(
                'Finish session',
                () => finish(w),
                icon: Icons.check,
                limeStyle: true,
              ),
            ),
          ],
        ),
        gap(),
        TextButton(
          onPressed: () async {
            if (await confirm(
              context,
              'Discard workout?',
              'All progress in this workout will be discarded.',
            )) {
              await c.discard();
            }
          },
          child: const Text('Discard workout'),
        ),
      ],
    );
  }

  Future<void> finish(Workout w) async {
    if (w.completedSets.isEmpty) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No completed sets yet'),
          content: const Text(
            'Check off a set to save a workout, or discard this session.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Continue workout'),
            ),
          ],
        ),
      );
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Finish session?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${w.completedExercises} exercises · ${w.completedSets.length} completed sets\n${number(displayWeight(w.volume, c.settings.pounds))} ${c.settings.unit} lifted',
            ),
            if (w.modified) ...[
              gap(),
              Text('Your edits can replace “${w.plan.title}”.'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Continue'),
          ),
          if (w.modified)
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'update'),
              child: const Text('Update template'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'keep'),
            child: Text(w.modified ? 'Keep original' : 'Save workout'),
          ),
        ],
      ),
    );
    if (choice == null) return;
    final saved = await c.finish(updateTemplate: choice == 'update');
    if (mounted && saved != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorkoutDetails(c: c, w: saved, summary: true),
        ),
      );
    }
  }
}

WorkoutEntry entryFor(Exercise e, int rest) => WorkoutEntry(
  type: e.type,
  exerciseId: e.id,
  name: e.name,
  muscles: List.from(e.muscles),
  sets: [
    WorkoutSet(rest: rest),
    WorkoutSet(rest: rest),
    WorkoutSet(rest: rest),
  ],
);
Future<void> addBreak(
  BuildContext context,
  Plan plan,
  GymController c,
  Future<void> Function() changed,
) async {
  final seconds = await durationInput(
    context,
    'Break between exercises',
    c.settings.rest,
    min: 1,
  );
  if (seconds == null) return;
  plan.entries.add(
    WorkoutEntry(
      exerciseId: 'break-${newId()}',
      name: 'Break',
      muscles: [],
      sets: [],
      breakSeconds: seconds,
    ),
  );
  await changed();
}

class EntryCard extends StatelessWidget {
  final GymController c;
  final WorkoutEntry entry;
  final int index;
  final bool live;
  final Future<void> Function() onChanged;
  final VoidCallback onRemove;
  final VoidCallback? onMove;
  const EntryCard({
    super.key,
    required this.c,
    required this.entry,
    required this.index,
    this.live = false,
    required this.onChanged,
    required this.onRemove,
    this.onMove,
  });
  @override
  Widget build(BuildContext context) {
    if (entry.breakSeconds != null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.timer_outlined),
          title: Text('Break · ${clock(entry.breakSeconds!)}'),
          onTap: () async {
            final s = await durationInput(
              context,
              'Break duration',
              entry.breakSeconds!,
              min: 1,
            );
            if (s != null) {
              entry.breakSeconds = s;
              await onChanged();
            }
          },
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (live)
                IconButton(
                  tooltip: 'Start break',
                  onPressed: () => c.startRest(entry.breakSeconds!),
                  icon: const Icon(Icons.play_arrow),
                ),
              IconButton(
                tooltip: 'Remove break',
                onPressed: onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: lime,
                  foregroundColor: green,
                  child: Text(
                    '${index + 1}'.padLeft(2, '0'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${entry.type.label} · ${entry.muscles.join(' · ')}'
                            .toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Exercise options',
                  onSelected: (s) async {
                    if (s == 'remove') {
                      onRemove();
                    } else if (s == 'up') {
                      onMove?.call();
                    } else {
                      final notes = await textInput(
                        context,
                        'Exercise notes',
                        initial: entry.notes,
                        multiline: true,
                      );
                      if (notes != null) {
                        entry.notes = notes;
                        await onChanged();
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'notes',
                      child: Text('Edit notes'),
                    ),
                    if (onMove != null)
                      const PopupMenuItem(value: 'up', child: Text('Move up')),
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove exercise'),
                    ),
                  ],
                ),
              ],
            ),
            if (entry.notes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(entry.notes, style: const TextStyle(fontSize: 12)),
              ),
            gap(10),
            Row(
              children: [
                const SizedBox(width: 28),
                Expanded(
                  child: Center(
                    child: Text(
                      entry.type == ExerciseType.strength
                          ? 'REPS'
                          : 'TIME (m:ss)',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      entry.type == ExerciseType.treadmill
                          ? 'INCLINE (%)'
                          : entry.type == ExerciseType.bike
                          ? 'RESISTANCE'
                          : 'WEIGHT (${c.settings.unit})',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (live)
                  const SizedBox(
                    width: 48,
                    child: Center(
                      child: Text(
                        'DONE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 40),
              ],
            ),
            for (int i = 0; i < entry.sets.length; i++) ...[
              gap(4),
              Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Expanded(
                    child: InlineSetValue(
                      key: ObjectKey(entry.sets[i]),
                      value: entry.type == ExerciseType.strength
                          ? '${entry.sets[i].reps}'
                          : '${entry.sets[i].seconds ~/ 60}:${(entry.sets[i].seconds % 60).toString().padLeft(2, '0')}',
                      duration: entry.type != ExerciseType.strength,
                      positiveInteger: true,
                      onValue: (v) {
                        if (entry.type == ExerciseType.strength) {
                          entry.sets[i].reps = v.toInt();
                        } else {
                          entry.sets[i].seconds = v.toInt();
                        }
                        onChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InlineSetValue(
                      key: ValueKey(
                        '${identityHashCode(entry.sets[i])}-${c.settings.pounds}',
                      ),
                      value: number(
                        entry.type == ExerciseType.treadmill
                            ? entry.sets[i].incline
                            : entry.type == ExerciseType.bike
                            ? entry.sets[i].resistance
                            : displayWeight(
                                entry.sets[i].kg,
                                c.settings.pounds,
                              ),
                      ),
                      onValue: (v) {
                        if (entry.type == ExerciseType.treadmill) {
                          entry.sets[i].incline = v;
                        } else if (entry.type == ExerciseType.bike) {
                          entry.sets[i].resistance = v;
                        } else {
                          entry.sets[i].kg = canonicalWeight(
                            v,
                            c.settings.pounds,
                          );
                        }
                        onChanged();
                      },
                    ),
                  ),
                  if (live)
                    SizedBox(
                      width: 48,
                      child: Checkbox(
                        value: entry.sets[i].done,
                        semanticLabel: 'Complete ${entry.name} set ${i + 1}',
                        onChanged: (_) => c.toggleSet(entry, i),
                      ),
                    ),
                  if (entry.sets.length > 1)
                    SizedBox(
                      width: 40,
                      child: IconButton(
                        tooltip: 'Remove set ${i + 1}',
                        onPressed: entry.sets.length > 1
                            ? () {
                                entry.sets.removeAt(i);
                                onChanged();
                              }
                            : null,
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                      ),
                    ),
                ],
              ),
              if (!entry.type.cardio && i < entry.sets.length - 1)
                TextButton.icon(
                  style: TextButton.styleFrom(minimumSize: const Size(0, 38)),
                  onPressed: () async {
                    if (live) {
                      await c.startRest(entry.sets[i].rest);
                    } else {
                      final rest = await durationInput(
                        context,
                        'Rest after set ${i + 1}',
                        entry.sets[i].rest,
                      );
                      if (rest != null) {
                        entry.sets[i].rest = rest;
                        await onChanged();
                      }
                    }
                  },
                  icon: Icon(
                    live ? Icons.play_arrow : Icons.timer_outlined,
                    size: 16,
                  ),
                  label: Text(
                    '${live ? 'Start break' : 'Rest'} · ${clock(entry.sets[i].rest)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
            ],
            gap(8),
            OutlinedButton.icon(
              onPressed: () {
                final last = entry.sets.last;
                entry.sets.add(
                  WorkoutSet(
                    reps: last.reps,
                    kg: last.kg,
                    rest: last.rest,
                    seconds: last.seconds,
                    incline: last.incline,
                    resistance: last.resistance,
                  ),
                );
                onChanged();
              },
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add set'),
            ),
          ],
        ),
      ),
    );
  }
}

class TemplateEditor extends StatefulWidget {
  final GymController c;
  final Plan? original;
  const TemplateEditor({super.key, required this.c, this.original});
  @override
  State<TemplateEditor> createState() => _TemplateEditorState();
}

class _TemplateEditorState extends State<TemplateEditor> {
  late Plan draft;
  late TextEditingController title, description;
  late String initial;
  bool leave = false;
  @override
  void initState() {
    super.initState();
    draft =
        widget.original?.copy() ?? Plan(id: newId(), title: '', entries: []);
    initial = draft.signature;
    title = TextEditingController(text: draft.title);
    description = TextEditingController(text: draft.description);
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }

  void sync() {
    draft.title = title.text.trim();
    draft.description = description.text.trim();
  }

  Future<void> changed() async {
    setState(() {});
  }

  Future<void> exit() async {
    sync();
    if (draft.signature != initial &&
        !await confirm(
          context,
          'Discard changes?',
          'Your template changes have not been saved.',
        )) {
      return;
    }
    if (mounted) {
      setState(() => leave = true);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: leave,
    onPopInvokedWithResult: (popped, result) {
      if (!popped) exit();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: exit),
        title: Text(widget.original == null ? 'New session' : 'Edit session'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: title,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'e.g. Upper Body A',
              ),
            ),
            gap(),
            TextField(
              controller: description,
              maxLength: 1000,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Add a short note',
              ),
            ),
            Section(
              'Exercises',
              trailing: Text('${draft.exerciseCount} added'),
            ),
            for (int i = 0; i < draft.entries.length; i++) ...[
              EntryCard(
                key: ValueKey(draft.entries[i]),
                c: widget.c,
                entry: draft.entries[i],
                index: i,
                onChanged: changed,
                onRemove: () => setState(() => draft.entries.removeAt(i)),
                onMove: i == 0
                    ? null
                    : () => setState(() {
                        final e = draft.entries.removeAt(i);
                        draft.entries.insert(i - 1, e);
                      }),
              ),
              gap(),
            ],
            action('Add exercise', () async {
              final e = await pickExercise(context, widget.c);
              if (e != null) {
                setState(
                  () => draft.entries.add(entryFor(e, widget.c.settings.rest)),
                );
              }
            }, icon: Icons.add),
            gap(),
            OutlinedButton.icon(
              onPressed: () => addBreak(context, draft, widget.c, changed),
              icon: const Icon(Icons.timer_outlined),
              label: const Text('Add break'),
            ),
            gap(24),
            action(
              'Save session',
              () async {
                sync();
                if (draft.title.isEmpty || draft.exerciseCount == 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Add a title and at least one exercise.'),
                    ),
                  );
                  return;
                }
                final index = widget.c.data.plans.indexWhere(
                  (p) => p.id == draft.id,
                );
                if (index < 0) {
                  widget.c.data.plans.add(draft);
                } else {
                  widget.c.data.plans[index] = draft;
                }
                await widget.c.save();
                if (context.mounted) {
                  setState(() => leave = true);
                  Navigator.pop(context);
                }
              },
              icon: Icons.check,
              limeStyle: true,
            ),
            TextButton(onPressed: exit, child: const Text('Discard')),
            if (widget.original != null)
              TextButton(
                onPressed: () async {
                  if (await confirm(
                    context,
                    'Delete template?',
                    'Saved workouts will stay in history.',
                    yes: 'Delete',
                  )) {
                    widget.c.data.plans.removeWhere((p) => p.id == draft.id);
                    await widget.c.save();
                    if (context.mounted) {
                      setState(() => leave = true);
                      Navigator.pop(context);
                    }
                  }
                },
                child: const Text('Delete template'),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<Exercise?> pickExercise(BuildContext context, GymController c) =>
    Navigator.push<Exercise>(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Add exercise')),
          body: SafeArea(child: ExerciseLibrary(c: c, picking: true)),
        ),
      ),
    );

class ExerciseLibrary extends StatefulWidget {
  final GymController c;
  final bool picking;
  const ExerciseLibrary({super.key, required this.c, this.picking = false});
  @override
  State<ExerciseLibrary> createState() => _ExerciseLibraryState();
}

class _ExerciseLibraryState extends State<ExerciseLibrary> {
  String query = '';
  String? muscle;
  @override
  Widget build(BuildContext context) {
    final list = widget.c.data.exercises
        .where(
          (e) =>
              e.name.toLowerCase().contains(query.toLowerCase()) &&
              (muscle == null || e.muscles.contains(muscle)),
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          onChanged: (s) => setState(() => query = s),
          decoration: const InputDecoration(
            hintText: 'Search exercises',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const Section('Muscle group'),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: muscle == null,
              onSelected: (_) => setState(() => muscle = null),
            ),
            for (final m in widget.c.data.muscles)
              ChoiceChip(
                label: Text(m),
                selected: muscle == m,
                onSelected: (_) =>
                    setState(() => muscle = muscle == m ? null : m),
              ),
          ],
        ),
        Section(
          '${list.length} exercises',
          trailing: TextButton.icon(
            onPressed: create,
            icon: const Icon(Icons.add),
            label: const Text('Add new'),
          ),
        ),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No exercises found. Try another search or create one.',
            ),
          ),
        for (final e in list) ...[
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              title: Text(
                e.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text('${e.type.label} · ${e.muscles.join(' · ')}'),
              trailing: Icon(widget.picking ? Icons.add : Icons.chevron_right),
              onTap: () {
                if (widget.picking) {
                  Navigator.pop(context, e);
                } else {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(e.name),
                      content: Text(
                        '${e.muscles.join(' · ')}\n\n${e.description}',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                }
              },
            ),
          ),
          gap(8),
        ],
      ],
    );
  }

  Future<void> create() async {
    final exercise = await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(builder: (_) => ExerciseEditor(c: widget.c)),
    );
    if (!mounted) return;
    if (exercise != null && widget.picking) {
      Navigator.pop(context, exercise);
    } else {
      setState(() {});
    }
  }
}

class ExerciseEditor extends StatefulWidget {
  final GymController c;
  const ExerciseEditor({super.key, required this.c});
  @override
  State<ExerciseEditor> createState() => _ExerciseEditorState();
}

class _ExerciseEditorState extends State<ExerciseEditor> {
  final name = TextEditingController(), description = TextEditingController();
  final selected = <String>{};
  late List<String> muscles;
  bool leave = false;
  ExerciseType type = ExerciseType.strength;
  String? error;
  @override
  void initState() {
    super.initState();
    muscles = List.from(widget.c.data.muscles);
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> exit() async {
    if ((name.text.isNotEmpty ||
            description.text.isNotEmpty ||
            selected.isNotEmpty) &&
        !await confirm(
          context,
          'Discard exercise?',
          'Your new exercise has not been saved.',
        )) {
      return;
    }
    if (mounted) {
      setState(() => leave = true);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: leave,
    onPopInvokedWithResult: (popped, result) {
      if (!popped) exit();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: exit),
        title: const Text('New exercise'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Section('Name'),
            TextField(
              controller: name,
              maxLength: 100,
              decoration: InputDecoration(
                hintText: 'e.g. Landmine press',
                errorText: error,
              ),
            ),
            DropdownButtonFormField<ExerciseType>(
              initialValue: type,
              decoration: const InputDecoration(labelText: 'Exercise type'),
              items: ExerciseType.values
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                  .toList(),
              onChanged: (v) => setState(() => type = v!),
            ),
            const Section('How to perform'),
            TextField(
              controller: description,
              maxLength: 1000,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Exercise description',
              ),
            ),
            const Section('Target muscle group'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in muscles)
                  FilterChip(
                    label: Text(m),
                    selected: selected.contains(m),
                    onSelected: (yes) => setState(() {
                      if (yes) {
                        selected.add(m);
                      } else {
                        selected.remove(m);
                      }
                    }),
                  ),
                ActionChip(
                  label: const Text('+ Add group'),
                  onPressed: () async {
                    final s = await textInput(context, 'New muscle group');
                    if (s != null && s.isNotEmpty) {
                      final existing = muscles
                          .where((m) => m.toLowerCase() == s.toLowerCase())
                          .firstOrNull;
                      setState(() {
                        if (existing == null) muscles.add(s);
                        selected.add(existing ?? s);
                      });
                    }
                  },
                ),
              ],
            ),
            gap(24),
            action(
              'Save exercise',
              () async {
                final title = name.text.trim();
                if (title.isEmpty || selected.isEmpty) {
                  setState(
                    () => error =
                        'Enter a name and choose at least one muscle group.',
                  );
                  return;
                }
                if (widget.c.data.exercises.any(
                  (e) => e.name.toLowerCase() == title.toLowerCase(),
                )) {
                  setState(
                    () => error = 'An exercise with this name already exists.',
                  );
                  return;
                }
                final e = Exercise(
                  id: newId(),
                  type: type,
                  name: title,
                  description: description.text.trim(),
                  muscles: selected.toList(),
                );
                widget.c.data.exercises.add(e);
                for (final m in selected) {
                  if (!widget.c.data.muscles.contains(m)) {
                    widget.c.data.muscles.add(m);
                  }
                }
                await widget.c.save();
                if (context.mounted) {
                  setState(() => leave = true);
                  Navigator.pop(context, e);
                }
              },
              icon: Icons.check,
              limeStyle: true,
            ),
          ],
        ),
      ),
    ),
  );
}

class HistoryView extends StatefulWidget {
  final GymController c;
  const HistoryView({super.key, required this.c});
  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? selected;
  bool calendar = true;
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final workouts = c.data.history
        .where((w) => selected == null || sameDay(w.finished!, selected!))
        .toList();
    final monthCount = c.data.history
        .where(
          (w) =>
              w.finished!.year == month.year &&
              w.finished!.month == month.month,
        )
        .length;
    final monday = DateTime.now().subtract(
      Duration(days: DateTime.now().weekday - 1),
    );
    final weekStart = DateTime(monday.year, monday.month, monday.day);
    final weekCount = c.data.history
        .where((w) => !w.finished!.isBefore(weekStart))
        .length;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = month.weekday - 1;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'This week: $weekCount / ${c.settings.goal} sessions',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              tooltip: calendar ? 'Show list only' : 'Show calendar',
              onPressed: () => setState(() => calendar = !calendar),
              icon: Icon(
                calendar
                    ? Icons.view_list_outlined
                    : Icons.calendar_month_outlined,
              ),
            ),
          ],
        ),
        if (calendar)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous month',
                        onPressed: () => setState(() {
                          month = DateTime(month.year, month.month - 1);
                          selected = null;
                        }),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '${const ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][month.month - 1]} ${month.year}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        onPressed: () => setState(() {
                          month = DateTime(month.year, month.month + 1);
                          selected = null;
                        }),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      for (final d in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                        Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  gap(8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisExtent: 48,
                        ),
                    itemCount: ((offset + days + 6) ~/ 7) * 7,
                    itemBuilder: (ctx, i) {
                      final n = i - offset + 1;
                      if (n < 1 || n > days) return const SizedBox.shrink();
                      final date = DateTime(month.year, month.month, n);
                      final marked = c.data.history.any(
                        (w) => sameDay(w.finished!, date),
                      );
                      final chosen =
                          selected != null && sameDay(selected!, date);
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () =>
                            setState(() => selected = chosen ? null : date),
                        child: Container(
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: chosen
                                ? green
                                : marked
                                ? lime
                                : null,
                            borderRadius: BorderRadius.circular(12),
                            border: sameDay(date, DateTime.now())
                                ? Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  )
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              '$n${marked ? ' •' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: marked
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: chosen
                                    ? Colors.white
                                    : marked
                                    ? ink
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  gap(8),
                  Text(
                    '$monthCount sessions this month',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        Section(
          selected == null ? 'Recent sessions' : dayLabel(selected!),
          trailing: selected == null
              ? null
              : TextButton(
                  onPressed: () => setState(() => selected = null),
                  child: const Text('Show all'),
                ),
        ),
        if (workouts.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Your completed workouts will appear here.'),
            ),
          ),
        for (final w in workouts) ...[
          Card(
            child: ListTile(
              title: Text(
                w.plan.title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${dayLabel(w.finished!)} · ${clock(w.seconds)} · ${w.completedExercises} exercises',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WorkoutDetails(c: c, w: w),
                ),
              ),
            ),
          ),
          gap(8),
        ],
        const Section('Personal bests'),
        if (c.records.isEmpty)
          const Text('Complete sets to start building your records.'),
        for (final r in c.records.values) ...[
          Card(
            child: ListTile(
              title: Text(
                r.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(dayLabel(r.date)),
              trailing: Text(
                '${number(displayWeight(r.kg, c.settings.pounds))} ${c.settings.unit}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          gap(8),
        ],
      ],
    );
  }
}

class WorkoutDetails extends StatelessWidget {
  final GymController c;
  final Workout w;
  final bool summary;
  const WorkoutDetails({
    super.key,
    required this.c,
    required this.w,
    this.summary = false,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(summary ? 'Session complete' : w.plan.title),
      actions: [
        IconButton(
          tooltip: 'Delete workout',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (!await confirm(
              context,
              'Delete workout?',
              'This workout will be removed from history and personal bests.',
              yes: 'Delete',
            )) {
              return;
            }
            c.data.history.removeWhere((item) => item.id == w.id);
            await c.save();
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ],
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (summary) ...[
            const Icon(Icons.check_circle, color: green, size: 64),
            gap(),
            const Text(
              'Strong work. You showed up.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            gap(24),
          ],
          Text(
            dayLabel(w.finished!),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          gap(),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: green,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Text(
                  clock(w.seconds),
                  style: const TextStyle(
                    color: lime,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Text(
                  'TOTAL TIME',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                gap(16),
                Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    stat('${w.completedExercises}', 'EXERCISES'),
                    stat('${w.completedSets.length}', 'SETS'),
                    stat(
                      number(displayWeight(w.volume, c.settings.pounds)),
                      '${c.settings.unit.toUpperCase()} LIFTED',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Section('Today’s work'),
          for (final e in w.plan.entries.where(
            (e) => e.sets.any((s) => s.done),
          )) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    if (e.notes.isNotEmpty) ...[gap(6), Text(e.notes)],
                    gap(),
                    for (final s in e.sets.where((s) => s.done))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          e.type == ExerciseType.strength
                              ? '${s.reps} reps × ${number(displayWeight(s.kg, c.settings.pounds))} ${c.settings.unit}'
                              : '${clock(s.seconds)} · ${e.type == ExerciseType.treadmill
                                    ? '${number(s.incline)}% incline'
                                    : e.type == ExerciseType.bike
                                    ? 'Level ${number(s.resistance)}'
                                    : '${number(displayWeight(s.kg, c.settings.pounds))} ${c.settings.unit}'}',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            gap(),
          ],
          if (summary)
            action(
              'Done',
              () => Navigator.pop(context),
              icon: Icons.check,
              limeStyle: true,
            ),
        ],
      ),
    ),
  );
  Widget stat(String n, String label) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        n,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
    ],
  );
}

class SettingsView extends StatelessWidget {
  final GymController c;
  const SettingsView({super.key, required this.c});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text('A training space that feels like you.'),
      const Section('Appearance'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Theme',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              gap(),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: {c.settings.dark},
                onSelectionChanged: (s) {
                  c.settings.dark = s.first;
                  c.save();
                },
              ),
            ],
          ),
        ),
      ),
      const Section('Training'),
      Card(
        child: Column(
          children: [
            ListTile(
              title: const Text('Weight units'),
              subtitle: Text(
                c.settings.pounds ? 'Pounds (lb)' : 'Kilograms (kg)',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final pounds = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => SimpleDialog(
                    title: const Text('Weight units'),
                    children: [
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('Kilograms (kg)'),
                        ),
                      ),
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text('Pounds (lb)'),
                        ),
                      ),
                    ],
                  ),
                );
                if (pounds != null) {
                  c.settings.pounds = pounds;
                  await c.save();
                }
              },
            ),
            const Divider(height: 1),
            ListTile(
              title: const Text('Default rest timer'),
              subtitle: Text('${c.settings.rest} seconds'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final n = await durationInput(
                  context,
                  'Default rest timer',
                  c.settings.rest,
                  min: 1,
                );
                if (n != null) {
                  c.settings.rest = n;
                  await c.save();
                }
              },
            ),
            const Divider(height: 1),
            ListTile(
              title: const Text('Weekly goal'),
              subtitle: Text('${c.settings.goal} sessions'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final text = await textInput(
                  context,
                  'Weekly goal (1–14 sessions)',
                  initial: '${c.settings.goal}',
                );
                if (text == null) return;
                final n = int.tryParse(text);
                if (n != null && n >= 1 && n <= 14) {
                  c.settings.goal = n;
                  await c.save();
                } else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a goal from 1 to 14 sessions.'),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
      const Section('About'),
      const Card(
        child: ListTile(
          title: Text('GymApp'),
          subtitle: Text(
            'English · Offline on this phone\nYour workouts are saved automatically.',
          ),
        ),
      ),
      gap(24),
      const Text(
        'Rest starts automatically when you complete a set, except for the last set of each exercise. Use Add break for rest between exercises.',
        style: TextStyle(fontSize: 12),
      ),
    ],
  );
}

class InlineSetValue extends StatefulWidget {
  final String value;
  final bool duration, positiveInteger;
  final ValueChanged<double> onValue;
  const InlineSetValue({
    super.key,
    required this.value,
    this.duration = false,
    this.positiveInteger = false,
    required this.onValue,
  });
  @override
  State<InlineSetValue> createState() => _InlineSetValueState();
}

class _InlineSetValueState extends State<InlineSetValue> {
  late final TextEditingController text = TextEditingController(
    text: widget.value,
  );
  final focus = FocusNode();
  String? error;
  @override
  void initState() {
    super.initState();
    focus.addListener(() {
      if (!focus.hasFocus) commit();
    });
  }

  void commit() {
    final raw = text.text.replaceAll(',', '.');
    double? value;
    if (widget.duration) {
      final parts = raw.split(':');
      if (parts.length == 2) {
        final m = int.tryParse(parts[0]), sec = int.tryParse(parts[1]);
        if (m != null && m >= 0 && sec != null && sec >= 0 && sec < 60) {
          value = (m * 60 + sec).toDouble();
        }
      }
    } else {
      value = double.tryParse(raw);
    }
    final valid =
        value != null &&
        value.isFinite &&
        value >= 0 &&
        (!widget.positiveInteger ||
            (value > 0 && value == value.roundToDouble()));
    setState(
      () => error = valid
          ? null
          : widget.duration
          ? 'Use m:ss'
          : 'Invalid value',
    );
    if (valid) widget.onValue(value);
  }

  @override
  void didUpdateWidget(covariant InlineSetValue old) {
    super.didUpdateWidget(old);
    if (!focus.hasFocus && error == null) text.text = widget.value;
  }

  @override
  void dispose() {
    focus.dispose();
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: text,
    focusNode: focus,
    textAlign: TextAlign.center,
    keyboardType: widget.duration
        ? TextInputType.datetime
        : const TextInputType.numberWithOptions(decimal: true),
    onTap: () => text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: text.text.length,
    ),
    onChanged: (_) => commit(),
    onSubmitted: (_) => focus.unfocus(),
    decoration: InputDecoration(
      errorText: error,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
    ),
  );
}
