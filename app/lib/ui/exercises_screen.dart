import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../controller.dart';
import '../models.dart';
import 'theme.dart';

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
                  _showDetails(e);
                }
              },
            ),
          ),
          gap(8),
        ],
      ],
    );
  }

  Future<void> _showDetails(Exercise e) async {
    final details = [
      '${e.type.label} · ${e.muscles.join(' · ')}',
      if (e.description.isNotEmpty) e.description,
    ].join('\n\n');
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(e.name),
        content: Text(details),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: const Text('Delete'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'edit'),
            child: const Text('Edit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'edit') {
      await edit(e);
    } else if (choice == 'delete') {
      if (await confirm(
        context,
        'Delete exercise?',
        'Saved workouts and templates will keep their existing entries.',
        yes: 'Delete',
      )) {
        widget.c.data.exercises.removeWhere((item) => item.id == e.id);
        await widget.c.save();
        if (mounted) setState(() {});
      }
    }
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

  Future<void> edit(Exercise original) async {
    await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseEditor(c: widget.c, original: original),
      ),
    );
    if (mounted) setState(() {});
  }
}

class ExerciseEditor extends StatefulWidget {
  final GymController c;
  final Exercise? original;
  const ExerciseEditor({super.key, required this.c, this.original});
  @override
  State<ExerciseEditor> createState() => _ExerciseEditorState();
}

class _ExerciseEditorState extends State<ExerciseEditor> {
  late final TextEditingController name, description;
  late final Set<String> selected;
  late List<String> muscles;
  bool leave = false;
  late ExerciseType type;
  String? error;

  bool get isEditing => widget.original != null;

  @override
  void initState() {
    super.initState();
    final original = widget.original;
    name = TextEditingController(text: original?.name ?? '');
    description = TextEditingController(text: original?.description ?? '');
    type = original?.type ?? ExerciseType.strength;
    selected = Set<String>.from(original?.muscles ?? const []);
    muscles = List<String>.from(widget.c.data.muscles);
    for (final m in selected) {
      if (!muscles.contains(m)) muscles.add(m);
    }
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges {
    final original = widget.original;
    if (original == null) {
      return name.text.isNotEmpty ||
          description.text.isNotEmpty ||
          selected.isNotEmpty ||
          type != ExerciseType.strength;
    }
    return name.text.trim() != original.name ||
        description.text.trim() != original.description ||
        type != original.type ||
        !setEquals(selected, original.muscles.toSet());
  }

  Future<void> exit() async {
    if (_hasUnsavedChanges &&
        !await confirm(
          context,
          isEditing ? 'Discard changes?' : 'Discard exercise?',
          isEditing
              ? 'Your exercise changes have not been saved.'
              : 'Your new exercise has not been saved.',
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
        title: Text(isEditing ? 'Edit exercise' : 'New exercise'),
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
                final original = widget.original;
                if (widget.c.data.exercises.any(
                  (e) =>
                      e.id != original?.id &&
                      e.name.toLowerCase() == title.toLowerCase(),
                )) {
                  setState(
                    () => error = 'An exercise with this name already exists.',
                  );
                  return;
                }
                final Exercise saved;
                if (original != null) {
                  original
                    ..name = title
                    ..type = type
                    ..description = description.text.trim()
                    ..muscles = selected.toList();
                  saved = original;
                } else {
                  saved = Exercise(
                    id: newId(),
                    type: type,
                    name: title,
                    description: description.text.trim(),
                    muscles: selected.toList(),
                  );
                  widget.c.data.exercises.add(saved);
                }
                for (final m in selected) {
                  if (!widget.c.data.muscles.contains(m)) {
                    widget.c.data.muscles.add(m);
                  }
                }
                await widget.c.save();
                if (context.mounted) {
                  setState(() => leave = true);
                  Navigator.pop(context, saved);
                }
              },
              icon: Icons.check,
              limeStyle: true,
            ),
            if (isEditing) ...[
              gap(8),
              TextButton(
                onPressed: () async {
                  if (await confirm(
                    context,
                    'Delete exercise?',
                    'Saved workouts and templates will keep their existing entries.',
                    yes: 'Delete',
                  )) {
                    widget.c.data.exercises.removeWhere(
                      (e) => e.id == widget.original!.id,
                    );
                    await widget.c.save();
                    if (context.mounted) {
                      setState(() => leave = true);
                      Navigator.pop(context);
                    }
                  }
                },
                child: const Text('Delete exercise'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
