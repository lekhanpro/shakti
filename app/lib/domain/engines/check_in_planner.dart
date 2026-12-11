/// Pure scheduling logic for "Check on me".
///
/// For a schedule and the current time it answers: which occurrence matters
/// now, and is it upcoming, waiting for the user's PIN, overdue (start the
/// SOS countdown) or stale (missed while the app was not running; record it,
/// never raise an SOS hours late).
library;

import '../entities/check_in_schedule.dart';

enum CheckInPhase {
  /// Disabled, or a one-off that is already finished.
  none,

  /// The next occurrence is in the future.
  upcoming,

  /// Due; the user has until `due + grace` to confirm.
  awaiting,

  /// Grace expired recently: start the SOS countdown.
  overdue,

  /// Grace expired longer than [CheckInPlanner.staleAfter] ago.
  stale,
}

typedef CheckInStatus = ({CheckInPhase phase, DateTime? due});

abstract final class CheckInPlanner {
  /// A missed check-in older than this (after its grace period) is recorded
  /// as missed instead of raising an SOS, for example when the phone was off.
  static const staleAfter = Duration(minutes: 30);

  /// The occurrence at [hour]:[minute] on the calendar day of [day].
  static DateTime _at(DateTime day, CheckInSchedule s) => DateTime(day.year, day.month, day.day, s.hour, s.minute);

  /// The latest occurrence at or before [now], or null if none exists.
  static DateTime? latestAtOrBefore(CheckInSchedule s, DateTime now) {
    if (s.daily) {
      final today = _at(now, s);
      return today.isAfter(now) ? _at(DateTime(now.year, now.month, now.day - 1), s) : today;
    }
    final d = s.date;
    if (d == null) return null;
    final once = _at(d, s);
    return once.isAfter(now) ? null : once;
  }

  /// The first occurrence strictly after [now], or null if none exists.
  static DateTime? nextAfter(CheckInSchedule s, DateTime now) {
    if (s.daily) {
      final today = _at(now, s);
      return today.isAfter(now) ? today : _at(DateTime(now.year, now.month, now.day + 1), s);
    }
    final d = s.date;
    if (d == null) return null;
    final once = _at(d, s);
    return once.isAfter(now) ? once : null;
  }

  static CheckInStatus status(CheckInSchedule s, DateTime now) {
    if (!s.enabled) return (phase: CheckInPhase.none, due: null);
    final latest = latestAtOrBefore(s, now);
    if (latest != null && latest.isAfter(s.handledUntil)) {
      final deadline = latest.add(s.grace);
      if (now.isBefore(deadline)) return (phase: CheckInPhase.awaiting, due: latest);
      if (now.isBefore(deadline.add(staleAfter))) return (phase: CheckInPhase.overdue, due: latest);
      return (phase: CheckInPhase.stale, due: latest);
    }
    final next = nextAfter(s, now);
    if (next == null) return (phase: CheckInPhase.none, due: null);
    return (phase: CheckInPhase.upcoming, due: next);
  }

  /// The occurrence that local notifications should be armed for: the one
  /// being awaited, else the next one. Null when nothing is left to remind.
  static DateTime? armFor(CheckInSchedule s, DateTime now) {
    final st = status(s, now);
    return switch (st.phase) {
      CheckInPhase.awaiting || CheckInPhase.upcoming => st.due,
      _ => null,
    };
  }

  /// Deterministic notification ids for a schedule: [slot] 0 is the "Are you
  /// safe?" prompt, 1 the grace deadline warning. FNV-1a over the id so the
  /// value is stable across app runs (unlike `String.hashCode`).
  static int notificationId(String scheduleId, int slot) {
    var h = 0x811c9dc5;
    for (final c in scheduleId.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return ((h & 0x1fffffff) << 1) + (slot & 1);
  }

  /// 24-hour "22:30" text used in notifications.
  static String hhmm(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
