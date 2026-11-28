import 'dart:async';

import 'package:flutter/material.dart';

import '../controller.dart';
import '../models.dart';
import 'entry_card.dart';
import 'exercises_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'template_editor.dart';
import 'theme.dart';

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
