import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/domain/entities/danger_listener.dart';
import 'package:shakti/features/danger_listener/presentation/danger_listener_screen.dart';

import '../fakes/fakes.dart';

Future<ProviderContainer> _pump(WidgetTester tester, Fakes f) async {
  const size = Size(400, 2400);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final c = ProviderContainer(overrides: f.overrides());
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: const MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: true),
          child: DangerListenerScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

/// Unmounts the screen and disposes the container so no timer outlives the test.
Future<void> _close(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  c.dispose();
}

void main() {
  testWidgets('first visit explains the listener before it can be turned on', (tester) async {
    final f = Fakes();
    final c = await _pump(tester, f);

    expect(find.text('Before you turn this on'), findsOneWidget);
    expect(find.textContaining('No audio ever leaves it'), findsOneWidget);
    expect(find.textContaining('Nothing is recorded or saved'), findsOneWidget);
    expect(find.textContaining('False alarms can happen'), findsOneWidget);
    expect(find.textContaining('never calls 112'), findsOneWidget);
    expect(f.dangerDetector.starts, 0);

    await tester.tap(find.text('I understand, turn it on'));
    await tester.pumpAndSettle();

    expect(f.dangerSettings.value.consentGiven, isTrue);
    expect(f.dangerSettings.value.enabled, isTrue);
    expect(f.dangerDetector.isRunning, isTrue);
    expect(f.dangerDetector.permissionRequests.first, isTrue);
    expect(find.text('Danger listener'), findsWidgets);
    expect(find.text('Listening'), findsOneWidget);
    await _close(tester, c);
  });

  testWidgets('test mode shows a live meter and stops when the screen closes', (tester) async {
    final f = Fakes();
    f.dangerSettings.set(const DangerListenerSettings(consentGiven: true));
    final c = await _pump(tester, f);

    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(f.dangerDetector.isRunning, isTrue);
    expect(find.text('Listening for a detection...'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Microphone level')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(f.dangerDetector.isRunning, isFalse);
    c.dispose();
  });

  testWidgets('every switch row is at least 48 dp tall', (tester) async {
    final f = Fakes();
    f.dangerSettings.set(const DangerListenerSettings(consentGiven: true, enabled: true));
    final c = await _pump(tester, f);
    for (final e in find.byType(Switch).evaluate()) {
      expect(tester.getSize(find.byWidget(e.widget)).height, greaterThanOrEqualTo(48));
    }
    await _close(tester, c);
  });
}
