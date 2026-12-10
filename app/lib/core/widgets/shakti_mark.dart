import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// The Shakti v2 "Guardian Ring" symbol: an inner flame (the user's own
/// strength) held inside a ring of three guardian nodes (her trusted circle).
///
/// Geometry uses the brand master's 256-unit grid; it mirrors
/// `brand/tools/build_logo.mjs`, so keep the two in sync.
///
/// With no [color], the ring takes the theme accent and the flame a
/// peacock-to-accent gradient. A [color] paints the whole mark in one colour.
/// [badge] places a single-colour mark on the accent disc.
class ShaktiMark extends StatelessWidget {
  const ShaktiMark({this.size = 48, this.color, this.badge = false, super.key});

  final double size;
  final Color? color;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final palette = context.shakti;
    final ring = badge ? palette.onAccent : (color ?? palette.accent);
    final Color? flameTop = badge || color != null
        ? null
        : (palette.isDark ? ShaktiColors.peacockSoft : ShaktiColors.peacock);
    final mark = CustomPaint(
      size: Size.square(badge ? size * 0.7 : size),
      painter: _MarkPainter(ring, flameTop),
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
  _MarkPainter(this.color, this.flameTop);

  final Color color;

  /// Top stop of the flame gradient; null paints the flame in [color].
  final Color? flameTop;

  static const _c = 128.0;
  static const _r = 100.0;
  static const _ringWidth = 16.0;
  static const _nodeRadius = 12.0;
  static const _gap = 15.0; // half-angle of each gap, degrees
  static const _nodes = [-90.0, 30.0, 150.0];

  static double _rad(double deg) => deg * math.pi / 180;

  static final Path _flame = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(134, 48)
    ..cubicTo(128, 70, 150, 84, 162, 104)
    ..cubicTo(176, 128, 172, 166, 150, 182)
    ..cubicTo(138, 191, 118, 192, 104, 184)
    ..cubicTo(84, 172, 80, 146, 90, 124)
    ..cubicTo(96, 112, 104, 104, 108, 96)
    ..cubicTo(110, 108, 116, 116, 122, 120)
    ..cubicTo(118, 96, 120, 68, 134, 48)
    ..close()
    ..moveTo(130, 122)
    ..cubicTo(134, 136, 146, 144, 146, 158)
    ..cubicTo(146, 168, 138, 174, 128, 174)
    ..cubicTo(118, 174, 110, 168, 110, 158)
    ..cubicTo(110, 146, 122, 140, 130, 122)
    ..close();

  @override
  void paint(Canvas canvas, Size s) {
    canvas.save();
    canvas.scale(s.width / 256, s.height / 256);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringWidth
      ..strokeCap = StrokeCap.round
      ..color = color;
    final rect = Rect.fromCircle(center: const Offset(_c, _c), radius: _r);
    for (final n in _nodes) {
      canvas.drawArc(rect, _rad(n + _gap), _rad(120 - 2 * _gap), false, ring);
    }

    final fill = Paint()..color = color;
    for (final n in _nodes) {
      canvas.drawCircle(
        Offset(_c + _r * math.cos(_rad(n)), _c + _r * math.sin(_rad(n))),
        _nodeRadius,
        fill,
      );
    }

    final top = flameTop;
    final flame = Paint()..color = color;
    if (top != null) {
      flame.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, color],
      ).createShader(const Rect.fromLTRB(84, 48, 172, 190));
    }
    canvas.drawPath(_flame, flame);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.color != color || old.flameTop != flameTop;
}
