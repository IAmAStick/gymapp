import 'package:flutter/material.dart';

import 'controller.dart';
import 'notifications.dart';
import 'storage.dart';
import 'screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final repository = await SqliteRepository.open();
    final data = await repository.load();
    final alerts = AndroidRestAlerts();
    String? warning;
    try {
      await alerts.initialize();
    } catch (_) {
      warning = 'Background alerts could not be initialized. Timers will still display in the app.';
    }
    final controller = GymController(repository, alerts, data)
      ..alertMessage = warning;
    runApp(MainApp(controller: controller));
  } catch (_) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'GymApp could not open your saved data. Restart the app to try again. Your data has not been reset.',
                  ),
                  const SizedBox(height: 20),
                  FilledButton(onPressed: main, child: const Text('Retry')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainApp extends StatelessWidget {
  final GymController controller;
  const MainApp({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => MaterialApp(
      title: 'GymApp',
      debugShowCheckedModeBanner: false,
      theme: gymTheme(false),
      darkTheme: gymTheme(true),
      themeMode: controller.settings.dark ? ThemeMode.dark : ThemeMode.light,
      home: GymHome(c: controller),
    ),
  );
}
