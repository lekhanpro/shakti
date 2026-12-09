import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/di/providers.dart';
import 'package:shakti/core/result.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/trip/application/circle_broadcast.dart';

import '../fakes/fakes.dart';

void main() {
  late Fakes f;
  late ProviderContainer c;

  const ride = RideDetails(
    vehicle: 'Cab',
    plate: 'ka01ab1234',
    driver: 'Ramesh',
    destination: 'Indiranagar',
    etaMinutes: 30,
  );

  void addContacts() => f.contacts.contacts = const [
    EmergencyContact(id: 'a', name: 'Amma', phone: '+919845012345'),
    EmergencyContact(id: 'b', name: 'Ravi', phone: '+919845012346', priority: 2),
    EmergencyContact(
      id: 'c',
      name: 'Paused',
      phone: '+919845012347',
      isActive: false,
    ),
  ];

  CircleBroadcastController ctrl() => c.read(circleBroadcastProvider.notifier);

  setUp(() {
    f = Fakes();
    f.settings.settings = const SafetySettings(userName: 'Priya');
    c = ProviderContainer(overrides: f.overrides());
  });
  tearDown(() => c.dispose());

  test('starts idle', () {
    expect(c.read(circleBroadcastProvider), isA<BroadcastIdle>());
  });

  test('fails without active contacts and sends nothing', () async {
    final r = await ctrl().sendRide(ride);
    expect(r, isA<BroadcastFailed>());
    expect((r as BroadcastFailed).reason, contains('trusted contact'));
    expect(f.sms.sent, isEmpty);
    expect(c.read(circleBroadcastProvider), same(r));
  });

  test('fails without SMS permission', () async {
    addContacts();
    f.sms.permission = false;
    final r = await ctrl().sendCheckIn();
    expect((r as BroadcastFailed).reason, contains('SMS permission'));
    expect(f.sms.sent, isEmpty);
  });

  test('ride goes to active contacts with formatted plate and location', () async {
    addContacts();
    final r = await ctrl().sendRide(ride);
    expect(r, isA<BroadcastSent>());
    final sent = r as BroadcastSent;
    expect(sent.recipients, 2);
    expect(f.sms.sent, hasLength(1));
    final (phones, message) = f.sms.sent.single;
    expect(phones, ['+919845012345', '+919845012346']);
    expect(message, same(sent.message));
    expect(message, contains('Priya is starting a cab ride'));
    expect(message, contains('KA 01 AB 1234'));
    expect(message, contains(FakeLocationService.defaultFix.point.mapsUrl));
    expect(c.read(circleBroadcastProvider), isA<BroadcastSent>());
  });

  test('check-in goes to active contacts', () async {
    addContacts();
    final r = await ctrl().sendCheckIn();
    expect((r as BroadcastSent).message, contains('Priya checked in'));
  });

  test('SMS error becomes a failure with the reason', () async {
    addContacts();
    f.sms.failWith = 'Radio off';
    final r = await ctrl().sendRide(ride);
    expect((r as BroadcastFailed).reason, 'Radio off');
  });

  test('zero handed-off messages is a failure', () async {
    addContacts();
    f.sms.result = 0;
    final r = await ctrl().sendCheckIn();
    expect(r, isA<BroadcastFailed>());
  });

  test('location failure still sends without a link', () async {
    addContacts();
    f.location.error = 'GPS off';
    final r = await ctrl().sendRide(ride);
    expect((r as BroadcastSent).message, contains('Location unavailable'));
    expect(f.sms.sent, hasLength(1));
  });

  test('settings failure falls back to a neutral name', () async {
    addContacts();
    f.settings.failLoad = true;
    final r = await ctrl().sendCheckIn();
    expect((r as BroadcastSent).message, startsWith('A Shakti user'));
  });

  test('a second send while sending is ignored', () async {
    addContacts();
    f.sms.pendingResult = Completer();
    final first = ctrl().sendCheckIn();
    await Future<void>.delayed(Duration.zero);
    for (var i = 0; i < 5 && f.sms.sent.isEmpty; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(c.read(circleBroadcastProvider), isA<BroadcastSending>());
    final second = await ctrl().sendRide(ride);
    expect(second, isA<BroadcastSending>());
    f.sms.pendingResult!.complete(const Ok(2));
    expect(await first, isA<BroadcastSent>());
    expect(f.sms.sent, hasLength(1));
  });

  test('an unexpected storage error never leaves it sending', () async {
    final broken = ProviderContainer(
      overrides: [
        ...f.overrides(),
        contactRepositoryProvider.overrideWithValue(_BrokenContacts()),
      ],
    );
    addTearDown(broken.dispose);
    final r = await broken.read(circleBroadcastProvider.notifier).sendCheckIn();
    expect(r, isA<BroadcastFailed>());
    expect(broken.read(circleBroadcastProvider), isA<BroadcastFailed>());
  });

  test('previews use the clock and reset returns to idle', () async {
    addContacts();
    final preview = ctrl().previewRide(ride, 'Priya');
    expect(preview, contains('10:00'));
    expect(preview, contains('KA 01 AB 1234'));
    expect(ctrl().previewCheckIn('Priya'), contains('Priya checked in'));
    expect(ctrl().lastKnownPoint(), FakeLocationService.defaultFix.point);
    await ctrl().sendCheckIn();
    ctrl().reset();
    expect(c.read(circleBroadcastProvider), isA<BroadcastIdle>());
  });
}

class _BrokenContacts extends FakeContactRepository {
  @override
  Future<List<EmergencyContact>> active() async =>
      throw StateError('database closed');
}
