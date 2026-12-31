import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'progress.dart';
import 'reminders.dart';

/// Puts the daily reminders on the phone. A problem here never stops the app.
class Notify {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<bool> _prepare() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    if (_ready) return true;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    return _ready = true;
  }

  /// Asks once for permission. Android remembers the answer.
  static Future<bool> askPermission() async {
    try {
      if (!await _prepare()) return false;
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> plan(Progress progress) async {
    try {
      if (!await _prepare()) return;
      await _plugin.cancelAll();
      if (!progress.reminderOn) return;
      final list = planReminders(
        now: DateTime.now(),
        minuteOfDay: progress.reminderMinute,
        doneToday: progress.doneToday,
        streak: progress.streak,
      );
      for (var i = 0; i < list.length; i++) {
        await _plugin.zonedSchedule(
          id: i,
          title: list[i].title,
          body: list[i].body,
          scheduledDate: tz.TZDateTime.from(list[i].when, tz.UTC),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'daily',
              'Daily reminder',
              channelDescription: 'One reminder a day to study Spanish',
              styleInformation: BigTextStyleInformation(''),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Reminder not planned: $e');
    }
  }
}
