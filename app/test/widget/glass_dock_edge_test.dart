import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/router/app_shell.dart';
import 'package:shakti/core/theme/app_theme.dart';
import 'package:shakti/core/theme/tokens.dart';

/// The owner saw an outline rectangle around the 2.1.0 dock. On flat ground,
/// every pixel inside the dock's bounding box but outside the capsule and the
/// Tools drop must stay ground: no box, no frame, no shadow plane.
///
/// `flutter test` covers the FakeGlass path. For the real Impeller and
/// Flutter GPU path run:
/// `flutter test --enable-impeller --enable-flutter-gpu test/widget/glass_dock_edge_test.dart`
void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'dock paints nothing outside its glass (${dark ? 'dark' : 'light'})',
      (tester) async {
        tester.view.physicalSize = const Size(400, 200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final theme = dark ? AppTheme.dark() : AppTheme.light();
        final ground = theme.colorScheme.surfaceContainerLowest;
        final key = GlobalKey();
        final dockKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: ground,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ShaktiDock(
                      key: dockKey,
                      selectedIndex: 1,
                      onSelected: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        final dock = tester.getRect(find.byKey(dockKey));
        expect(dock.height, 62);
        final drop = Rect.fromLTWH(dock.right - 62, dock.top, 62, 62);
        final capsule = Rect.fromLTRB(
          dock.left,
          dock.top,
          drop.left - ShaktiSpace.xs,
          dock.bottom,
        );
        // Corners of each shape's bounding box (about 10 dp outside the round
        // ends), the gap between them, and the band just around the dock.
        final probes = <Offset>[
          capsule.topLeft + const Offset(2, 2),
          capsule.bottomLeft + const Offset(2, -3),
          capsule.topRight + const Offset(-3, 2),
          capsule.bottomRight + const Offset(-3, -3),
          drop.topLeft + const Offset(2, 2),
          drop.topRight + const Offset(-3, 2),
          drop.bottomRight + const Offset(-3, -3),
          Offset(capsule.center.dx, dock.top - 6),
          Offset(capsule.center.dx, dock.bottom + 6),
          Offset(dock.left - 6, dock.center.dy),
          Offset(dock.right + 6, dock.center.dy),
        ];

        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final misses = <String>[];
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          int channel(double v) => (v * 255).round();
          for (final p in probes) {
            final i = (p.dy.floor() * image.width + p.dx.floor()) * 4;
            final rgb = [
              bytes.getUint8(i),
              bytes.getUint8(i + 1),
              bytes.getUint8(i + 2),
            ];
            final want = [
              channel(ground.r),
              channel(ground.g),
              channel(ground.b),
            ];
            for (var c = 0; c < 3; c++) {
              if ((rgb[c] - want[c]).abs() > 3) {
                misses.add('$p: $rgb != $want');
                break;
              }
            }
          }
          image.dispose();
        });
        expect(misses, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('the scroll-edge band under the dock never takes a touch', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
              ),
            ),
            const Align(
              alignment: Alignment.bottomCenter,
              child: DockScrollEdge(child: SizedBox(height: 62)),
            ),
          ],
        ),
      ),
    );
    final band = tester.getRect(find.byType(DockScrollEdge));
    // The fade rises above the dock slot; a tap there reaches the page.
    await tester.tapAt(Offset(band.center.dx, band.top + 4));
    expect(taps, 1);
  });
}
