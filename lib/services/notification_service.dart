import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/alarm_item.dart';
import '../models/alarm_sound.dart';

abstract class AlarmScheduler {
  Future<void> init();
  Future<bool> requestPermissions();
  Future<void> scheduleAlarm(AlarmItem alarm);
  Future<void> cancelAlarm(int alarmId);
  Future<void> showTestNotification(AlarmSound sound);
}

class NotificationService implements AlarmScheduler {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermissions() async {
    await init();
    var granted = true;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final notifGranted = await android.requestNotificationsPermission();
        await android.requestExactAlarmsPermission();
        granted = notifGranted ?? true;
      }
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        granted = await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            true;
      }
    }
    return granted;
  }

  NotificationDetails _buildDetails(AlarmSound sound, {bool vibrate = true}) {
    final androidDetails = AndroidNotificationDetails(
      'alarm_channel_${sound.id}',
      'Alarms (${sound.name})',
      channelDescription: 'Scheduled alarm notifications using ${sound.name}',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(sound.rawResourceName),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: vibrate,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  @override
  Future<void> scheduleAlarm(AlarmItem alarm) async {
    await init();
    await cancelAlarm(alarm.id);
    if (!alarm.isEnabled) return;

    final details = _buildDetails(alarm.sound, vibrate: alarm.vibrate);
    final title = alarm.label.trim().isEmpty ? 'Alarm' : alarm.label.trim();
    final body = '${alarm.formattedTime()} • ${alarm.sound.name}';

    if (alarm.repeatDays.isEmpty) {
      final next = alarm.nextTriggerDateTime(DateTime.now());
      final scheduled = tz.TZDateTime.from(next, tz.local);
      await _plugin.zonedSchedule(
        id: alarm.id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: alarm.id.toString(),
      );
      return;
    }

    for (final weekday in alarm.repeatDays) {
      final scheduled = _nextInstanceOfWeekday(
        hour: alarm.hour,
        minute: alarm.minute,
        weekday: weekday,
      );
      await _plugin.zonedSchedule(
        id: alarm.id * 10 + weekday,
        title: title,
        body: '$body (${alarm.repeatSummary})',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: alarm.id.toString(),
      );
    }
  }

  tz.TZDateTime _nextInstanceOfWeekday({
    required int hour,
    required int minute,
    required int weekday,
  }) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    await init();
    await _plugin.cancel(id: alarmId);
    for (var weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(id: alarmId * 10 + weekday);
    }
  }

  @override
  Future<void> showTestNotification(AlarmSound sound) async {
    await init();
    await _plugin.show(
      id: 999999,
      title: 'Alarm Sound Test',
      body: 'Playing ${sound.name}',
      notificationDetails: _buildDetails(sound),
    );
  }
}
