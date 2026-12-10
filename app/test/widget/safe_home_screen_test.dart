import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shakti/core/router/app_router.dart';
import 'package:shakti/core/router/gate.dart';
import 'package:shakti/core/router/routes.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/domain/engines/pin_hasher.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/home/application/home_providers.dart';
import 'package:shakti/features/lock/presentation/decoy_notes_screen.dart';
import 'package:shakti/features/safe_home/presentation/help_tab.dart';
import 'package:shakti/features/safe_home/presentation/journal_editor_screen.dart';
import 'package:shakti/features/safe_home/presentation/plan_tab.dart';
import 'package:shakti/features/safe_home/presentation/safe_home_screen.dart';

import '../fakes/fakes.dart';

const _size = Size(420, 900);

Future<Fakes> _fakes(WidgetTester tester) async {
  final f = Fakes();
  await tester.runAsync(() async {
    f.secureStore.map[PinKeys.primary] = await PinHasher.hash('2468', iterations: 1000);
    f.secureStore.map[PinKeys.decoy] = await PinHasher.hash('1357', iterations: 1000);
  });
  return f;
}

void _view(WidgetTester tester) {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<ProviderContainer> _pump(WidgetTester tester, Fakes f) async {
  _view(tester);
  final c = ProviderContainer(overrides: f.overrides());
  addTearDown(c.dispose);
  c.read(appGateProvider.notifier).set(AppGate.unlocked);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const MediaQuery(
          data: MediaQueryData(size: _size, disableAnimations: true),
          child: SafeHomeScreen(),
        ),
      ),
    ),
  );
  await tester.pump();
  return c;
}

