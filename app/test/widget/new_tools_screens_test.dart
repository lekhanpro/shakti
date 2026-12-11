import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/router/tools_sheet.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/domain/engines/pin_hasher.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/check_in/application/check_in_controller.dart';
import 'package:shakti/features/check_in/presentation/check_in_screen.dart';
import 'package:shakti/features/home/application/home_providers.dart';
import 'package:shakti/features/home/presentation/home_screen.dart';
import 'package:shakti/features/safety_map/presentation/safety_pack_screen.dart';
import 'package:shakti/features/trip/presentation/where_are_you_screen.dart';

import '../fakes/fakes.dart';

Future<ProviderContainer> _pump(WidgetTester tester, Fakes f, Widget screen) async {
  const size = Size(400, 900);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final c = ProviderContainer(overrides: f.overrides());
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: const MediaQueryData(size: size, disableAnimations: true),
          child: screen,
        ),
      ),
    ),
  );
  await tester.pump();
  return c;
}

void main() {
  testWidgets('Tools sheet lists the new tools', (tester) async {
    expect(shaktiTools.map((t) => t.label), containsAll(['Check on me', 'Where are you?', 'Offline pack']));
  });

  testWidgets('Check on me: empty state, then an awaiting prompt confirmed with the PIN', (tester) async {
    final f = Fakes();
    f.secureStore.map[PinKeys.primary] = await tester.runAsync(() => PinHasher.hash('2580', iterations: 1000)) ?? '';
    CheckInController.tickEvery = const Duration(hours: 1);
    final c = await _pump(tester, f, const CheckInScreen());
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No check-ins yet'), findsOneWidget);
    expect(find.byKey(const ValueKey('check-in-add')), findsOneWidget);

    await tester.runAsync(() => c.read(checkInControllerProvider.notifier).add(hour: 10, minute: 1));
    f.clock.advance(const Duration(minutes: 2));
    await tester.runAsync(() => c.read(checkInControllerProvider.notifier).tick());
    await tester.pump();
    expect(find.byKey(const ValueKey('check-in-awaiting')), findsOneWidget);
    expect(find.text('Are you safe?'), findsWidgets);
    expect(find.byType(Switch), findsOneWidget);
    expect(find.byTooltip('Delete check-in at 10:01 AM'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('check-in-confirm')));
    await tester.pumpAndSettle();
    expect(find.text("I'm safe"), findsWidgets);
  });

  testWidgets('Offline pack shows status, radius choices and attribution', (tester) async {
    final f = Fakes();
    f.havenCache.savedPack = HavenPack(
      center: const GeoPoint(12.97, 77.59),
      radiusM: 10000,
      updatedAt: f.clock.now().subtract(const Duration(days: 40)),
      count: 2,
      label: 'Bengaluru',
    );
    f.havenCache.havens = List.of(f.havens.havens);
    await _pump(tester, f, const SafetyPackScreen());
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Pack saved'), findsOneWidget);
    expect(find.textContaining('Bengaluru'), findsOneWidget);
    expect(find.textContaining('Over a month old'), findsOneWidget);
    expect(find.text('2 places on this phone'), findsOneWidget);
    expect(find.byKey(const ValueKey('pack-radius-15000')), findsOneWidget);
    expect(find.text('Refresh pack'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);
  });

  testWidgets('Where are you: lists contacts and sends to the chosen one', (tester) async {
    final f = Fakes();
    f.contacts.contacts = const [
      EmergencyContact(id: 'a', name: 'Amma', phone: '+919845012345'),
      EmergencyContact(id: 'b', name: 'Ravi', phone: '+919845012346', isActive: false),
    ];
    await _pump(tester, f, const WhereAreYouScreen());
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Amma'), findsOneWidget);
    expect(find.text('Ravi'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('where-b')));
    await tester.pumpAndSettle();
    expect(find.text('Send to Ravi?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('where-send')));
    await tester.pumpAndSettle();
    expect(f.sms.sent.single.$1, ['+919845012346']);
    expect(find.textContaining('Location handed to SMS for Ravi'), findsOneWidget);
  });

  testWidgets('Home shows an open check-in from state, without waiting for an event', (tester) async {
    final f = Fakes();
    final c = ProviderContainer(overrides: f.overrides());
    addTearDown(c.dispose);
    await tester.runAsync(() async {
      await c.read(checkInControllerProvider.notifier).add(hour: 10, minute: 1);
      f.clock.advance(const Duration(minutes: 2));
      await c.read(checkInControllerProvider.notifier).tick();
    });
    const size = Size(400, 900);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: true),
            child: HomeScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('home-check-in-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-check-in-confirm')), findsOneWidget);
  });

  testWidgets('Where are you: no contacts offers to add one', (tester) async {
    await _pump(tester, Fakes(), const WhereAreYouScreen());
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No contacts yet'), findsOneWidget);
    expect(find.text('Add a contact'), findsOneWidget);
  });
}
