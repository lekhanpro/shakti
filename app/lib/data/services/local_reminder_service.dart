import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../domain/services/services.dart';

/// Scheduled "Are you safe?" reminders through flutter_local_notifications.
///
/// Times are converted to an absolute UTC instant before scheduling, so the
/// device time zone database is never needed (an uninitialised `tz.local`
/// is UTC and would put an India reminder 5.5 hours off). Exact alarms are
/// used only when Android allows them; otherwise the reminder is inexact.
class LocalReminderService implements ReminderService {
  LocalReminderService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _ready;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'shakti_check_in',
      'Check on me',
      channelDescription: 'Scheduled "Are you safe?" check-ins',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.private,
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> _init() => _ready ??= _plugin
      .initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')))
      .then((v) => v ?? false)
      .catchError((Object _) => false);

  @override
  Future<bool> ensurePermission() async {
    try {
      await _init();
      final android = _android;
      if (android == null) return false;
      if (await android.areNotificationsEnabled() ?? false) return true;
      return await android.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<ReminderPrecision> schedule(int id, DateTime at, {required String title, required String body}) async {
    try {
      await _init();
      final android = _android;
      if (android != null && !(await android.areNotificationsEnabled() ?? true)) return ReminderPrecision.off;
      final exact = await android?.canScheduleExactNotifications() ?? false;
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
      );
      return exact ? ReminderPrecision.exact : ReminderPrecision.inexact;
    } catch (e) {
      debugPrint('Reminder not scheduled: $e');
      return ReminderPrecision.off;
    }
  }

  @override
  Future<void> showNow(int id, {required String title, required String body}) async {
    try {
      await _init();
      await _plugin.show(id: id, title: title, body: body, notificationDetails: _details);
    } catch (_) {}
  }

  @override
  Future<void> cancel(int id) async {
    try {
      await _init();
      await _plugin.cancel(id: id);
    } catch (_) {}
  }
}