Future<void> _unlock(WidgetTester tester, [String pin = '2468']) async {
  for (final d in pin.split('')) {
    await tester.tap(find.byKey(ValueKey('pin-$d')));
    await tester.pump();
  }
  await tester.tap(find.byKey(const ValueKey('pin-submit')));
  // PBKDF2 verification runs on a real isolate, outside the fake clock.
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view inside its own scrollable, then settles.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  final page = find.byType(JournalEditorScreen).evaluate().isNotEmpty
      ? find.byType(JournalEditorScreen)
      : find.byType(PlanTab);
  final scrollable = find.descendant(of: page, matching: find.byType(Scrollable)).first;
  for (final delta in [200.0, -200.0]) {
    if (finder.evaluate().isNotEmpty) break;
    try {
      await tester.scrollUntilVisible(finder, delta, scrollable: scrollable, maxScrolls: 30);
    } on StateError {
      // Not in this direction; try the other one.
    }
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

JournalEntry _entry(String id, String text, {int revision = 1}) => JournalEntry(
  entryId: id,
  revision: revision,
  occurredAt: DateTime(2026, 9, 1, 21, 30),
  kind: IncidentKind.physical,
  description: text,
);

void main() {
  testWidgets('asks for the PIN, hides content until then, and keeps the screen secure', (tester) async {
    final f = await _fakes(tester);
    f.settings.settings = const SafetySettings(secureScreen: false);
    await f.safeHome.append(_entry('a', 'Pushed me against the wall'));
    await _pump(tester, f);
    expect(f.nativeGuard.secureScreen, isTrue);
    expect(find.text('Enter your PIN'), findsOneWidget);
    expect(find.textContaining('Pushed me'), findsNothing);
    expect(find.bySemanticsLabel('Quick exit'), findsOneWidget);

    await _unlock(tester, '0000');
    expect(find.text('Wrong PIN. Try again.'), findsOneWidget);
    expect(find.textContaining('Pushed me'), findsNothing);

    await _unlock(tester);
    expect(find.textContaining('Pushed me'), findsOneWidget);
    expect(find.text('Records unchanged'), findsOneWidget);

    // Leaving restores the user's own secure-screen choice.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump();
    expect(f.nativeGuard.secureScreen, isFalse);
  });

  testWidgets('hiding the app re-locks and closes the open editor', (tester) async {
    final f = await _fakes(tester);
    await f.safeHome.append(_entry('a', 'Private words'));
    await _pump(tester, f);
    await _unlock(tester);
    await tester.tap(find.byKey(const ValueKey('journal-entry-a')));
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorScreen), findsOneWidget);

    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorScreen), findsNothing);
    expect(find.text('Enter your PIN'), findsOneWidget);
    expect(find.textContaining('Private words'), findsNothing);
  });

  testWidgets('lists the latest version of each entry and shows edits', (tester) async {
    final f = await _fakes(tester);
    await f.safeHome.append(_entry('a', 'First version'));
    await f.safeHome.append(_entry('a', 'Second version', revision: 2));
    await f.safeHome.append(_entry('b', 'Another day'));
    await _pump(tester, f);
    await _unlock(tester);
    expect(find.text('Second version'), findsOneWidget);
    expect(find.text('First version'), findsNothing);
    expect(find.byKey(const ValueKey('journal-edited-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('journal-edited-b')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Physical, .*Edited once')), findsOneWidget);
  });

  testWidgets('a broken chain is shown as changed records', (tester) async {
    final f = await _fakes(tester);
    await f.safeHome.append(_entry('a', 'One'));
    await f.safeHome.append(_entry('b', 'Two'));
    f.safeHome.stored.removeAt(0);
    await _pump(tester, f);
    await _unlock(tester);
    expect(find.text('Records were changed'), findsOneWidget);
  });

  testWidgets('the editor validates, saves a new entry, and an edit adds a version', (tester) async {
    final f = await _fakes(tester);
    await _pump(tester, f);
    await _unlock(tester);
    expect(find.text('Nothing written yet'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('journal-new')));
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorScreen), findsOneWidget);
    await _reveal(tester, find.byKey(const ValueKey('editor-save')));
    await tester.tap(find.byKey(const ValueKey('editor-save')));
    await tester.pumpAndSettle();
    expect(find.text('Write a few words about what happened.'), findsOneWidget);
    expect(f.safeHome.stored, isEmpty);

    await _reveal(tester, find.byKey(const ValueKey('editor-kind-threats')));
    await tester.tap(find.byKey(const ValueKey('editor-kind-threats')));
    await tester.enterText(find.byKey(const ValueKey('editor-description')), 'Threatened to take the children');
    await tester.enterText(find.byKey(const ValueKey('editor-witnesses')), 'Neighbour aunty');
    await _reveal(tester, find.byKey(const ValueKey('editor-save')));
    await tester.tap(find.byKey(const ValueKey('editor-save')));
    await tester.pumpAndSettle();
    expect(find.byType(JournalEditorScreen), findsNothing);
    expect(f.safeHome.stored, hasLength(1));
    final saved = f.safeHome.stored.single.entry!;
    expect(saved.kind, IncidentKind.threats);
    expect(saved.witnesses, 'Neighbour aunty');
    expect(find.text('Threatened to take the children'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('journal-entry-${saved.entryId}')));
    await tester.pumpAndSettle();
    expect(find.text('Edit entry'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('editor-description')), 'Threatened again');
    await _reveal(tester, find.byKey(const ValueKey('editor-save')));
    await tester.tap(find.byKey(const ValueKey('editor-save')));
    await tester.pumpAndSettle();
    expect(f.safeHome.stored, hasLength(2));
    expect(f.safeHome.stored.last.entry!.revision, 2);
    expect(f.safeHome.stored.first.entry!.description, 'Threatened to take the children');
    expect(find.text('Threatened again'), findsOneWidget);
  });

  testWidgets('evidence vault recordings can be attached by id', (tester) async {
    final f = await _fakes(tester);
    f.audio.items.add(
      EvidenceItem(
        path: '/vault/evidence/inc1.shakti',
        incidentId: 'inc1',
        createdAt: DateTime(2026, 9, 1),
        sizeBytes: 10,
      ),
    );
    await _pump(tester, f);
    await _unlock(tester);
    await tester.tap(find.byKey(const ValueKey('journal-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('editor-description')), 'Recorded the shouting');
    await _reveal(tester, find.byKey(const ValueKey('editor-evidence-inc1.shakti')));
    await tester.tap(find.byKey(const ValueKey('editor-evidence-inc1.shakti')));
    await tester.pump();
    await _reveal(tester, find.byKey(const ValueKey('editor-save')));
    await tester.tap(find.byKey(const ValueKey('editor-save')));
    await tester.pumpAndSettle();
    expect(f.safeHome.stored.single.entry!.evidenceIds, ['inc1.shakti']);
    expect(find.text('1 recording attached'), findsOneWidget);
  });

  testWidgets('helplines open the dialer and export warns before sharing', (tester) async {
    final f = await _fakes(tester);
    await f.safeHome.append(_entry('a', 'Something happened'));
    await _pump(tester, f);
    await _unlock(tester);
    final call181 = find.byKey(const ValueKey('safe-home-call-181'));
    expect(tester.getSize(call181).height, greaterThanOrEqualTo(48));
    await tester.tap(call181);
    await tester.pump();
    expect(f.dialer.dialed, ['181']);

    await tester.tap(find.byKey(const ValueKey('journal-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export PDF'));
    await tester.pumpAndSettle();
    expect(find.text('Before you export'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(f.documentShare.shared, isEmpty);

    await tester.tap(find.byKey(const ValueKey('journal-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export PDF'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('journal-export-confirm')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(f.documentShare.shared.single.fileName, 'personal-record.pdf');
  });

  testWidgets('erase asks first and then clears the journal', (tester) async {
    final f = await _fakes(tester);
    await f.safeHome.append(_entry('a', 'Something happened'));
    await _pump(tester, f);
    await _unlock(tester);
    await tester.tap(find.byKey(const ValueKey('journal-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erase Safe Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('journal-erase-confirm')));
    await tester.pumpAndSettle();
    expect(f.safeHome.erased, 1);
    expect(find.text('Nothing written yet'), findsOneWidget);
  });

  testWidgets('plan and help tabs work offline and explain SMS visibility', (tester) async {
    final f = await _fakes(tester);
    await _pump(tester, f);
    await _unlock(tester);
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plan-item-docs_id')));
    await tester.pumpAndSettle();
    expect(f.safeHome.plan.isDone('docs_id'), isTrue);
    expect(find.text('1 of 11 steps done'), findsOneWidget);

    await _reveal(tester, find.byKey(const ValueKey('plan-note-code_word')));
    await tester.tap(find.byKey(const ValueKey('plan-note-code_word')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('plan-note-field-code_word')), 'mango');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(f.safeHome.plan.note('code_word'), 'mango');

    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rights-disclaimer')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('sms-visibility-card')),
      300,
      scrollable: find.descendant(of: find.byType(HelpTab), matching: find.byType(Scrollable)).first,
    );
    expect(find.textContaining('Shakti cannot delete them'), findsWidgets);
    expect(find.textContaining('press and hold the round Shakti badge'), findsOneWidget);
  });

  group('with the real router', () {
    Future<(ProviderContainer, GoRouter)> pumpApp(WidgetTester tester, Fakes f) async {
      _view(tester);
      final c = ProviderContainer(overrides: f.overrides());
      addTearDown(c.dispose);
      c.read(appGateProvider.notifier).set(AppGate.unlocked);
      final router = c.read(appRouterProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MediaQuery(
            data: const MediaQueryData(size: _size, disableAnimations: true),
            child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
          ),
        ),
      );
      await tester.pump();
      return (c, router);
    }

    testWidgets('quick exit from inside the editor lands on the decoy notes', (tester) async {
      final f = await _fakes(tester);
      final (c, router) = await pumpApp(tester, f);
      router.go(Routes.safeHome);
      await tester.pumpAndSettle();
      await _unlock(tester);
      await tester.tap(find.byKey(const ValueKey('journal-new')));
      await tester.pumpAndSettle();
      expect(find.byType(JournalEditorScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('safe-home-quick-exit')).last);
      await tester.pumpAndSettle();
      expect(c.read(appGateProvider), AppGate.decoy);
      expect(find.byType(DecoyNotesScreen), findsOneWidget);
      expect(find.byType(JournalEditorScreen), findsNothing);
      expect(find.byType(SafeHomeScreen), findsNothing);

      // Safe Home cannot be opened in decoy mode.
      router.go(Routes.safeHome);
      await tester.pumpAndSettle();
      expect(find.byType(SafeHomeScreen), findsNothing);
      expect(find.byType(DecoyNotesScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Settings: hidden by default, long-press on the badge opens it, toggle shows the entry', (
      tester,
    ) async {
      final f = await _fakes(tester);
      final (_, router) = await pumpApp(tester, f);
      router.go(Routes.settings);
      await tester.pumpAndSettle();
      expect(find.text('Safe Home'), findsNothing);

      await tester.longPress(find.byKey(const ValueKey('settings-mark')));
      await tester.pumpAndSettle();
      expect(find.byType(SafeHomeScreen), findsOneWidget);
      expect(find.text('Enter your PIN'), findsOneWidget);
      router.go(Routes.settings);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Show Safe Home'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Asks for your PIN every time'), findsNothing);
      expect(find.text('Check-in text'), findsNothing);
      f.settings.settings = const SafetySettings(showSafeHome: true, neutralCircleSms: true);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
      expect(find.text('Asks for your PIN every time'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Check-in text'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text(SafetySettings.defaultNeutralText), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
