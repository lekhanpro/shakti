import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/features/guides/application/guide_content.dart';
import 'package:shakti/features/guides/presentation/guides_screen.dart';

import '../fakes/fakes.dart';

Future<void> _pump(
  WidgetTester tester, {
  double width = 400,
  double scale = 1,
}) async {
  final size = Size(width, 900);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: Fakes().overrides(),
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: const GuidesScreen(),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('cards expand to show tips', (tester) async {
    await _pump(tester);
    final first = safetyGuides.first;
    expect(find.text(first.title), findsOneWidget);
    expect(find.text(first.tips.first), findsNothing);
    await tester.tap(find.bySemanticsLabel(first.title));
    await tester.pumpAndSettle();
    expect(find.text(first.tips.first), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(first.title));
    await tester.pumpAndSettle();
    expect(find.text(first.tips.first), findsNothing);
  });

  testWidgets('search filters guides and shows an empty state', (
    tester,
  ) async {
    await _pump(tester);
    await tester.enterText(
      find.byKey(const ValueKey('guides-search')),
      'zero fir',
    );
    await tester.pumpAndSettle();
    expect(find.text('Your rights when reporting'), findsOneWidget);
    expect(find.text('Ride and cab safety'), findsNothing);
    expect(find.textContaining('Zero FIR'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('guides-search')),
      'qwertyuiop',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guides-empty')), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Ride and cab safety'), findsOneWidget);
  });

  testWidgets('shows the disclaimer and fits 320px at 200% text', (
    tester,
  ) async {
    await _pump(tester, width: 320, scale: 2);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('guides-disclaimer')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('not legal advice'), findsOneWidget);
  });
}
