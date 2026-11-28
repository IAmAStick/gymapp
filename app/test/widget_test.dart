import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymapp/controller.dart';
import 'package:gymapp/main.dart';
import 'package:gymapp/models.dart';

import 'support.dart';

void main() {
  testWidgets('start, log, finish and view a workout on Pixel sized screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(448, 998);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = GymController(MemoryRepository(), FakeAlerts(), AppData.seed());
    await tester.pumpWidget(MainApp(controller: c));
    expect(find.text('Let’s get stronger.'), findsOneWidget);
    expect(find.text('Start session'), findsNothing);
    await tester.tap(find.text('Upper Body A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start session'));
    await tester.pumpAndSettle();
    expect(find.text('SESSION TIME'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(c.data.active!.completedSets.length, 1);
    expect(c.data.active!.restUntil, isNotNull);
    await tester.scrollUntilVisible(
      find.text('Finish session'),
      700,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save workout'));
    await tester.pumpAndSettle();
    expect(find.text('Session complete'), findsOneWidget);
    expect(c.data.history.length, 1);
    expect(c.data.active, isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('create a template, add an exercise, and save it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(448, 998);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = GymController(MemoryRepository(), FakeAlerts(), AppData.seed());
    await tester.pumpWidget(MainApp(controller: c));
    await tester.tap(find.text('Sessions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a session'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Test plan');
    await tester.tap(find.text('Add exercise'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Barbell bench press'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save session'),
      500,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save session'));
    await tester.pumpAndSettle();
    expect(c.data.plans.last.title, 'Test plan');
    expect(c.data.plans.last.entries.length, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('all five tabs render in dark theme on a compact phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = GymController(MemoryRepository(), FakeAlerts(), AppData.seed());
    c.settings.dark = true;
    c.settings.pounds = true;
    await tester.pumpWidget(MainApp(controller: c));
    for (final label in [
      'Sessions',
      'History',
      'Exercises',
      'Settings',
      'Current',
    ]) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: '$label should render without overflow',
      );
    }
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('edit and delete an exercise in the library', (tester) async {
    tester.view.physicalSize = const Size(448, 998);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = GymController(MemoryRepository(), FakeAlerts(), AppData.seed());
    await tester.pumpWidget(MainApp(controller: c));
    await tester.tap(find.text('Exercises').last);
    await tester.pumpAndSettle();

    // Open details and edit Barbell bench press.
    await tester.tap(find.text('Barbell bench press'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit exercise'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Flat bench press');
    await tester.tap(find.text('Save exercise'));
    await tester.pumpAndSettle();

    expect(c.data.exercises.first.name, 'Flat bench press');
    // Existing template snapshot remains unchanged.
    expect(c.data.plans.first.entries.first.name, 'Barbell bench press');

    // Open details and delete the edited exercise.
    await tester.tap(find.text('Flat bench press'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(c.data.exercises.any((e) => e.id == 'exercise-0'), isFalse);
    expect(c.data.plans.first.entries.first.name, 'Barbell bench press');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
