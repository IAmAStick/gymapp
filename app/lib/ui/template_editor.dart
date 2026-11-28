import 'package:flutter/material.dart';

import '../controller.dart';
import '../models.dart';
import 'entry_card.dart';
import 'exercises_screen.dart';
import 'theme.dart';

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
