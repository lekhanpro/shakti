import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/domain/engines/detection_policy.dart';
import 'package:shakti/domain/engines/escort_timer.dart';
import 'package:shakti/domain/entities/danger_listener.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/danger_listener/application/danger_listener_controller.dart';
import 'package:shakti/features/escort/application/escort_controller.dart';
import 'package:shakti/features/panic/application/panic_controller.dart';
import 'package:shakti/features/panic/application/panic_view_state.dart';

import '../fakes/fakes.dart';

const on = DangerListenerSettings(enabled: true, consentGiven: true);

class _RunningEscort extends EscortController {
  @override
  EscortState build() => const EscortState(status: EscortStatus.running);
}

void main() {
  late Fakes f;
  late ProviderContainer c;

  DangerListenerState st() => c.read(dangerListenerControllerProvider);
  DangerListenerController ctrl() => c.read(dangerListenerControllerProvider.notifier);
  PanicViewState panic() => c.read(panicControllerProvider);

  void boot(FakeAsync async, {DangerListenerSettings settings = on, List<Override> extra = const []}) {
    f = Fakes();
    f.dangerSettings.set(settings);
    c = ProviderContainer(overrides: [...f.overrides(), ...extra]);
    c.listen(panicControllerProvider, (_, _) {});
    c.listen(dangerListenerControllerProvider, (_, _) {});
    async.flushMicrotasks();
  }

  DangerSignal kw(String label) =>
      DangerSignal(kind: DangerSignalKind.keyword, label: label, confidence: 1, at: f.clock.now());

  /// Two distinct phrases a second apart: confirmed at balanced sensitivity.
  void cry(FakeAsync async) {
    f.dangerDetector.emit(kw('help me'));
    async.flushMicrotasks();
    f.clock.advance(const Duration(seconds: 1));
    f.dangerDetector.emit(kw('let me go'));
    async.flushMicrotasks();
  }

  tearDown(() => c.dispose());

  test('stays off and keeps the microphone closed by default', () {
    fakeAsync((async) {
      boot(async, settings: const DangerListenerSettings());
      expect(st().status, DangerListenerStatus.off);
      expect(f.dangerDetector.starts, 0);
    });
  });

  test('enabled without consent does not listen', () {
    fakeAsync((async) {
      boot(async, settings: const DangerListenerSettings(enabled: true));
      expect(st().status, DangerListenerStatus.off);
      expect(f.dangerDetector.starts, 0);
    });
  });

  test('enabled with consent listens without prompting on an automatic start', () {
    fakeAsync((async) {
      boot(async);
      expect(st().status, DangerListenerStatus.listening);
      expect(f.dangerDetector.isRunning, isTrue);
      expect(f.dangerDetector.permissionRequests, [false]);
      final o = f.dangerDetector.lastOptions!;
      expect(o.keywords, isTrue);
      expect(o.sounds, isTrue);
      expect(o.keywordModelThreshold, DetectionPolicyConfig.forSensitivity(DangerSensitivity.balanced).keywordModelThreshold);
    });
  });

  test('enabling from the screen persists and may prompt for the microphone', () {
    fakeAsync((async) {
      boot(async, settings: const DangerListenerSettings());
      ctrl().updateSettings(const DangerListenerSettings(consentGiven: true, enabled: true));
      async.flushMicrotasks();
      expect(f.dangerSettings.saves, 1);
      expect(f.dangerSettings.value.active, isTrue);
      expect(f.dangerDetector.permissionRequests.first, isTrue);
      expect(st().listening, isTrue);

      ctrl().updateSettings(f.dangerSettings.value.copyWith(enabled: false));
      async.flushMicrotasks();
      expect(st().status, DangerListenerStatus.off);
      expect(f.dangerDetector.isRunning, isFalse);
    });
  });

  test('turning off sound detection restarts with keywords only', () {
    fakeAsync((async) {
      boot(async);
      ctrl().updateSettings(on.copyWith(soundDetection: false));
      async.flushMicrotasks();
      expect(f.dangerDetector.starts, 2);
      expect(f.dangerDetector.lastOptions!.sounds, isFalse);
      expect(f.dangerDetector.lastOptions!.keywords, isTrue);
    });
  });

  test('a confirmed detection starts the normal SOS countdown and releases the mic', () {
    fakeAsync((async) {
      boot(async);
      f.dangerDetector.emit(kw('help me'));
      async.flushMicrotasks();
      expect(panic().phase, PanicPhase.idle, reason: 'one hit is not enough');
      expect(st().hits, 1);

      f.clock.advance(const Duration(seconds: 1));
      f.dangerDetector.emit(kw('let me go'));
      async.flushMicrotasks();

      expect(panic().phase, PanicPhase.countdown);
      expect(panic().source, TriggerSource.dangerListener);
      expect(panic().covert, isFalse, reason: 'always the cancellable countdown');
      expect(f.dangerDetector.isRunning, isFalse, reason: 'the evidence recorder needs the microphone');
      expect(st().status, DangerListenerStatus.paused);
      expect(st().pausedBecause, DangerPause.sosActive);
      expect(f.sms.sent, isEmpty, reason: 'nothing leaves during the countdown');

      // Cancelling the countdown resumes listening.
      c.read(panicControllerProvider.notifier).abort();
      async.flushMicrotasks();
      expect(panic().phase, PanicPhase.idle);
      expect(f.dangerDetector.isRunning, isTrue);
      expect(st().listening, isTrue);
    });
  });

  test('a cancelled false alarm does not re-trigger during the cooldown', () {
    fakeAsync((async) {
      boot(async);
      cry(async);
      expect(panic().phase, PanicPhase.countdown);
      c.read(panicControllerProvider.notifier).abort();
      async.flushMicrotasks();
      expect(f.dangerDetector.isRunning, isTrue);

      // The same TV scene carries on a few seconds later.
      f.clock.advance(const Duration(seconds: 3));
      cry(async);
      expect(panic().phase, PanicPhase.idle);
      expect(st().lastOutcome, DetectionOutcome.coolingDown);

      // After the cooldown a new cry is acted on again.
      f.clock.advance(const Duration(seconds: 30));
      cry(async);
      expect(panic().phase, PanicPhase.countdown);
      c.read(panicControllerProvider.notifier).abort();
      async.flushMicrotasks();
    });
  });

  test('an uncancelled detection alerts trusted contacts and never dials', () {
    fakeAsync((async) {
      boot(async);
      f.contacts.contacts = const [EmergencyContact(id: 'a', name: 'Amma', phone: '+919845012345')];
      async.flushMicrotasks();
      cry(async);
      async.elapse(const Duration(seconds: 6));
      async.flushMicrotasks();
      expect(panic().phase, PanicPhase.active);
      expect(f.sms.sent, hasLength(1));
      expect(f.dialer.dialed, isEmpty);
      expect(f.dangerDetector.isRunning, isFalse);
    });
  });

  test('stealth mode keeps the countdown silent', () {
    fakeAsync((async) {
      boot(async);
      f.settings.settings = const SafetySettings(stealthMode: true);
      cry(async);
      expect(panic().phase, PanicPhase.countdown);
      async.elapse(const Duration(seconds: 2));
      expect(f.haptics.heavies, 0);
      expect(f.haptics.ticks, 0);
      c.read(panicControllerProvider.notifier).abort();
      async.flushMicrotasks();
    });
  });

  test('test mode shows confirmations but never starts an SOS', () {
    fakeAsync((async) {
      boot(async, settings: const DangerListenerSettings());
      ctrl().setTestMode(true);
      async.flushMicrotasks();
      expect(st().listening, isTrue);
      expect(f.dangerDetector.permissionRequests.single, isTrue);
      expect(f.dangerDetector.lastOptions!.keywords, isTrue);

      f.dangerDetector.level(0.7);
      async.flushMicrotasks();
      expect(st().level, 0.7);

      cry(async);
      expect(st().testConfirmations, 1);
      expect(st().lastOutcome, DetectionOutcome.confirmed);
      expect(panic().phase, PanicPhase.idle);

      ctrl().setTestMode(false);
      async.flushMicrotasks();
      expect(f.dangerDetector.isRunning, isFalse);
      expect(st().status, DangerListenerStatus.off);
    });
  });

  test('pauses in the background unless an escort is running', () {
    fakeAsync((async) {
      boot(async);
      ctrl().setForeground(false);
      async.flushMicrotasks();
      expect(f.dangerDetector.isRunning, isFalse);
      expect(st().pausedBecause, DangerPause.background);
      ctrl().setForeground(true);
      async.flushMicrotasks();
      expect(f.dangerDetector.isRunning, isTrue);
    });
  });

  test('keeps listening in the background during Walk with me', () {
    fakeAsync((async) {
      boot(async, extra: [escortControllerProvider.overrideWith(_RunningEscort.new)]);
      ctrl().setForeground(false);
      async.flushMicrotasks();
      expect(f.dangerDetector.isRunning, isTrue);
      expect(st().listening, isTrue);
    });
  });

  test('quiet hours pause listening', () {
    fakeAsync((async) {
      f = Fakes();
      f.clock.current = DateTime(2026, 12, 11, 23, 30);
      f.dangerSettings.set(on.copyWith(quietHoursEnabled: true));
      c = ProviderContainer(overrides: f.overrides());
      c.listen(dangerListenerControllerProvider, (_, _) {});
      async.flushMicrotasks();
      expect(st().status, DangerListenerStatus.paused);
      expect(st().pausedBecause, DangerPause.quietHours);
      expect(f.dangerDetector.starts, 0);

      // Morning: the periodic check resumes listening.
      f.clock.current = DateTime(2026, 12, 12, 6, 1);
      async.elapse(DangerListenerController.conditionsInterval);
      async.flushMicrotasks();
      expect(st().listening, isTrue);
    });
  });

  test('low battery pauses listening', () {
    fakeAsync((async) {
      f = Fakes();
      f.battery.levelValue = 8;
      f.dangerSettings.set(on);
      c = ProviderContainer(overrides: f.overrides());
      c.listen(dangerListenerControllerProvider, (_, _) {});
      async.flushMicrotasks();
      expect(st().pausedBecause, DangerPause.lowBattery);
      expect(f.dangerDetector.isRunning, isFalse);
    });
  });

  test('a start failure is reported, not thrown', () {
    fakeAsync((async) {
      f = Fakes();
      f.dangerDetector.failWith = 'Microphone permission is off';
      f.dangerSettings.set(on);
      c = ProviderContainer(overrides: f.overrides());
      c.listen(dangerListenerControllerProvider, (_, _) {});
      async.flushMicrotasks();
      expect(st().status, DangerListenerStatus.error);
      expect(st().error, 'Microphone permission is off');
    });
  });

  test('signals while paused are ignored', () {
    fakeAsync((async) {
      boot(async);
      ctrl().setForeground(false);
      async.flushMicrotasks();
      cry(async);
      expect(panic().phase, PanicPhase.idle);
    });
  });

  test('disposing the container closes the microphone', () {
    fakeAsync((async) {
      boot(async);
      expect(f.dangerDetector.isRunning, isTrue);
      c.dispose();
      async.flushMicrotasks();
      expect(f.dangerDetector.isRunning, isFalse);
      c = ProviderContainer(overrides: f.overrides());
    });
  });
}
