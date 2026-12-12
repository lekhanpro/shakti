import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/di/providers.dart';
import '../../../domain/engines/check_in_planner.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/services.dart';
import '../../lock/application/pin_verifier.dart';
import '../../panic/application/panic_controller.dart';

class CheckInState {
  const CheckInState({
    this.schedules = const [],
    this.awaiting,
    this.awaitingDue,
    this.precision,
    this.loaded = false,
  });

  final List<CheckInSchedule> schedules;

  /// The schedule whose "Are you safe?" is open now, if any.
  final CheckInSchedule? awaiting;
  final DateTime? awaitingDue;

  /// How the last reminder was scheduled; null before any was.
  final ReminderPrecision? precision;
  final bool loaded;

  /// The moment the open check-in starts the SOS countdown.
  DateTime? get deadline => awaitingDue?.add(awaiting!.grace);

  /// True when a check-in is open or one is due within [soon]. Used by the
  /// low-battery warning.
  bool activeAt(DateTime now, {Duration soon = const Duration(hours: 1)}) {
    if (awaiting != null) return true;
    for (final s in schedules) {
      final st = CheckInPlanner.status(s, now);
      if (st.phase == CheckInPhase.upcoming && st.due!.difference(now) <= soon) return true;
    }
    return false;
  }

  CheckInState copyWith({
    List<CheckInSchedule>? schedules,
    CheckInSchedule? awaiting,
    DateTime? awaitingDue,
    bool clearAwaiting = false,
    ReminderPrecision? precision,
    bool? loaded,
  }) => CheckInState(
    schedules: schedules ?? this.schedules,
    awaiting: clearAwaiting ? null : (awaiting ?? this.awaiting),
    awaitingDue: clearAwaiting ? null : (awaitingDue ?? this.awaitingDue),
    precision: precision ?? this.precision,
    loaded: loaded ?? this.loaded,
  );
}

/// "Check on me": scheduled "Are you safe?" prompts.
///
/// Reminders are local notifications, so they appear even when Shakti is
/// closed. The escalation (starting the normal SOS countdown when the grace
/// period ends without a PIN) runs here, in the app process: it fires while
/// Shakti is running or in the background, and when the app is reopened
/// within [CheckInPlanner.staleAfter] of the deadline. An older miss is
/// recorded as missed instead of raising an SOS hours late.
class CheckInController extends Notifier<CheckInState> {
  Timer? _ticker;
  bool _started = false;
  bool _evaluating = false;
  static const _uuid = Uuid();

  /// Injectable for tests.
  static Duration tickEvery = const Duration(seconds: 15);

  @override
  CheckInState build() {
    ref.onDispose(() {
      _ticker?.cancel();
      _ticker = null;
    });
    return const CheckInState();
  }

  DateTime _now() => ref.read(clockProvider).now();

