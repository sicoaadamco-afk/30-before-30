import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../utilities/id_generator.dart';

/// A reminder to schedule. Kept platform-agnostic so the scheduler logic can
/// be unit tested without the notifications plugin.
class ReminderRequest {
  const ReminderRequest({
    required this.key,
    required this.title,
    required this.body,
    required this.hour,
    required this.minute,
    this.weekday,
    this.dayOfMonth,
    this.date,
  });

  /// Stable key, e.g. `habit:<id>:3`.
  final String key;
  final String title;
  final String body;
  final int hour;
  final int minute;

  /// Repeat weekly on this weekday (1 = Mon).
  final int? weekday;

  /// Repeat monthly on this day.
  final int? dayOfMonth;

  /// One-off reminder on this date (no repeat).
  final DateTime? date;

  int get id => stableHash(key);
}

abstract class ReminderService {
  Future<void> init();
  Future<bool> requestPermission();
  Future<void> replaceAll(List<ReminderRequest> reminders);
  Future<void> cancelAll();
}

/// Does nothing. Used in tests and on unsupported platforms.
class NoopReminderService implements ReminderService {
  final List<ReminderRequest> scheduled = [];
  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> replaceAll(List<ReminderRequest> reminders) async => scheduled
    ..clear()
    ..addAll(reminders);
  @override
  Future<void> cancelAll() async => scheduled.clear();
}

class LocalReminderService implements ReminderService {
  LocalReminderService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'gentle_reminders',
      'Gentle reminders',
      channelDescription: 'Habit, journal and goal reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  @override
  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Manila'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    final granted =
        await android?.requestNotificationsPermission() ??
        await ios?.requestPermissions(alert: true, sound: true, badge: true) ??
        true;
    return granted;
  }

  @override
  Future<void> replaceAll(List<ReminderRequest> reminders) async {
    await init();
    await _plugin.cancelAll();
    for (final r in reminders) {
      final next = _nextInstance(r);
      if (next == null) continue;
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        scheduledDate: next,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: r.date != null
            ? null
            : r.weekday != null
            ? DateTimeComponents.dayOfWeekAndTime
            : r.dayOfMonth != null
            ? DateTimeComponents.dayOfMonthAndTime
            : DateTimeComponents.time,
      );
    }
  }

  tz.TZDateTime? _nextInstance(ReminderRequest r) {
    final now = tz.TZDateTime.now(tz.local);
    if (r.date != null) {
      final at = tz.TZDateTime(tz.local, r.date!.year, r.date!.month, r.date!.day, r.hour, r.minute);
      return at.isAfter(now) ? at : null;
    }
    var at = tz.TZDateTime(tz.local, now.year, now.month, r.dayOfMonth ?? now.day, r.hour, r.minute);
    var guard = 0;
    while ((!at.isAfter(now) || (r.weekday != null && at.weekday != r.weekday)) && guard++ < 400) {
      at = r.dayOfMonth != null
          ? tz.TZDateTime(tz.local, at.year, at.month + 1, r.dayOfMonth!, r.hour, r.minute)
          : at.add(const Duration(days: 1));
    }
    return at;
  }

  @override
  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
