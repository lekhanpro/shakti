import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/domain/engines/check_in_planner.dart';
import 'package:shakti/domain/engines/pin_hasher.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/domain/services/services.dart';
import 'package:shakti/features/check_in/application/check_in_controller.dart';
import 'package:shakti/features/home/application/home_providers.dart';
import 'package:shakti/features/lock/application/pin_verifier.dart';
import 'package:shakti/features/panic/application/panic_controller.dart';
import 'package:shakti/features/panic/application/panic_view_state.dart';

import '../fakes/fakes.dart';

void main() {
  late Fakes f;
  late ProviderContainer c;

  // The fake clock starts at 2026-09-29 10:00.
  setUp(() async {
    f = Fakes();
    f.secureStore.map[PinKeys.primary] = await PinHasher.hash('2580', iterations: 1000);
    f.secureStore.map[PinKeys.decoy] = await PinHasher.hash('1111', iterations: 1000);
    c = ProviderContainer(overrides: f.overrides());
  });
  tearDown(() => c.dispose());

  CheckInController ctrl() => c.read(checkInControllerProvider.notifier);
  CheckInState state() => c.read(checkInControllerProvider);

  test('add persists, asks permission and arms prompt and deadline reminders', () async {
    await ctrl().start();
    final s = await ctrl().add(hour: 10, minute: 30, graceMinutes: 5, label: ' Bus ');
    expect(f.checkIns.schedules.single.id, s.id);
    expect(s.label, 'Bus');
    expect(s.date, DateTime(2026, 9, 29, 10, 30));
    final prompt = f.reminders.scheduled[CheckInPlanner.notificationId(s.id, 0)]!;
    final deadline = f.reminders.scheduled[CheckInPlanner.notificationId(s.id, 1)]!;
    expect(prompt.at, DateTime(2026, 9, 29, 10, 30));
    expect(prompt.title, 'Are you safe?');
    expect(deadline.at, DateTime(2026, 9, 29, 10, 35));
    expect(state().precision, ReminderPrecision.exact);
  });

  test('a one-off time already passed today means tomorrow', () async {
    final s = await ctrl().add(hour: 9, minute: 0);
    expect(s.date, DateTime(2026, 9, 30, 9));
  });

  test('awaiting, then a correct PIN confirms and finishes a one-off', () async {
    await ctrl().start();
    final s = await ctrl().add(hour: 10, minute: 30);
    f.clock.advance(const Duration(minutes: 31));
    await ctrl().tick();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(state().awaiting?.id, s.id);
    expect(state().deadline, DateTime(2026, 9, 29, 10, 40));
    expect(state().activeAt(f.clock.now()), isTrue);

    expect(await ctrl().confirm('0000'), PinVerdict.wrong);
    expect(state().awaiting, isNotNull);
    expect(await ctrl().confirm('2580'), PinVerdict.primary);
    expect(state().awaiting, isNull);
    final saved = f.checkIns.schedules.single;
    expect(saved.lastOutcome, CheckInOutcome.confirmed);
    expect(saved.enabled, isFalse);
    expect(c.read(panicControllerProvider).phase, PanicPhase.idle);
  });

  test('duress PIN looks like success and raises a covert SOS', () async {
    await ctrl().start();
    await ctrl().add(hour: 10, minute: 30, daily: true);
    f.clock.advance(const Duration(minutes: 31));
    await ctrl().tick();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(await ctrl().confirm('1111'), PinVerdict.duress);
    await Future<void>.delayed(Duration.zero);
    final panic = c.read(panicControllerProvider);
    expect(panic.covert, isTrue);
    expect(panic.phase, PanicPhase.active);
    // Daily schedules stay on and re-arm for tomorrow.
    expect(f.checkIns.schedules.single.enabled, isTrue);
    expect(
      f.reminders.scheduled.values.map((r) => r.at),
      contains(DateTime(2026, 9, 30, 10, 30)),
    );
  });

  test('overdue starts the normal SOS countdown exactly once', () async {
    await ctrl().start();
    await ctrl().add(hour: 10, minute: 30);
    f.clock.advance(const Duration(minutes: 41));
    await ctrl().tick();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(c.read(panicControllerProvider).phase, PanicPhase.countdown);
    expect(c.read(panicControllerProvider).source, TriggerSource.timerExpired);
    expect(f.checkIns.schedules.single.lastOutcome, CheckInOutcome.escalated);
    c.read(panicControllerProvider.notifier).abort();
    await ctrl().tick();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(c.read(panicControllerProvider).phase, PanicPhase.idle, reason: 'never escalates twice');
  });

  test('a PIN entered after the deadline does not cancel the escalation', () async {
    await ctrl().start();
    await ctrl().add(hour: 10, minute: 30);
    f.clock.advance(const Duration(minutes: 35));
    await ctrl().tick();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    f.clock.advance(const Duration(minutes: 6));
    expect(await ctrl().confirm('2580'), PinVerdict.wrong);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(c.read(panicControllerProvider).phase, PanicPhase.countdown);
    c.read(panicControllerProvider.notifier).abort();
  });

  test('restart: a stale miss is recorded, not escalated, and schedules re-arm', () async {
    f.checkIns.schedules = [
      CheckInSchedule(id: 'old', hour: 6, minute: 0, daily: true, handledUntil: DateTime(2026, 9, 28)),
      CheckInSchedule(id: 'next', hour: 21, minute: 0, daily: true, handledUntil: DateTime(2026, 9, 28)),
    ];
    await ctrl().start();
    expect(c.read(panicControllerProvider).phase, PanicPhase.idle);
    final old = f.checkIns.schedules.firstWhere((s) => s.id == 'old');
    expect(old.lastOutcome, CheckInOutcome.missed);
    expect(f.reminders.scheduled[CheckInPlanner.notificationId('next', 0)]!.at, DateTime(2026, 9, 29, 21));
    expect(f.reminders.scheduled[CheckInPlanner.notificationId('old', 0)]!.at, DateTime(2026, 9, 30, 6));
  });

  test('disable cancels reminders; enable re-arms from now; remove deletes', () async {
    await ctrl().start();
    final s = await ctrl().add(hour: 11, minute: 0);
    await ctrl().setEnabled(s.id, false);
    expect(f.reminders.scheduled, isEmpty);
    await ctrl().setEnabled(s.id, true);
    expect(f.reminders.scheduled[CheckInPlanner.notificationId(s.id, 0)]!.at, DateTime(2026, 9, 29, 11));
    await ctrl().remove(s.id);
    expect(f.checkIns.schedules, isEmpty);
    expect(state().schedules, isEmpty);
    expect(f.reminders.scheduled, isEmpty);
  });

  test('notifications off is reported', () async {
    f.reminders.precision = ReminderPrecision.off;
    await ctrl().add(hour: 11, minute: 0);
    expect(state().precision, ReminderPrecision.off);
  });

  test('activeAt is true for a check-in due within the hour', () async {
    await ctrl().start();
    await ctrl().add(hour: 10, minute: 45);
    expect(state().activeAt(f.clock.now()), isTrue);
    expect(state().activeAt(f.clock.now(), soon: const Duration(minutes: 10)), isFalse);
  });

  test('confirm with nothing open is wrong', () async {
    expect(await ctrl().confirm('2580'), PinVerdict.wrong);
    await Future<void>.delayed(const Duration(milliseconds: 10));
  });
}
