import 'dart:ui' show Color;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../format.dart';
import '../models.dart';
import 'reminders.dart';

/// Weekly lecture reminders plus the timer-end notification.
class NotificationService implements ReminderScheduler {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const String channelId = 'mzakerty_reminders';
  static const int timerNotificationId = 9001;

  static const AndroidNotificationChannel channel = AndroidNotificationChannel(
    channelId,
    'تذكير المحاضرات',
    description: 'تنبيه قبل المحاضرة بالمدة اللي انت مختارها',
    importance: Importance.high,
  );

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      'تذكير المحاضرات',
      channelDescription: 'تنبيه قبل المحاضرة بالمدة اللي انت مختارها',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_notify',
      color: Color(0xFF0E7C86),
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  bool _ready = false;

  @override
  Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Falls back to the default location; reminders still fire weekly.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_notify'),
      ),
    );
    await _android?.createNotificationChannel(channel);
    _ready = true;
  }

  @override
  Future<void> requestPermissions() async {
    final android = _android;
    if (android == null) return;
    await android.requestNotificationsPermission();
  }

  @override
  Future<void> syncLectures(AppData data, Settings settings) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    if (!settings.remindersOn || data.lectures.isEmpty) return;
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final lecture in data.lectures) {
      final lead = settings.leadMinutes;
      var minutes = lecture.startMin - lead;
      var day = lecture.day;
      if (minutes < 0) {
        minutes += 1440;
        day = (day + 6) % 7;
      }
      final when = nextWeekly(day: day, minutesOfDay: minutes);
      try {
        await _plugin.zonedSchedule(
          id: _idFor(lecture.id),
          title: '${data.subjectName(lecture.subjectId)} بعد شوية',
          body: [
            'المحاضرة ${timeLabel(lecture.startMin)}',
            if (lecture.hall.trim().isNotEmpty) lecture.hall.trim(),
          ].join(' · '),
          scheduledDate: when,
          notificationDetails: _details,
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (_) {
        // One bad schedule must not stop the rest.
      }
    }
  }

  @override
  Future<void> scheduleTimerEnd(
    DateTime endAt, {
    required String body,
  }) async {
    if (!_ready) return;
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    await _plugin.zonedSchedule(
      id: timerNotificationId,
      title: 'خلصت الجلسة',
      body: body,
      scheduledDate: tz.TZDateTime.from(endAt, tz.local),
      notificationDetails: _details,
      androidScheduleMode: mode,
    );
  }

  @override
  Future<void> cancelTimerEnd() async {
    if (!_ready) return;
    await _plugin.cancel(id: timerNotificationId);
  }

  /// Next occurrence of [day] (0 = Sunday) at [minutesOfDay] in local time.
  static tz.TZDateTime nextWeekly({
    required int day,
    required int minutesOfDay,
    DateTime? now,
  }) {
    final reference = tz.TZDateTime.from(now ?? DateTime.now(), tz.local);
    var delta = (day % 7) - (reference.weekday % 7);
    if (delta < 0) delta += 7;
    var date = tz.TZDateTime(
      tz.local,
      reference.year,
      reference.month,
      reference.day,
      minutesOfDay ~/ 60,
      minutesOfDay % 60,
    ).add(Duration(days: delta));
    if (!date.isAfter(reference)) {
      date = date.add(const Duration(days: 7));
    }
    return date;
  }

  static int _idFor(String lectureId) {
    var hash = 7;
    for (final unit in lectureId.codeUnits) {
      hash = (hash * 31 + unit) & 0x3fffffff;
    }
    return hash;
  }
}
