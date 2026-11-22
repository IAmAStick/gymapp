# GymApp

A Flutter gym tracker for Android, based on the Penpot training-flow exports in the parent folder. All data is stored locally in SQLite; no account or server is needed.

## Features

- Current workout: select a saved plan or start empty, edit reps/weights/notes, complete sets, add exercises and breaks, and finish or discard.
- Sessions: create, edit, reorder exercises, delete, and start reusable templates. At workout completion, optionally replace an edited template.
- Exercises: searchable starter library, muscle filters, custom exercises, and custom muscle groups.
- History: monthly workout calendar, list, workout details, completed-set volume, personal best weights, and deletion with confirmation.
- Settings: light/dark theme, kg/lb, default rest time, and weekly goal. Interface is English.
- Active workout recovery after restarting. Each edit is saved automatically. Historical workouts retain independent snapshots.

Completing a set automatically starts its configured rest except after the final set in an exercise. Manual break controls can start, change, or skip rest. The default is 90 seconds. Templates can have per-set durations and ordered breaks between exercises. Changing the default applies to newly added exercises.

Android asks for notification permission and Alarms & reminders access when the first timer starts. Allow both for timely sound/vibration while locked. If access is denied, the countdown still works; background alerts may be unavailable or delayed. Android sound, notification, and Do Not Disturb settings still apply.

Weights are stored in kilograms and converted for input/display. Only completed sets count toward workout totals and personal bests. A personal best is the heaviest completed set for an exercise, regardless of reps. Starter templates contain example targets; adjust these before training. History begins empty.

## Develop and check

Flutter SDK: `~/develop/flutter`. Android SDK: `~/Android/Sdk`.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Tests cover unit conversion, timers, workout completion, template updates, historical snapshots and records, SQLite reopening, and the primary workout/template UI flows.

## Install on the Pixel 9 Pro

Enable Developer options → USB debugging, connect by USB, and accept the computer authorization prompt.

```sh
adb devices -l
adb -s <device-id> install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s <device-id> shell am start -n com.ivana.gymapp/.MainActivity
```

Application ID: `com.ivana.gymapp`; launcher name: **GymApp**. Install updates with `-r` using the same signing key to retain local data. The debug APK is for personal testing. The SQLite schema is version 1, stored in `gymapp.db`; future schema changes require a migration. No cloud sync or export is included yet.

## Design

Reference `../app_layout.md`, `../Dimension-Audit.md`, and `../exports/`. Layouts adapt the 393 × 852 design to Android safe areas and scrolling rather than reproducing mock status bars. Manrope is bundled in `assets/fonts/` under the included OFL license. Notifications use flutter_local_notifications 21.x, which supports Android compile SDK 36.


### Exercise logging update

Set values can be edited directly in their rows. New exercise creation offers Strength (reps/weight), Timed hold (duration/weight), Treadmill (duration/incline %) and Stationary bike (duration/resistance level). Enter durations as minutes:seconds. Use separate cardio rows for changes in settings; cardio rows do not trigger automatic rest. Added weight remains compatible with kg/lb. Existing workouts retain their recorded exercise type and values; lifted volume and weight records apply to Strength only.

Rest displays a live countdown in an ongoing Android notification, with the existing end-of-rest alert. A numeric status-bar chip is not currently implemented. On the Pixel 9 Pro, the notification-panel countdown and completion delivery with the screen off were verified.
