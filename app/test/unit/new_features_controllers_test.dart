import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/di/providers.dart';
import 'package:shakti/domain/engines/escort_timer.dart';
import 'package:shakti/domain/engines/pin_hasher.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/check_in/application/check_in_controller.dart';
import 'package:shakti/features/escort/application/escort_controller.dart';
import 'package:shakti/features/panic/application/panic_controller.dart';
import 'package:shakti/features/panic/application/panic_view_state.dart';
import 'package:shakti/features/safety_map/application/map_controller.dart';
import 'package:shakti/features/safety_map/application/safety_pack_controller.dart';
import 'package:shakti/features/trip/application/battery_watch.dart';
import 'package:shakti/features/trip/application/circle_broadcast.dart';

import '../fakes/fakes.dart';

const _a = EmergencyContact(id: 'a', name: 'Asha', phone: '+919800000001');
const _paused = EmergencyContact(id: 'p', name: 'Pooja', phone: '+919800000003', isActive: false);

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late Fakes f;
  late ProviderContainer c;

  setUp(() {
    f = Fakes();
    f.contacts.contacts = [_a, _paused];
    c = ProviderContainer(overrides: f.overrides());
  });
  tearDown(() => c.dispose());

  group('CircleBroadcast new messages', () {
    test('where-are-you goes only to the chosen contact, even a paused one', () async {
      final r = await c.read(circleBroadcastProvider.notifier).sendWhereAmI(_paused);
      expect(r, isA<BroadcastSent>());
      expect(f.sms.sent.single.$1, [_paused.phone]);
      expect(f.sms.sent.single.$2, startsWith('I am here: https://maps.google.com'));
      expect(c.read(circleBroadcastProvider.notifier).previewWhereAmI(), contains('Cannot get'));
    });

    test('ETA and low battery go to active contacts and respect neutral wording', () async {
      f.settings.settings = const SafetySettings(userName: 'Priya', neutralCircleSms: true);
      final b = c.read(circleBroadcastProvider.notifier);
      await b.sendEta(placeName: 'Home', minutes: 9);
      expect(f.sms.sent.last.$1, [_a.phone]);
      expect(f.sms.sent.last.$2, startsWith('On my way, about 9 min.'));
      await b.sendLowBattery(12);
      expect(f.sms.sent.last.$2, startsWith('Phone at 12%'));
    });

    test('no active contacts fails without sending', () async {
      f.contacts.contacts = [_paused];
      final r = await c.read(circleBroadcastProvider.notifier).sendLowBattery(10);
      expect(r, isA<BroadcastFailed>());
      expect(f.sms.sent, isEmpty);
    });
  });

  group('BatteryWatch', () {
    test('idle without a session; offers once at 15% while walking', () async {
      BatteryWatchController.pollEvery = const Duration(hours: 1);
      f.battery.levelValue = 10;
      c.listen(batteryWatchProvider, (_, _) {});
      await _settle();
      expect(c.read(batteryWatchProvider).active, isFalse);

      await c.read(escortControllerProvider.notifier).start(const Duration(minutes: 20));
      await _settle();
      var s = c.read(batteryWatchProvider);
      expect(s.active, isTrue);
      expect(s.offer, isTrue);
      expect(s.level, 10);

      c.read(batteryWatchProvider.notifier).dismiss();
      await c.read(batteryWatchProvider.notifier).check();
      expect(c.read(batteryWatchProvider).offer, isFalse, reason: 'warn once per session');

      f.battery.levelValue = 25; // charged
      await c.read(batteryWatchProvider.notifier).check();
      f.battery.levelValue = 14;
      await c.read(batteryWatchProvider.notifier).check();
      expect(c.read(batteryWatchProvider).offer, isTrue, reason: 're-armed after charging');

      c.read(escortControllerProvider.notifier).reset();
      await _settle();
      s = c.read(batteryWatchProvider);
      expect(s.active, isFalse);
      expect(s.offer, isFalse);
    });

    test('a check-in due soon also activates it', () async {
      BatteryWatchController.pollEvery = const Duration(hours: 1);
      f.battery.levelValue = 50;
      c.listen(batteryWatchProvider, (_, _) {});
      await c.read(checkInControllerProvider.notifier).add(hour: 10, minute: 20);
      await _settle();
      expect(c.read(batteryWatchProvider).active, isTrue);
      expect(c.read(batteryWatchProvider).offer, isFalse);
    });
  });

  group('Offline safety pack', () {
    test('download replaces the cache, saves metadata with radius and label', () async {
      f.havenCache.havens = [
        const SafeHaven(id: 'old', name: 'Old', category: HavenCategory.shelter, point: GeoPoint(1, 1)),
      ];
      c.read(safetyPackProvider);
      await _settle();
      expect(c.read(safetyPackProvider).havens.single.id, 'old');
      c.read(safetyPackProvider.notifier).setRadius(15000);
      await c.read(safetyPackProvider.notifier).download();
      final s = c.read(safetyPackProvider);
      expect(f.havens.calls.single.$2, 15000);
      expect(f.havenCache.havens.map((h) => h.id), ['osm:node/1', 'osm:node/2']);
      expect(f.havenCache.savedPack!.radiusM, 15000);
      expect(f.havenCache.savedPack!.count, 2);
      expect(s.pack, isNotNull);
      expect(s.message, contains('Saved 2 places'));
      expect(s.downloading, isFalse);
    });

    test('offline or failed download keeps the old pack', () async {
      c.read(safetyPackProvider);
      await _settle();
      f.connectivity.online = false;
      await c.read(safetyPackProvider.notifier).download();
      expect(c.read(safetyPackProvider).error, contains('offline'));
      f.connectivity.online = true;
      f.havens.error = 'boom';
      await c.read(safetyPackProvider.notifier).download();
      expect(c.read(safetyPackProvider).error, contains('unchanged'));
      expect(f.havenCache.replaceCount, 0);
      expect(f.havenCache.savedPack, isNull);
    });

    test('no location and no previous pack explains what to do', () async {
      f.location.fix = null;
      c.read(safetyPackProvider);
      await _settle();
      await c.read(safetyPackProvider.notifier).download();
      expect(c.read(safetyPackProvider).error, contains('location'));
    });
  });

  group('Map: merge cache, pack, saved places', () {
    test('an ordinary map load merges and never shrinks the pack', () async {
      f.havenCache.havens = [
        const SafeHaven(id: 'pack-far', name: 'Far', category: HavenCategory.police, point: GeoPoint(13.06, 77.59)),
      ];
      c.listen(mapControllerProvider, (_, _) {});
      await c.read(mapControllerProvider.notifier).load();
      await _settle();
      expect(f.havenCache.replaceCount, 0);
      await _settle();
      expect(f.havenCache.mergeCount, greaterThan(0));
      expect(f.havenCache.havens.map((h) => h.id), containsAll(['pack-far', 'osm:node/1', 'osm:node/2']));
    });

    test('offline uses the pack radius and exposes pack metadata', () async {
      f.connectivity.online = false;
      f.havenCache.havens = [
        const SafeHaven(id: 'far', name: 'Far', category: HavenCategory.police, point: GeoPoint(13.0616, 77.5946)),
      ];
      f.havenCache.savedPack = HavenPack(
        center: const GeoPoint(12.9716, 77.5946),
        radiusM: 15000,
        updatedAt: DateTime(2026, 9, 28),
        count: 1,
      );
      c.listen(mapControllerProvider, (_, _) {});
      await c.read(mapControllerProvider.notifier).load();
      await _settle();
      final s = c.read(mapControllerProvider);
      expect(s.fromCache, isTrue);
      expect(s.pack?.radiusM, 15000);
      expect(s.havens.single.id, 'far');
    });

    test('saved places are listed with an ETA and can be routed to', () async {
      const home = SafePlace(id: 'h', name: 'Home', point: GeoPoint(12.9806, 77.5946));
      f.safePlaces.places = [home];
      c.listen(mapControllerProvider, (_, _) {});
      await c.read(mapControllerProvider.notifier).load();
      await _settle();
      await _settle();
      var s = c.read(mapControllerProvider);
      expect(s.savedPlaces.single.name, 'Home');
      expect(s.etaTo(home)!.estimated, isTrue);
      await c.read(mapControllerProvider.notifier).walkToSaved(home);
      s = c.read(mapControllerProvider);
      expect(s.destination?.id, MapState.savedPlaceRouteId(home));
      final eta = s.etaTo(home)!;
      expect(eta.estimated, isFalse);
    });
  });

  group('Panic SMS', () {
    test('medical line only when opted in; no dead tracker link without a backend', () async {
      f.settings.settings = const SafetySettings(
        userName: 'Priya',
        bloodGroup: 'B+',
        allergies: 'Penicillin',
        countdownSeconds: 3,
      );
      await c.read(panicControllerProvider.notifier).trigger(TriggerSource.hudTap, covert: true);
      await _settle();
      final plain = f.sms.sent.single.$2;
      expect(plain, isNot(contains('Medical:')));
      expect(plain, isNot(contains('Track live')));
    });

    test('opted-in medical line and tracker link with a configured backend', () async {
      f.settings.settings = const SafetySettings(
        userName: 'Priya',
        bloodGroup: 'B+',
        allergies: 'Penicillin',
        medicalInSos: true,
      );
      final c2 = ProviderContainer(overrides: [...f.overrides(), aiBackendConfiguredProvider.overrideWithValue(true)]);
      addTearDown(c2.dispose);
      await c2.read(panicControllerProvider.notifier).trigger(TriggerSource.hudTap, covert: true);
      await _settle();
      final msg = f.sms.sent.single.$2;
      expect(msg, contains('Medical: Blood B+; Allergies: Penicillin'));
      expect(msg, contains('Track live'));
    });

    test('a visible trigger reveals a running covert SOS instead of being dropped', () async {
      final panic = c.read(panicControllerProvider.notifier);
      await panic.trigger(TriggerSource.decoyPin, covert: true);
      await _settle();
      expect(c.read(panicControllerProvider).covert, isTrue);
      await panic.trigger(TriggerSource.hudTap);
      final s = c.read(panicControllerProvider);
      expect(s.phase, PanicPhase.active);
      expect(s.covert, isFalse);
      expect(panic.revealCovert(), isFalse);
    });

    test('a location-less SOS sends one follow-up SMS once a fix arrives', () async {
      f.location.fix = LocationFix(
        point: const GeoPoint(12.9716, 77.5946),
        at: f.clock.now().subtract(const Duration(minutes: 10)),
      );
      await c.read(panicControllerProvider.notifier).trigger(TriggerSource.hudTap, covert: true);
      await _settle();
      expect(f.sms.sent, hasLength(2));
      expect(f.sms.sent.first.$2, contains('Location unavailable'));
      expect(f.sms.sent.last.$2, startsWith('SOS update:'));
      expect(f.sms.sent.last.$2, contains('maps.google.com'));
    });

    test('a failed SOS SMS can be retried', () async {
      f.sms.failWith = 'No SIM';
      final panic = c.read(panicControllerProvider.notifier);
      await panic.trigger(TriggerSource.hudTap, covert: true);
      await _settle();
      expect(c.read(panicControllerProvider).report!.status(DispatchChannel.sms), ChannelStatus.failed);
      f.sms.failWith = null;
      await panic.retrySms();
      expect(c.read(panicControllerProvider).report!.status(DispatchChannel.sms), ChannelStatus.ok);
      expect(f.sms.sent.single.$2, startsWith('SOS!'));
      await panic.retrySms(); // no-op once sent
      expect(f.sms.sent, hasLength(1));
    });
  });

  group('Escort duress PIN', () {
    test('ends the walk like a normal check-in and raises a covert SOS', () async {
      f.secureStore.map['pin_hash'] = await PinHasher.hash('2580', iterations: 1000);
      f.secureStore.map['decoy_pin_hash'] = await PinHasher.hash('1111', iterations: 1000);
      final escort = c.read(escortControllerProvider.notifier);
      await escort.start(const Duration(minutes: 10));
      expect(await escort.checkIn('0000'), isFalse);
      expect(await escort.checkIn('1111'), isTrue);
      await _settle();
      expect(c.read(escortControllerProvider).status, EscortStatus.checkedIn);
      final panic = c.read(panicControllerProvider);
      expect(panic.covert, isTrue);
      expect(panic.phase, PanicPhase.active);
    });

    test('duress at the arrival prompt sends the silent SOS and no "reached safely" SMS', () async {
      f.secureStore.map['pin_hash'] = await PinHasher.hash('2580', iterations: 1000);
      f.secureStore.map['decoy_pin_hash'] = await PinHasher.hash('1111', iterations: 1000);
      const home = SafePlace(id: 'h', name: 'Home', point: GeoPoint(12.9716, 77.5946));
      final escort = c.read(escortControllerProvider.notifier);
      await escort.start(const Duration(minutes: 10), destination: home);
      escort.onFix(LocationFix(point: home.point, at: f.clock.now()));
      expect(c.read(escortControllerProvider).arrivedAt?.id, 'h');
      expect(await escort.answerArrival(checkIn: true, pin: '1111'), isTrue);
      await _settle();
      expect(f.sms.sent.map((s) => s.$2).where((m) => m.contains('reached')), isEmpty);
      expect(f.sms.sent.single.$2, startsWith('SOS!'));
    });
  });

  group('Escort restore after the app was killed', () {
    test('a walk still running resumes with the remaining time', () async {
      final escort = c.read(escortControllerProvider.notifier);
      await escort.start(const Duration(minutes: 20));
      await _settle();
      expect(f.secureStore.map[EscortController.sessionKey], isNotNull);

      final c2 = ProviderContainer(overrides: f.overrides());
      addTearDown(c2.dispose);
      f.clock.advance(const Duration(minutes: 5));
      await c2.read(escortControllerProvider.notifier).restore();
      final s = c2.read(escortControllerProvider);
      expect(s.running, isTrue);
      expect(s.remaining, const Duration(minutes: 15));
      expect(s.total, const Duration(minutes: 20));
      c2.read(escortControllerProvider.notifier).reset();
      await _settle();
      expect(f.secureStore.map[EscortController.sessionKey], isNull);
    });

    test('a deadline missed recently starts the SOS countdown; an old one is dropped', () async {
      await c.read(escortControllerProvider.notifier).start(const Duration(minutes: 5));
      await _settle();
      final saved = f.secureStore.map[EscortController.sessionKey]!;

      final c2 = ProviderContainer(overrides: f.overrides());
      addTearDown(c2.dispose);
      f.clock.advance(const Duration(minutes: 15));
      await c2.read(escortControllerProvider.notifier).restore();
      await _settle();
      expect(c2.read(escortControllerProvider).status, EscortStatus.expired);
      expect(c2.read(panicControllerProvider).phase, PanicPhase.countdown);
      c2.read(panicControllerProvider.notifier).abort();

      f.secureStore.map[EscortController.sessionKey] = saved;
      final c3 = ProviderContainer(overrides: f.overrides());
      addTearDown(c3.dispose);
      f.clock.advance(const Duration(hours: 2));
      await c3.read(escortControllerProvider.notifier).restore();
      expect(c3.read(escortControllerProvider).status, EscortStatus.idle);
      expect(c3.read(panicControllerProvider).phase, PanicPhase.idle);
      expect(f.secureStore.map[EscortController.sessionKey], isNull);

      f.secureStore.map[EscortController.sessionKey] = 'garbage';
      await c3.read(escortControllerProvider.notifier).restore();
      expect(f.secureStore.map[EscortController.sessionKey], isNull);
    });
  });
}
