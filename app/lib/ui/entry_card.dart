import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controller.dart';
import '../models.dart';
import 'theme.dart';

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
      if (!focus.hasFocus) commit(finalize: true);
    });
  }

  void commit({bool finalize = false}) {
    final raw = text.text.replaceAll(',', '.');
    double? value;
    bool pendingMidTyping = false;
    if (widget.duration) {
      final parts = raw.split(':');
      if (parts.length == 2) {
        final m = int.tryParse(parts[0]), sec = int.tryParse(parts[1]);
        if (m != null && m >= 0 && sec != null && sec >= 0 && sec < 100) {
          if (sec < 60) {
            value = (m * 60 + sec).toDouble();
          } else if (m == 0) {
            // 2-digit seconds (e.g. 90 -> 1:30 on finalize).
            value = sec.toDouble();
            if (finalize) {
              final normalized =
                  '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';
              text.value = TextEditingValue(
                text: normalized,
                selection: TextSelection.collapsed(offset: normalized.length),
              );
            }
          } else if (!finalize) {
            // Allow transient 3+ digit states like 1:90 while typing 19:00.
            pendingMidTyping = true;
          }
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
    final showError =
        !valid && !pendingMidTyping && (!widget.duration || finalize);
    setState(
      () => error = showError
          ? widget.duration
                ? 'Use m:ss'
                : 'Invalid value'
          : null,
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
        ? TextInputType.number
        : const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: widget.duration ? [_DurationInputFormatter()] : null,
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

class _DurationInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^0+'), '');
    final clamped = digits.length > 5
        ? digits.substring(digits.length - 5)
        : digits;
    final padded = clamped.padLeft(3, '0');
    final minutes = padded.substring(0, padded.length - 2);
    final seconds = padded.substring(padded.length - 2);
    final formatted = '$minutes:$seconds';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
