import 'package:flutter/material.dart';

import '../controller.dart';
import '../models.dart';
import 'theme.dart';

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
