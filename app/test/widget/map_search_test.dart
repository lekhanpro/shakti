import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/features/safety_map/application/map_controller.dart';
import 'package:shakti/features/safety_map/presentation/safety_map_screen.dart';

import '../fakes/fakes.dart';

void main() {
  Future<Fakes> pumpMap(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final f = Fakes();
    await tester.pumpWidget(
      ProviderScope(
        overrides: f.overrides(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(400, 900), disableAnimations: true),
            child: SafetyMapScreen(showTiles: false),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return f;
  }

  testWidgets('search shows results, picks one and routes to it', (tester) async {
    final f = await pumpMap(tester);
    await tester.enterText(find.byType(TextField), 'cubbon park');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Bengaluru, Karnataka'), findsOneWidget);
    await tester.tap(find.text('Bengaluru, Karnataka'));
    await tester.pump();
    expect(find.text('Walk to Cubbon Park'), findsOneWidget);
    await tester.tap(find.text('Walk to Cubbon Park'));
    await tester.pump();
    await tester.pump();
    expect(f.routing.calls, isNotEmpty);
    final container = ProviderScope.containerOf(tester.element(find.byType(SafetyMapScreen)));
    expect(container.read(mapControllerProvider).destination?.name, 'Cubbon Park');
    expect(tester.takeException(), isNull);
  });

  testWidgets('search reports offline instead of spinning', (tester) async {
    final f = await pumpMap(tester);
    f.connectivity.online = false;
    await tester.enterText(find.byType(TextField), 'cubbon park');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.textContaining('You are offline. Search needs internet'), findsOneWidget);
    expect(f.search.calls, isEmpty);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.textContaining('You are offline. Search needs internet'), findsNothing);
  });
}
