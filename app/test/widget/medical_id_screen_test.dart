import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/router/gate.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/medical/presentation/medical_id_screen.dart';

import '../fakes/fakes.dart';

const _filled = SafetySettings(
  userName: 'Priya Sharma',
  bloodGroup: 'O+',
  allergies: 'Penicillin',
  medicalNotes: 'Asthma',
);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Fakes f, {
  AppGate gate = AppGate.unlocked,
  double width = 400,
  double scale = 1,
}) async {
  final size = Size(width, 900);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final c = ProviderContainer(overrides: f.overrides());
  addTearDown(c.dispose);
  c.read(appGateProvider.notifier).set(gate);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: const MedicalIdScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  testWidgets('unlocked shows the card, contacts and 112', (tester) async {
    final f = Fakes();
    f.settings.settings = _filled;
    f.contacts.contacts = const [
      EmergencyContact(id: 'a', name: 'Amma', phone: '+919845012345'),
      EmergencyContact(
        id: 'b',
        name: 'Paused',
        phone: '+919845012346',
        isActive: false,
      ),
    ];
    await _pump(tester, f);
    expect(find.text('Priya Sharma'), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);
    expect(find.text('Penicillin'), findsOneWidget);
    expect(find.text('Asthma'), findsOneWidget);
    expect(find.bySemanticsLabel('Call Amma, Family'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Paused')), findsNothing);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Call 112, Emergency'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('medical-edit')), findsOneWidget);
  });

  testWidgets('edit saves blood group, allergies, notes and lock opt-in', (
    tester,
  ) async {
    final f = Fakes();
    f.settings.settings = const SafetySettings(userName: 'Priya');
    await _pump(tester, f);
    expect(find.text('Unknown'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('medical-edit')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('medical-blood')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AB-').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('medical-allergies')),
      ' Peanuts ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('medical-notes')),
      'Diabetic',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('medical-on-lock')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('medical-on-lock')));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('medical-save')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('medical-save')));
    await tester.pumpAndSettle();

    final s = f.settings.settings;
    expect(s.bloodGroup, 'AB-');
    expect(s.allergies, 'Peanuts');
    expect(s.medicalNotes, 'Diabetic');
    expect(s.medicalIdOnLock, isTrue);
    expect(s.userName, 'Priya');
    expect(find.byKey(const ValueKey('medical-card')), findsOneWidget);
    expect(find.text('Peanuts'), findsOneWidget);
  });

  testWidgets('locked without opt-in hides the details', (tester) async {
    final f = Fakes();
    f.settings.settings = _filled;
    await _pump(tester, f, gate: AppGate.locked);
    expect(find.byKey(const ValueKey('medical-hidden')), findsOneWidget);
    expect(find.text('Penicillin'), findsNothing);
    expect(find.byKey(const ValueKey('medical-edit')), findsNothing);
    expect(find.bySemanticsLabel('Call 112, Emergency'), findsOneWidget);
  });

  testWidgets('locked in stealth mode hides the details', (tester) async {
    final f = Fakes();
    f.settings.settings = _filled.copyWith(
      medicalIdOnLock: true,
      stealthMode: true,
    );
    await _pump(tester, f, gate: AppGate.locked);
    expect(find.byKey(const ValueKey('medical-hidden')), findsOneWidget);
    expect(find.text('Penicillin'), findsNothing);
  });

  testWidgets('locked with opt-in shows read-only details', (tester) async {
    final f = Fakes();
    f.settings.settings = _filled.copyWith(medicalIdOnLock: true);
    await _pump(tester, f, gate: AppGate.locked, width: 320, scale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Penicillin'), findsOneWidget);
    expect(find.byKey(const ValueKey('medical-edit')), findsNothing);
  });
}
