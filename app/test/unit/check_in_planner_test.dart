import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/domain/engines/check_in_planner.dart';
import 'package:shakti/domain/entities/check_in_schedule.dart';

CheckInSchedule _s({
  bool daily = true,
  DateTime? date,
  required DateTime handledUntil,
  int grace = 10,
  bool enabled = true,
}) => CheckInSchedule(
  id: 'a',
  hour: 22,
  minute: 30,
  daily: daily,
  date: date,
  graceMinutes: grace,
  enabled: enabled,
  handledUntil: handledUntil,
);

void main() {
  final created = DateTime(2026, 12, 10, 18);

  group('daily', () {
    final s = _s(handledUntil: created);

    test('upcoming before the time', () {
      final st = CheckInPlanner.status(s, DateTime(2026, 12, 10, 22, 29));
      expect(st.phase, CheckInPhase.upcoming);
      expect(st.due, DateTime(2026, 12, 10, 22, 30));
    });

    test('awaiting from the due minute until grace ends', () {
      expect(CheckInPlanner.status(s, DateTime(2026, 12, 10, 22, 30)).phase, CheckInPhase.awaiting);
      expect(CheckInPlanner.status(s, DateTime(2026, 12, 10, 22, 39, 59)).phase, CheckInPhase.awaiting);
    });

    test('overdue exactly at the grace deadline, stale after the stale window', () {
      final st = CheckInPlanner.status(s, DateTime(2026, 12, 10, 22, 40));
      expect(st.phase, CheckInPhase.overdue);
      expect(st.due, DateTime(2026, 12, 10, 22, 30));
      expect(CheckInPlanner.status(s, DateTime(2026, 12, 10, 23, 9, 59)).phase, CheckInPhase.overdue);
      expect(CheckInPlanner.status(s, DateTime(2026, 12, 10, 23, 10)).phase, CheckInPhase.stale);
    });

    test('an occurrence before creation never prompts', () {
      final late = _s(handledUntil: DateTime(2026, 12, 10, 23));
      final st = CheckInPlanner.status(late, DateTime(2026, 12, 10, 23, 1));
      expect(st.phase, CheckInPhase.upcoming);
      expect(st.due, DateTime(2026, 12, 11, 22, 30));
    });

    test('handled occurrence moves to tomorrow', () {
      final done = _s(handledUntil: DateTime(2026, 12, 10, 22, 30));
      expect(CheckInPlanner.status(done, DateTime(2026, 12, 10, 22, 35)).due, DateTime(2026, 12, 11, 22, 30));
    });

    test('just after midnight the latest occurrence is yesterday', () {
      expect(CheckInPlanner.latestAtOrBefore(s, DateTime(2026, 12, 11, 0, 5)), DateTime(2026, 12, 10, 22, 30));
      expect(CheckInPlanner.status(s, DateTime(2026, 12, 11, 0, 5)).phase, CheckInPhase.stale);
    });

    test('month rollover', () {
      expect(CheckInPlanner.nextAfter(s, DateTime(2026, 12, 31, 23)), DateTime(2027, 1, 1, 22, 30));
    });

    test('disabled is none', () {
      final off = _s(handledUntil: created, enabled: false);
      expect(CheckInPlanner.status(off, DateTime(2026, 12, 10, 22, 35)).phase, CheckInPhase.none);
      expect(CheckInPlanner.armFor(off, DateTime(2026, 12, 10, 22, 35)), isNull);
    });
  });

  group('one-off', () {
    final s = _s(daily: false, date: DateTime(2026, 12, 10), handledUntil: created);

    test('upcoming, awaiting, then finished once handled', () {
      expect(CheckInPlanner.status(s, DateTime(2026, 12, 10, 20)).phase, CheckInPhase.upcoming);
      expect(CheckInPlanner.status(s, DateTime(2026, 12, 10, 22, 31)).phase, CheckInPhase.awaiting);
      final done = s.copyWith(handledUntil: DateTime(2026, 12, 10, 22, 30));
      expect(CheckInPlanner.status(done, DateTime(2026, 12, 10, 22, 31)).phase, CheckInPhase.none);
      expect(CheckInPlanner.nextAfter(done, DateTime(2026, 12, 10, 22, 31)), isNull);
    });

    test('no date means nothing to schedule', () {
      final broken = _s(daily: false, handledUntil: created);
      expect(CheckInPlanner.status(broken, DateTime(2026, 12, 10, 23)).phase, CheckInPhase.none);
      expect(CheckInPlanner.latestAtOrBefore(broken, DateTime(2026, 12, 10, 23)), isNull);
    });
  });

  test('armFor returns awaiting and upcoming occurrences only', () {
    final s = _s(handledUntil: created);
    expect(CheckInPlanner.armFor(s, DateTime(2026, 12, 10, 22)), DateTime(2026, 12, 10, 22, 30));
    expect(CheckInPlanner.armFor(s, DateTime(2026, 12, 10, 22, 35)), DateTime(2026, 12, 10, 22, 30));
    expect(CheckInPlanner.armFor(s, DateTime(2026, 12, 10, 22, 45)), isNull);
  });

  test('notification ids are stable, distinct per slot and positive 32-bit', () {
    final a0 = CheckInPlanner.notificationId('abc', 0);
    final a1 = CheckInPlanner.notificationId('abc', 1);
    expect(CheckInPlanner.notificationId('abc', 0), a0);
    expect(a1, a0 + 1);
    expect(CheckInPlanner.notificationId('abd', 0), isNot(a0));
    expect(a0, inInclusiveRange(0, 0x7fffffff));
  });

  test('hhmm pads', () => expect(CheckInPlanner.hhmm(7, 5), '07:05'));

  group('CheckInSchedule json', () {
    test('round trip', () {
      final s = CheckInSchedule(
        id: 'x',
        hour: 6,
        minute: 15,
        daily: false,
        date: DateTime(2026, 12, 12),
        label: 'Early bus',
        graceMinutes: 15,
        enabled: false,
        handledUntil: created,
        lastOutcome: CheckInOutcome.confirmed,
        lastOutcomeAt: created,
      );
      final back = CheckInSchedule.fromJson(s.toJson())!;
      expect(back.toJson(), s.toJson());
      expect(back.grace, const Duration(minutes: 15));
    });

    test('rejects broken records and clamps grace', () {
      expect(CheckInSchedule.fromJson('nope'), isNull);
      expect(CheckInSchedule.fromJson({'id': 'a', 'hour': 25, 'minute': 0, 'handledUntil': '$created'}), isNull);
      expect(CheckInSchedule.fromJson({'id': '', 'hour': 1, 'minute': 0, 'handledUntil': '$created'}), isNull);
      expect(CheckInSchedule.fromJson({'id': 'a', 'hour': 1, 'minute': 0}), isNull);
      final s = CheckInSchedule.fromJson({
        'id': 'a',
        'hour': 1,
        'minute': 0,
        'handledUntil': '$created',
        'graceMinutes': 999,
        'lastOutcome': 'bogus',
      })!;
      expect(s.graceMinutes, 120);
      expect(s.enabled, isTrue);
      expect(s.lastOutcome, isNull);
      expect(s.label, '');
    });

    test('copyWith clears date', () {
      final s = _s(daily: false, date: DateTime(2026, 12, 10), handledUntil: created);
      expect(s.copyWith(clearDate: true).date, isNull);
      expect(CheckInOutcome.missed.label, contains('Missed'));
    });
  });
}
