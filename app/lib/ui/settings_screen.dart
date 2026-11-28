import 'package:flutter/material.dart';

import '../controller.dart';
import 'theme.dart';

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
