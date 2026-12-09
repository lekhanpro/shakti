import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/core/theme/liquid_glass_layer.dart';
import 'package:shakti/core/widgets/glass_button.dart';

Widget _host(
  Widget child, {
  ThemeData? theme,
  bool reduced = false,
  bool highContrast = false,
}) => MaterialApp(
  theme: theme ?? AppTheme.light(),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: reduced, highContrast: highContrast),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

double _scale(WidgetTester tester) => tester
    .widget<AnimatedScale>(
      find.descendant(
        of: find.byType(GlassButton),
        matching: find.byType(AnimatedScale),
      ),
    )
    .scale;

void main() {
  testWidgets('renders label and icon at a 56 dp minimum height', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        GlassButton(label: 'Share live', icon: Icons.share, onPressed: () {}),
      ),
    );
    expect(find.text('Share live'), findsOneWidget);
    expect(find.byIcon(Icons.share), findsOneWidget);
    final size = tester.getSize(find.byType(GlassButton));
    expect(size.height, greaterThanOrEqualTo(56));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });

  testWidgets('every tone and variant builds in light and dark', (
    tester,
  ) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      for (final variant in GlassVariant.values) {
        await tester.pumpWidget(
          _host(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final tone in GlassTone.values)
                  GlassButton(
                    label: tone.name,
                    tone: tone,
                    variant: variant,
                    expand: true,
                    onPressed: () {},
                  ),
              ],
            ),
            theme: theme,
          ),
        );
        expect(tester.takeException(), isNull);
        expect(
          find.byType(GlassButton),
          findsNWidgets(GlassTone.values.length),
        );
      }
    }
  });

  testWidgets('tap fires and the press springs down then back', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(GlassButton(label: 'Go', onPressed: () => taps++)),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassButton)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(_scale(tester), lessThan(1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(_scale(tester), 1);

    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(taps, 2);
  });

  testWidgets('disabled does not fire and is dimmed', (tester) async {
    await tester.pumpWidget(
      _host(const GlassButton(label: 'Send', onPressed: null)),
    );
    await tester.tap(find.byType(GlassButton), warnIfMissed: false);
    await tester.pumpAndSettle();
    final opacity = tester.widget<Opacity>(
      find.descendant(
        of: find.byType(GlassButton),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 0.45);
    expect(
      tester.getSemantics(find.byType(GlassButton)),
      matchesSemantics(
        label: 'Send',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
  });

  testWidgets('busy shows progress and ignores taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(GlassButton(label: 'Saving', busy: true, onPressed: () => taps++)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(GlassButton));
    await tester.pump();
    expect(taps, 0);
  });

  testWidgets('reduced motion keeps the button still', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        GlassButton(label: 'Still', onPressed: () => taps++),
        reduced: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GlassButton)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(_scale(tester), 1);
    await gesture.up();
    await tester.pump();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('high contrast builds a solid bordered button', (tester) async {
    await tester.pumpWidget(
      _host(GlassButton(label: 'Solid', onPressed: () {}), highContrast: true),
    );
    expect(tester.takeException(), isNull);
    expect(
      find.descendant(
        of: find.byType(GlassButton),
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is LiquidGlassPainter,
        ),
      ),
      findsNothing,
    );
  });

  testWidgets('semantics expose one labelled button', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        GlassButton(
          label: 'Call',
          semanticLabel: 'Call women helpline 181',
          onPressed: () {},
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byType(GlassButton)),
      matchesSemantics(
        label: 'Call women helpline 181',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Call'), findsNothing);
    handle.dispose();
  });

  group('theme buttons carry the liquid glass layer', () {
    for (final entry in {
      'light': AppTheme.light(),
      'dark': AppTheme.dark(),
    }.entries) {
      testWidgets('in ${entry.key}', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          _host(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton(onPressed: () => taps++, child: const Text('A')),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: entry.value.colorScheme.error,
                  ),
                  onPressed: () {},
                  child: const Text('SOS'),
                ),
                OutlinedButton(onPressed: () {}, child: const Text('B')),
                TextButton(onPressed: () {}, child: const Text('C')),
                const FilledButton(onPressed: null, child: Text('D')),
              ],
            ),
            theme: entry.value,
          ),
        );
        expect(
          entry.value.filledButtonTheme.style?.backgroundBuilder,
          isNotNull,
        );
        expect(
          entry.value.outlinedButtonTheme.style?.backgroundBuilder,
          isNotNull,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is LiquidGlassPainter,
          ),
          findsWidgets,
        );
        expect(
          tester.getSize(find.widgetWithText(FilledButton, 'A')).height,
          greaterThanOrEqualTo(56),
        );
        expect(
          tester.getSize(find.widgetWithText(OutlinedButton, 'B')).height,
          greaterThanOrEqualTo(56),
        );

        // The call-site color still shows: the layer paints no fill.
        final sos = tester.widget<Material>(
          find.descendant(
            of: find.widgetWithText(FilledButton, 'SOS'),
            matching: find.byType(Material),
          ),
        );
        expect(sos.color, entry.value.colorScheme.error);

        await tester.tap(find.text('A'));
        await tester.pumpAndSettle();
        expect(taps, 1);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('high contrast and reduced motion still build', (tester) async {
      await tester.pumpWidget(
        _host(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(onPressed: () {}, child: const Text('A')),
              OutlinedButton(onPressed: () {}, child: const Text('B')),
            ],
          ),
          highContrast: true,
          reduced: true,
        ),
      );
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
