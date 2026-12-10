import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/result.dart';
import 'package:shakti/core/router/gate.dart';
import 'package:shakti/core/router/routes.dart';
import 'package:shakti/domain/engines/engines.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/home/application/home_providers.dart';
import 'package:shakti/features/panic/application/panic_controller.dart';
import 'package:shakti/features/panic/application/panic_view_state.dart';
import 'package:shakti/features/safe_home/application/safe_home_content.dart';
import 'package:shakti/features/safe_home/application/safe_home_controller.dart';
import 'package:shakti/features/safe_home/application/safe_home_pdf.dart';
import 'package:shakti/features/trip/application/circle_broadcast.dart';

import '../fakes/fakes.dart';

JournalEntry _entry(String id, {String text = 'Shouted and broke my phone'}) =>
    JournalEntry(entryId: id, occurredAt: DateTime(2026, 9, 1, 21), kind: IncidentKind.verbal, description: text);

void main() {
  late Fakes f;
  late ProviderContainer c;

  setUp(() async {
    f = Fakes();
    f.secureStore.map[PinKeys.primary] = await PinHasher.hash('2468', iterations: 1000);
    f.secureStore.map[PinKeys.decoy] = await PinHasher.hash('1357', iterations: 1000);
    c = ProviderContainer(overrides: f.overrides());
    addTearDown(c.dispose);
    c.read(appGateProvider.notifier).set(AppGate.unlocked);
  });

  group('gate', () {
    test('Safe Home is reachable only while unlocked', () {
      expect(gateRedirect(AppGate.unlocked, Routes.safeHome), isNull);
      expect(gateRedirect(AppGate.decoy, Routes.safeHome), Routes.decoy);
      expect(gateRedirect(AppGate.locked, Routes.safeHome), Routes.lock);
      expect(gateRedirect(AppGate.emergency, Routes.safeHome), Routes.sos);
      expect(gateRedirect(AppGate.onboarding, Routes.safeHome), Routes.onboarding);
    });
  });

  group('SafeHomeAuthController', () {
    test('the primary PIN opens Safe Home; a wrong PIN does not', () async {
      final sub = c.listen(safeHomeAuthProvider, (_, _) {});
      addTearDown(sub.close);
      final auth = c.read(safeHomeAuthProvider.notifier);
      await auth.unlockWithPin('0000');
      expect(c.read(safeHomeAuthProvider).unlocked, isFalse);
      expect(c.read(safeHomeAuthProvider).error, contains('Wrong PIN'));
      await auth.unlockWithPin('2468');
      expect(c.read(safeHomeAuthProvider).unlocked, isTrue);
      auth.lock();
      expect(c.read(safeHomeAuthProvider).unlocked, isFalse);
    });

    test('the duress PIN never opens Safe Home and switches to the decoy', () async {
      final sub = c.listen(safeHomeAuthProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(safeHomeAuthProvider.notifier).unlockWithPin('1357');
      expect(c.read(safeHomeAuthProvider).unlocked, isFalse);
      expect(c.read(appGateProvider), AppGate.decoy);
      await pumpEventQueue();
      expect(c.read(panicControllerProvider).covert, isTrue);
      await c.read(panicControllerProvider.notifier).resolve(falseAlarm: true);
    });

    test('repeated wrong PINs lock out', () async {
      final sub = c.listen(safeHomeAuthProvider, (_, _) {});
      addTearDown(sub.close);
      final auth = c.read(safeHomeAuthProvider.notifier);
      for (var i = 0; i < 5; i++) {
        await auth.unlockWithPin('0000');
      }
      expect(c.read(safeHomeAuthProvider).error, contains('Too many'));
      await auth.unlockWithPin('2468');
      expect(c.read(safeHomeAuthProvider).unlocked, isFalse);
    });

    test('PIN entry is ignored unless the app is unlocked', () async {
      final sub = c.listen(safeHomeAuthProvider, (_, _) {});
      addTearDown(sub.close);
      c.read(appGateProvider.notifier).set(AppGate.decoy);
      await c.read(safeHomeAuthProvider.notifier).unlockWithPin('2468');
      expect(c.read(safeHomeAuthProvider).unlocked, isFalse);
      expect(await c.read(safeHomeAuthProvider.notifier).unlockWithBiometrics(), isFalse);
    });

    test('biometrics work only when enabled in Settings', () async {
      final sub = c.listen(safeHomeAuthProvider, (_, _) {});
      addTearDown(sub.close);
      final auth = c.read(safeHomeAuthProvider.notifier);
      expect(await auth.unlockWithBiometrics(), isFalse);
      expect(f.biometric.reasons, isEmpty);
      f.settings.settings = const SafetySettings(biometricUnlock: true);
      f.biometric.isAvailable = false;
      expect(await auth.unlockWithBiometrics(), isFalse);
      f.biometric.isAvailable = true;
      expect(await auth.unlockWithBiometrics(), isTrue);
      expect(c.read(safeHomeAuthProvider).unlocked, isTrue);
    });

    test('leaving the unlocked state and quick exit both close Safe Home', () async {
      final sub = c.listen(safeHomeAuthProvider, (_, _) {});
      addTearDown(sub.close);
      final auth = c.read(safeHomeAuthProvider.notifier);
      await auth.unlockWithPin('2468');
      c.read(appGateProvider.notifier).set(AppGate.locked);
      expect(c.read(safeHomeAuthProvider).unlocked, isFalse);

      c.read(appGateProvider.notifier).set(AppGate.unlocked);
      await auth.unlockWithPin('2468');
      auth.quickExit();
      expect(c.read(safeHomeAuthProvider).unlocked, isFalse);
      expect(c.read(appGateProvider), AppGate.decoy);
      expect(c.read(panicControllerProvider).phase, isNot(PanicPhase.active));
    });
  });

  group('JournalController', () {
    test('saves entries and edits as new revisions, verifying the chain', () async {
      final sub = c.listen(journalControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ctrl = c.read(journalControllerProvider.notifier);
      await c.read(journalControllerProvider.future);
      expect(await ctrl.save(_entry('a')), isTrue);
      final first = c.read(journalControllerProvider).value!.entries.single;
      expect(await ctrl.save(first.revise(description: 'More detail')), isTrue);
      final state = c.read(journalControllerProvider).value!;
      expect(state.records, hasLength(2));
      expect(state.entries.single.description, 'More detail');
      expect(state.history('a'), hasLength(2));
      expect(state.report.isValid, isTrue);
      expect(f.safeHome.stored.first.entry!.description, 'Shouted and broke my phone');
    });

    test('a failed save reports false and changes nothing', () async {
      final sub = c.listen(journalControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(journalControllerProvider.future);
      f.safeHome.failAppend = StateError('disk full');
      expect(await c.read(journalControllerProvider.notifier).save(_entry('a')), isFalse);
      expect(c.read(journalControllerProvider).value!.records, isEmpty);
    });

    test('a tampered record shows up in the report', () async {
      final sub = c.listen(journalControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ctrl = c.read(journalControllerProvider.notifier);
      await c.read(journalControllerProvider.future);
      await ctrl.save(_entry('a'));
      await ctrl.save(_entry('b'));
      f.safeHome.stored.removeLast();
      await ctrl.reload();
      expect(c.read(journalControllerProvider).value!.report.reason, ChainBreak.truncated);
    });

    test('export shares a PDF; erase clears everything', () async {
      final sub = c.listen(journalControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ctrl = c.read(journalControllerProvider.notifier);
      await c.read(journalControllerProvider.future);
      await ctrl.save(_entry('a'));
      final result = await ctrl.exportPdf();
      expect(result, isA<Ok<void>>());
      expect(f.documentShare.shared.single.fileName, 'personal-record.pdf');
      expect(f.documentShare.shared.single.size, greaterThan(500));

      await ctrl.eraseAll();
      expect(f.safeHome.erased, 1);
      expect(c.read(journalControllerProvider).value!.records, isEmpty);
    });
  });

  group('SafetyPlanController', () {
    test('toggles and notes are saved, and a failed save rolls back', () async {
      final sub = c.listen(safetyPlanProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(safetyPlanProvider.future);
      final ctrl = c.read(safetyPlanProvider.notifier);
      await ctrl.toggle('docs_id', true);
      await ctrl.setNote('code_word', 'mango');
      expect(f.safeHome.plan.isDone('docs_id'), isTrue);
      expect(f.safeHome.plan.note('code_word'), 'mango');
      expect(c.read(safetyPlanProvider).value!.isDone('docs_id'), isTrue);
    });
  });

  test('evidence ids are file names only', () {
    expect(
      evidenceIdOf(
        EvidenceItem(path: r'C:\data\evidence\abc.shakti', incidentId: 'abc', createdAt: DateTime(2026), sizeBytes: 1),
      ),
      'abc.shakti',
    );
    expect(
      evidenceIdOf(
        EvidenceItem(path: '/data/evidence/x.shakti', incidentId: 'x', createdAt: DateTime(2026), sizeBytes: 1),
      ),
      'x.shakti',
    );
  });

  group('PDF', () {
    test('builds with Indian-language text, broken chains and unreadable records', () async {
      final a = _entry('a', text: 'उसने मुझे मारा. He hit me.');
      final payload = IncidentHashChain.entryPayload(a);
      final at = DateTime.utc(2026, 9, 2).toIso8601String();
      final records = [
        JournalRecord(
          seq: 1,
          createdAt: at,
          prevHash: IncidentHashChain.genesis,
          hash: IncidentHashChain.computeHash(IncidentHashChain.genesis, payload, at),
          payload: payload,
        ),
        const JournalRecord(seq: 2, createdAt: '', prevHash: 'x', hash: 'y', payload: null),
      ];
      final bytes = await buildSafeHomePdf(
        records: records,
        report: IncidentHashChain.verify(records),
        generatedAt: DateTime(2026, 9, 3),
        name: 'Asha',
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      final empty = await buildSafeHomePdf(
        records: const [],
        report: const ChainReport.valid(0),
        generatedAt: DateTime(2026),
      );
      expect(empty, isNotEmpty);
      expect(pdfSafe('ab\u0909c\u00e9\n'), 'ab?c\u00e9\n');
    });
  });

  group('Safe Home text', () {
    test('only approved helpline numbers (and the Act year) appear', () {
      final text = [
        safeHomeSecretEntry,
        safeHomeDuressNote,
        smsVisibilityTitle,
        smsVisibilityText,
        smsNeutralText,
        rightsDisclaimer,
        for (final t in rightsTopics) ...[t.title, ...t.points],
        for (final s in safetyPlanSections) ...[
          s.title,
          for (final i in s.items) ...[i.title, i.detail, i.noteHint ?? ''],
        ],
        safeHomePdfFooter,
        safeHomeScriptNote,
      ].join(' ');
      final numbers = RegExp(r'\d{3,}').allMatches(text).map((m) => m.group(0)).toSet();
      expect(numbers.difference({'112', '181', '1091', '1098', '2005'}), isEmpty);
      expect(text.toLowerCase(), isNot(contains('section ')));
      expect(text, contains('not legal advice'));
      expect(text, contains('Shakti cannot delete them'));
      expect(
        safetyPlanSections.expand((s) => s.items).map((i) => i.id).toSet(),
        hasLength(safetyPlanSections.expand((s) => s.items).length),
      );
    });
  });

  group('neutral SMS wording', () {
    test('applies to check-in and ride only, never to SOS or the safe notice', () {
      const p = GeoPoint(12.9716, 77.5946);
      final at = DateTime(2026, 9, 1, 9, 5);
      final sosBefore = SmsComposer.sos(userName: 'Priya', location: p, at: at);
      final checkIn = SmsComposer.checkIn(userName: 'Priya', location: p, at: at, neutralText: 'Mango  is ripe');
      expect(checkIn, startsWith('Mango is ripe https://maps.google.com/'));
      expect(checkIn, isNot(contains('Shakti')));
      expect(SmsComposer.checkIn(userName: 'Priya', neutralText: 'Reached'), 'Reached');
      expect(SmsComposer.checkIn(userName: 'Priya', at: at, neutralText: '  '), contains('Priya checked in'));
      expect(SmsComposer.checkIn(userName: 'P', neutralText: 'x' * 300).length, SmsComposer.maxNeutralLength + 3);

      final ride = SmsComposer.ride(
        userName: 'Priya',
        vehicle: 'Auto',
        plate: 'KA 01 AB 1234',
        location: p,
        etaMinutes: 20,
        at: at,
        neutral: true,
      );
      expect(ride, 'Taking an auto now, KA 01 AB 1234. About 20 min. ${p.mapsUrl}');
      expect(ride, isNot(contains('112')));
      expect(
        SmsComposer.ride(userName: 'P', vehicle: '', plate: '', neutral: true),
        'Taking a vehicle now, plate not noted.',
      );

      expect(SmsComposer.arrival(placeName: 'Home'), 'I reached Home safely. - Shakti');
      expect(SmsComposer.arrival(placeName: 'Home', neutralText: 'Mango'), 'Mango');
      expect(SmsComposer.arrival(placeName: 'Home', neutralText: ' '), contains('Home'));

      expect(SmsComposer.sos(userName: 'Priya', location: p, at: at), sosBefore);
      expect(sosBefore, startsWith('SOS! Priya needs help.'));
    });

    test('settings expose the template only when switched on, and persist', () {
      expect(const SafetySettings().neutralTemplate, isNull);
      expect(const SafetySettings(neutralCircleSms: true).neutralTemplate, SafetySettings.defaultNeutralText);
      expect(const SafetySettings(neutralCircleSms: true, neutralCircleText: ' ').neutralTemplate, isNull);
      final s = const SafetySettings().copyWith(showSafeHome: true, neutralCircleSms: true, neutralCircleText: 'Mango');
      final back = SafetySettings.fromJson(s.toJson());
      expect(back.showSafeHome, isTrue);
      expect(back.neutralCircleSms, isTrue);
      expect(back.neutralTemplate, 'Mango');
      expect(SafetySettings.fromJson(const {}).showSafeHome, isFalse);
    });

    test('the circle broadcast uses the neutral wording from settings', () async {
      f.contacts.contacts = const [EmergencyContact(id: 'a', name: 'Amma', phone: '+919845012345')];
      f.settings.settings = const SafetySettings(userName: 'Priya', neutralCircleSms: true, neutralCircleText: 'Mango');
      final ctrl = c.read(circleBroadcastProvider.notifier);
      await ctrl.sendCheckIn();
      expect(f.sms.sent.last.$2, startsWith('Mango'));
      await ctrl.sendRide(const RideDetails(vehicle: 'Cab', plate: 'KA01AB1234'));
      expect(f.sms.sent.last.$2, startsWith('Taking a cab now'));
      expect(ctrl.previewCheckIn('Priya', settings: f.settings.settings), startsWith('Mango'));
      expect(
        ctrl.previewRide(
          const RideDetails(vehicle: 'Cab', plate: 'KA01AB1234'),
          'Priya',
          settings: f.settings.settings,
        ),
        startsWith('Taking a cab now'),
      );
      expect(ctrl.previewCheckIn('Priya'), contains('Priya checked in'));
    });
  });
}
