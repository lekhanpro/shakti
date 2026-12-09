import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/escort/application/escort_controller.dart';
import 'package:shakti/features/trip/presentation/ride_screen.dart';

import '../fakes/fakes.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Fakes f, {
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
          child: const RideScreen(),
        ),
      ),
    ),
  );
  await tester.pump();
  return c;
}

void _withContacts(Fakes f) => f.contacts.contacts = const [
  EmergencyContact(id: 'a', name: 'Amma', phone: '+919845012345'),
  EmergencyContact(id: 'b', name: 'Ravi', phone: '+919845012346'),
];

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pump();
}

void main() {
  for (final width in [320.0, 400.0]) {
    testWidgets('lays out at ${width}px and 200% text', (tester) async {
      final f = Fakes();
      _withContacts(f);
      await _pump(tester, f, width: width, scale: 2);
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 15; i++) {
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -300),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('plate hint and preview follow the typed plate', (tester) async {
    final f = Fakes();
    _withContacts(f);
    await _pump(tester, f);
    expect(find.textContaining('For example KA 01 AB 1234'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('ride-plate')), 'ka01');
    await tester.pump();
    expect(find.textContaining('Check the plate'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('ride-plate')),
      'ka01ab1234',
    );
    await tester.pump();
    expect(find.text('Looks complete: KA 01 AB 1234'), findsOneWidget);
    await _scrollTo(tester, find.byKey(const ValueKey('ride-segments')));
    final preview = tester.widget<SelectableText>(
      find.byKey(const ValueKey('ride-preview')),
    );
    expect(preview.data, contains('Vehicle: KA 01 AB 1234'));
    expect(preview.data, contains('cab ride'));
    expect(preview.data, contains('https://maps.google.com/'));
    expect(
      find.byKey(const ValueKey('ride-segments')),
      findsOneWidget,
    );
  });

  testWidgets('vehicle and ETA chips change the preview', (tester) async {
    final f = Fakes();
    _withContacts(f);
    await _pump(tester, f);
    await tester.tap(find.bySemanticsLabel('Vehicle: Auto'));
    await tester.pump();
    await _scrollTo(tester, find.bySemanticsLabel('Expected trip time: 45 min'));
    await tester.tap(find.bySemanticsLabel('Expected trip time: 45 min'));
    await tester.pump();
    final preview = tester.widget<SelectableText>(
      find.byKey(const ValueKey('ride-preview')),
    );
    expect(preview.data, contains('auto ride'));
    expect(preview.data, contains('about 45 min'));
  });

  testWidgets('sends to active contacts and confirms honestly', (
    tester,
  ) async {
    final f = Fakes();
    _withContacts(f);
    await _pump(tester, f);
    await tester.enterText(
      find.byKey(const ValueKey('ride-plate')),
      'KA01AB1234',
    );
    await tester.enterText(
      find.byKey(const ValueKey('ride-driver')),
      'Ramesh',
    );
    await _scrollTo(tester, find.byKey(const ValueKey('ride-send')));
    expect(find.text('Send to 2 contacts'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ride-send')));
    await tester.pumpAndSettle();

    expect(f.sms.sent, hasLength(1));
    expect(f.sms.sent.single.$2, contains('Driver: Ramesh'));
    expect(find.byKey(const ValueKey('ride-result-ok')), findsOneWidget);
    expect(find.textContaining('not delivery'), findsWidgets);
  });

  testWidgets('shows the failure reason when SMS fails', (tester) async {
    final f = Fakes();
    _withContacts(f);
    f.sms.failWith = 'No signal';
    await _pump(tester, f);
    await _scrollTo(tester, find.byKey(const ValueKey('ride-send')));
    await tester.tap(find.byKey(const ValueKey('ride-send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ride-result-failed')), findsOneWidget);
    expect(find.text('No signal'), findsWidgets);
  });

  testWidgets('without contacts it asks to add one', (tester) async {
    await _pump(tester, Fakes());
    await _scrollTo(tester, find.text('Add a trusted contact first'));
    expect(find.text('Add a trusted contact first'), findsOneWidget);
    expect(find.byKey(const ValueKey('ride-send')), findsNothing);
  });

  testWidgets('optionally starts Walk With Me for the ETA', (tester) async {
    final f = Fakes();
    _withContacts(f);
    final c = await _pump(tester, f);
    await _scrollTo(tester, find.byKey(const ValueKey('ride-escort')));
    await tester.tap(find.byKey(const ValueKey('ride-escort')));
    await tester.pump();
    await _scrollTo(tester, find.byKey(const ValueKey('ride-send')));
    await tester.tap(find.byKey(const ValueKey('ride-send')));
    await tester.pump();
    await tester.pump();

    final escort = c.read(escortControllerProvider);
    expect(escort.running, isTrue);
    expect(escort.total, const Duration(minutes: 30));
    c.read(escortControllerProvider.notifier).reset();
    await tester.pump();
  });
}