  /// Loads schedules, re-arms reminders and starts the ticker. Idempotent;
  /// called on startup.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _reload();
    if (!ref.mounted) return;
    for (final s in state.schedules) {
      await _arm(s);
    }
    await tick();
    _syncTicker();
  }

  /// The ticker runs only while some schedule is enabled.
  void _syncTicker() {
    if (!_started || !ref.mounted) return;
    final needed = state.schedules.any((s) => s.enabled);
    if (needed && _ticker == null) {
      _ticker = Timer.periodic(tickEvery, (_) => unawaited(tick()));
    } else if (!needed) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  Future<void> _reload() async {
    List<CheckInSchedule> list;
    try {
      list = await ref.read(checkInScheduleRepositoryProvider).all();
    } catch (_) {
      list = const [];
    }
    if (!ref.mounted) return;
    state = state.copyWith(schedules: list, loaded: true);
  }

  /// Re-evaluates every schedule. Public so tests (and app resume) can drive it.
  Future<void> tick() async {
    if (_evaluating || !ref.mounted) return;
    _evaluating = true;
    try {
      final now = _now();
      CheckInSchedule? awaiting;
      DateTime? due;
      var escalate = false;
      for (final s in [...state.schedules]) {
        final st = CheckInPlanner.status(s, now);
        switch (st.phase) {
          case CheckInPhase.awaiting:
            if (awaiting == null) {
              awaiting = s;
              due = st.due;
            }
          case CheckInPhase.overdue:
            escalate = true;
            await _finish(s, st.due!, CheckInOutcome.escalated);
          case CheckInPhase.stale:
            await _finish(s, st.due!, CheckInOutcome.missed);
          case CheckInPhase.none || CheckInPhase.upcoming:
            break;
        }
        if (!ref.mounted) return;
      }
      state = awaiting == null
          ? state.copyWith(clearAwaiting: true)
          : state.copyWith(awaiting: awaiting, awaitingDue: due);
      if (escalate) {
        // The normal countdown: the user can still cancel before anything is sent.
        unawaited(ref.read(panicControllerProvider.notifier).trigger(TriggerSource.timerExpired));
      }
    } finally {
      _evaluating = false;
    }
  }

  /// Marks the occurrence [due] of [s] as done and arms the next one.
  Future<void> _finish(CheckInSchedule s, DateTime due, CheckInOutcome outcome) async {
    final next = s.copyWith(
      handledUntil: due,
      lastOutcome: outcome,
      lastOutcomeAt: _now(),
      // A one-off is finished for good.
      enabled: s.daily ? s.enabled : false,
    );
    await _save(next);
  }

  Future<void> _save(CheckInSchedule s) async {
    try {
      await ref.read(checkInScheduleRepositoryProvider).upsert(s);
    } catch (_) {}
    if (!ref.mounted) return;
    state = state.copyWith(schedules: [for (final e in state.schedules) e.id == s.id ? s : e]);
    _syncTicker();
    await _arm(s);
  }

  Future<void> _arm(CheckInSchedule s) async {
    final reminders = ref.read(reminderServiceProvider);
    final promptId = CheckInPlanner.notificationId(s.id, 0);
    final deadlineId = CheckInPlanner.notificationId(s.id, 1);
    try {
      await reminders.cancel(promptId);
      await reminders.cancel(deadlineId);
      final now = _now();
      final at = CheckInPlanner.armFor(s, now);
      if (at == null) return;
      ReminderPrecision? precision;
      if (at.isAfter(now)) {
        precision = await reminders.schedule(
          promptId,
          at,
          title: 'Are you safe?',
          body: 'Open Shakti and confirm with your PIN. '
              'If you do not, your SOS countdown starts in ${s.graceMinutes} min.',
        );
      }
      final deadline = at.add(s.grace);
      if (deadline.isAfter(now)) {
        final p = await reminders.schedule(
          deadlineId,
          deadline,
          title: 'Check-in missed',
          body: 'Open Shakti now. Your SOS countdown is starting; you can still cancel it.',
        );
        precision ??= p;
      }
      if (ref.mounted && precision != null) state = state.copyWith(precision: precision);
    } catch (_) {
      // Reminders are a convenience; the in-app ticker still escalates.
    }
  }

  /// Adds a check-in. Asks for notification permission first.
  Future<CheckInSchedule> add({
    required int hour,
    required int minute,
    bool daily = false,
    int graceMinutes = CheckInSchedule.defaultGraceMinutes,
    String label = '',
  }) async {
    final now = _now();
    final todayAt = DateTime(now.year, now.month, now.day, hour, minute);
    final s = CheckInSchedule(
      id: _uuid.v4(),
      hour: hour,
      minute: minute,
      daily: daily,
      // A one-off time that already passed today means tomorrow.
      date: daily ? null : (todayAt.isAfter(now) ? todayAt : todayAt.add(const Duration(days: 1))),
      graceMinutes: graceMinutes,
      label: label.trim(),
      handledUntil: now,
    );
    try {
      await ref.read(reminderServiceProvider).ensurePermission();
    } catch (_) {}
    try {
      await ref.read(checkInScheduleRepositoryProvider).upsert(s);
    } catch (_) {}
    if (!ref.mounted) return s;
    state = state.copyWith(schedules: [...state.schedules, s]);
    _syncTicker();
    await _arm(s);
    return s;
  }

  Future<void> setEnabled(String id, bool enabled) async {
    final s = state.schedules.where((e) => e.id == id).firstOrNull;
    if (s == null) return;
    final now = _now();
    var next = s.copyWith(enabled: enabled, handledUntil: now);
    if (enabled && !s.daily) {
      final todayAt = DateTime(now.year, now.month, now.day, s.hour, s.minute);
      next = next.copyWith(date: todayAt.isAfter(now) ? todayAt : todayAt.add(const Duration(days: 1)));
    }
    await _save(next);
    await tick();
  }

  Future<void> remove(String id) async {
    final reminders = ref.read(reminderServiceProvider);
    try {
      await reminders.cancel(CheckInPlanner.notificationId(id, 0));
      await reminders.cancel(CheckInPlanner.notificationId(id, 1));
      await ref.read(checkInScheduleRepositoryProvider).delete(id);
    } catch (_) {}
    if (!ref.mounted) return;
    state = state.copyWith(schedules: [for (final e in state.schedules) if (e.id != id) e]);
    _syncTicker();
    await tick();
  }

  /// Answers the open "Are you safe?". The duress PIN looks like a normal
  /// confirmation and raises a covert SOS. Returns the verdict; the UI treats
  /// [PinVerdict.duress] exactly like success.
  Future<PinVerdict> confirm(String pin) async {
    final s = state.awaiting;
    final due = state.awaitingDue;
    if (s == null || due == null) return PinVerdict.wrong;
    final verdict = await verifyPin(ref, pin);
    if (verdict == PinVerdict.wrong || !ref.mounted) return verdict;
    // A deadline that passed while the PIN was checked still escalates.
    if (!_now().isBefore(due.add(s.grace))) {
      await tick();
      return PinVerdict.wrong;
    }
    await _finish(s, due, CheckInOutcome.confirmed);
    if (!ref.mounted) return verdict;
    state = state.copyWith(clearAwaiting: true);
    if (verdict == PinVerdict.duress) {
      unawaited(ref.read(panicControllerProvider.notifier).trigger(TriggerSource.decoyPin, covert: true));
    }
    await tick();
    return verdict;
  }
}

final checkInControllerProvider = NotifierProvider<CheckInController, CheckInState>(CheckInController.new);
