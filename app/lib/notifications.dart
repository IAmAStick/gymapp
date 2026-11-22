import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

abstract class RestAlerts {
  Future<String?> schedule(DateTime deadline);
  Future<void> cancel();
}

class AndroidRestAlerts implements RestAlerts {
  final plugin = FlutterLocalNotificationsPlugin();
  Future<void> initialize() async {
    tzdata.initializeTimeZones();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_gym'),
      ),
    );
  }

  @override
  Future<String?> schedule(DateTime deadline) async {
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()!;
    final permitted = await android.requestNotificationsPermission() ?? false;
    if (!permitted) {
      return 'Allow notifications in Android Settings → Apps → GymApp to hear rest alerts when locked.';
    }
    var exact = await android.canScheduleExactNotifications() ?? false;
    if (!exact) {
      exact = await android.requestExactAlarmsPermission() ?? false;
    }
    // Permission dialogs can outlast the countdown on first use.
    if (!deadline.isAfter(DateTime.now())) {
      await plugin.show(
        id: 1,
        title: 'Rest complete',
        body: 'Ready for your next set.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'rest_complete',
            'Rest timers',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
      return null;
    }
    await plugin.show(
      id: 2,
      title: 'Rest timer',
      body: 'Time until your next set',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'rest_running',
          'Running rest timer',
          ongoing: true,
          playSound: false,
          enableVibration: false,
          importance: Importance.low,
          when: deadline.millisecondsSinceEpoch,
          usesChronometer: true,
          chronometerCountDown: true,
          visibility: NotificationVisibility.public,
          timeoutAfter: deadline.difference(DateTime.now()).inMilliseconds,
        ),
      ),
    );
    await plugin.zonedSchedule(
      id: 1,
      title: 'Rest complete',
      body: 'Ready for your next set.',
      scheduledDate: tz.TZDateTime.from(deadline, tz.UTC),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'rest_complete',
          'Rest timers',
          channelDescription: 'Alerts when your workout rest ends',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
        ),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return exact
        ? null
        : 'For timely alerts while locked, allow Alarms & reminders in Android Settings → Apps → GymApp. Alerts may otherwise be delayed.';
  }

  @override
  Future<void> cancel() async {
    await plugin.cancel(id: 1);
    await plugin.cancel(id: 2);
  }
}
