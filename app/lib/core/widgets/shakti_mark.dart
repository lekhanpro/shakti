import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'shakti_mark_paths.dart';

/// The Shakti v3 "Sakhi S" symbol: two hands that together draw an S. The
/// upper hand is the user's own strength, the lower hand is her trusted circle,
/// and their tips cross on the spine where they hold each other. A spark beside
/// the S is the signal she sends.
///
/// Geometry uses the brand master's 256-unit grid and comes from the generated
/// `shakti_mark_paths.dart` (`brand/tools/build_logo_v3.mjs`).
///
/// With no [color], the upper hand takes the theme accent and the lower hand
/// and spark a translucent peacock, so the clasp reads like tinted glass.
/// A [color] paints the whole mark in one opaque colour. [badge] places a
/// single-colour mark on the accent disc.
class ShaktiMark extends StatelessWidget {
  const ShaktiMark({this.size = 48, this.color, this.badge = false, super.key});

  final double size;
  final Color? color;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final palette = context.shakti;
    final self = badge ? palette.onAccent : (color ?? palette.accent);
    final Color? circle = badge || color != null
        ? null
        : (palette.isDark ? ShaktiColors.peacockSoft : ShaktiColors.peacock);
    final mark = CustomPaint(
      size: Size.square(badge ? size * 0.7 : size),
      painter: _MarkPainter(self, circle),
    );
    return Semantics(
      label: 'Shakti',
      image: true,
      child: badge
          ? Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.accent,
              ),
              child: mark,
            )
          : mark,
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.self, this.circle);

  /// Upper hand, and the whole mark when [circle] is null.
  final Color self;

  /// Lower hand and spark in the two-colour mark; null paints everything in
  /// [self], fully opaque.
  final Color? circle;

  static Path _build(List<double> d) {
    final p = Path()..moveTo(d[0], d[1]);
    for (var i = 2; i + 5 < d.length; i += 6) {
      p.cubicTo(d[i], d[i + 1], d[i + 2], d[i + 3], d[i + 4], d[i + 5]);
    }
    return p..close();
  }

  static final Path _self = _build(kShaktiHandSelf);
  static final Path _circle = _build(kShaktiHandCircle);
  static final Path _spark = Path()
    ..addOval(
      Rect.fromCircle(
        center: Offset(kShaktiSpark[0], kShaktiSpark[1]),
        radius: kShaktiSpark[2],
      ),
    );

  @override
  void paint(Canvas canvas, Size s) {
    canvas.save();
    canvas.scale(s.width / 256, s.height / 256);
    final two = circle;
    if (two == null) {
      final ink = Paint()..color = self;
      canvas
        ..drawPath(_self, ink)
        ..drawPath(_circle, ink)
        ..drawPath(_spark, ink);
    } else {
      canvas
        ..drawPath(_self, Paint()..color = self)
        ..drawPath(_circle, Paint()..color = two.withValues(alpha: 0.9))
        ..drawPath(_spark, Paint()..color = two);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.self != self || old.circle != circle;
}
