import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shakti/data/services/local_reminder_service.dart';
import 'package:shakti/domain/services/services.dart';
import 'package:timezone/timezone.dart' as tz;

class _Plugin extends Mock implements FlutterLocalNotificationsPlugin {}

void main() {
  setUpAll(() {
    registerFallbackValue(const InitializationSettings());
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(tz.TZDateTime.utc(2026));
    registerFallbackValue(AndroidScheduleMode.inexactAllowWhileIdle);
  });

  late _Plugin plugin;
  late LocalReminderService service;

  setUp(() {
    plugin = _Plugin();
    service = LocalReminderService(plugin);
    when(() => plugin.initialize(settings: any(named: 'settings'))).thenAnswer((_) async => true);
    when(() => plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>())
        .thenReturn(null);
  });

  test('schedules at the absolute instant in UTC, inexact without exact-alarm access', () async {
    when(
      () => plugin.zonedSchedule(
        id: any(named: 'id'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async {});
    final at = DateTime(2026, 12, 11, 22, 30);
    final p = await service.schedule(7, at, title: 'Are you safe?', body: 'b');
    expect(p, ReminderPrecision.inexact);
    final captured = verify(
      () => plugin.zonedSchedule(
        id: 7,
        scheduledDate: captureAny(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Are you safe?',
        body: 'b',
      ),
    ).captured.single as tz.TZDateTime;
    expect(captured.isAtSameMomentAs(at), isTrue);
    expect(captured.location, tz.UTC);
    verify(() => plugin.initialize(settings: any(named: 'settings'))).called(1);
  });

  test('a plugin failure reports off and never throws', () async {
    when(
      () => plugin.zonedSchedule(
        id: any(named: 'id'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenThrow(StateError('no'));
    expect(await service.schedule(1, DateTime(2026), title: 't', body: 'b'), ReminderPrecision.off);
  });

  test('show, cancel and permission without Android are safe', () async {
    when(
      () => plugin.show(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
      ),
    ).thenAnswer((_) async {});
    when(() => plugin.cancel(id: any(named: 'id'))).thenThrow(StateError('x'));
    await service.showNow(3, title: 't', body: 'b');
    await service.cancel(3);
    expect(await service.ensurePermission(), isFalse);
    verify(() => plugin.show(id: 3, title: 't', body: 'b', notificationDetails: any(named: 'notificationDetails')))
        .called(1);
  });
}
