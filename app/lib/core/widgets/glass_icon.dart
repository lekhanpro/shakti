import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// An icon set in a small glass disc: a tinted body, a specular rim that is
/// brightest at the top left, a soft top highlight and, when [selected], a
/// glow in the tone. The one glass icon treatment for tabs, tools and quick
/// actions, so they read as a family.
///
/// The disc is decorative: it adds no semantics unless [semanticLabel] is
/// given, because the tile or tab that holds it carries the label and the
/// tap action. High contrast swaps the glass for a solid disc with a strong
/// outline, and the selection change is instant under reduced motion.
class GlassIcon extends StatelessWidget {
  const GlassIcon(
    this.icon, {
    this.size = 40,
    this.tone,
    this.selected = false,
    this.semanticLabel,
    super.key,
  });

  final IconData icon;

  /// Diameter of the disc. The glyph is a little over half of it.
  final double size;

  /// Tone of the glass and the glyph, or `null` for the accent.
  final Color? tone;
  final bool selected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.shakti;
    final color = tone ?? p.accent;
    final solid = MediaQuery.highContrastOf(context);
    final disc = TweenAnimationBuilder<double>(
      tween: Tween(end: selected ? 1 : 0),
      duration: ShaktiMotion.reduced(context)
          ? Duration.zero
          : ShaktiMotion.navigation,
      curve: ShaktiMotion.curve,
      builder: (context, t, child) => CustomPaint(
        painter: GlassDiscPainter(
          tone: color,
          selected: t,
          dark: p.isDark,
          solid: solid,
          solidFill: p.accentContainer,
          solidEdge: p.textHi,
        ),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Icon(
            icon,
            size: (size * 0.55).roundToDouble(),
            color: solid ? p.textHi : color,
          ),
        ),
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: disc);
    return Semantics(label: semanticLabel, image: true, child: disc);
  }
}

/// Paints the [GlassIcon] disc into the center square of its canvas.
///
/// Public so painted controls that cannot host widgets, such as the glass
/// tab bar's glyph rows, can draw the same disc.
class GlassDiscPainter extends CustomPainter {
  const GlassDiscPainter({
    required this.tone,
    required this.selected,
    required this.dark,
    this.solid = false,
    this.solidFill,
    this.solidEdge,
    this.diameter,
  });

  final Color tone;

  /// `0` at rest, `1` selected; values between blend the two.
  final double selected;
  final bool dark;

  /// High contrast: an opaque fill and a 2 dp outline, no gradients.
  final bool solid;
  final Color? solidFill;
  final Color? solidEdge;

  /// Diameter of the disc, or `null` for the canvas's shortest side.
  final double? diameter;

  @override
  void paint(Canvas canvas, Size size) {
    final d = diameter ?? size.shortestSide;
    if (d <= 0) return;
    final r = d / 2;
    final c = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: c, radius: r);
    final s = selected.clamp(0.0, 1.0);

    if (solid) {
      canvas.drawCircle(
        c,
        r,
        Paint()..color = Color.lerp(solidFill ?? tone, tone, s * .25)!,
      );
      canvas.drawCircle(
        c,
        r - 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = solidEdge ?? tone,
      );
      return;
    }

    // Glow: a halo in the tone that only the selected disc casts.
    if (s > 0) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = tone.withValues(alpha: (dark ? .45 : .30) * s)
          ..maskFilter = MaskFilter.blur(BlurStyle.outer, r * .55),
      );
    }

    // Body: tinted glass, lighter at the top left where the light enters.
    final wash = (dark ? .16 : .10) + (dark ? .22 : .16) * s;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              Colors.white.withValues(alpha: dark ? .10 : .45),
              tone.withValues(alpha: wash),
            ),
            tone.withValues(alpha: wash * .7),
          ],
        ).createShader(rect),
    );

    // Top highlight: a soft lens of light across the upper half.
    final highlight = Rect.fromCenter(
      center: c.translate(0, -r * .42),
      width: d * .72,
      height: d * .42,
    );
    canvas.drawOval(
      highlight,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: dark ? .22 : .55),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(highlight),
    );

    // Specular rim: bright at the top left, fading round to a faint edge,
    // with a thin tone-colored catch light at the bottom right.
    canvas.drawCircle(
      c,
      r - .5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = SweepGradient(
          transform: const GradientRotation(-math.pi * .75),
          colors: [
            Colors.white.withValues(alpha: dark ? .55 : .95),
            Colors.white.withValues(alpha: dark ? .08 : .25),
            tone.withValues(alpha: .35 + .25 * s),
            Colors.white.withValues(alpha: dark ? .08 : .25),
            Colors.white.withValues(alpha: dark ? .55 : .95),
          ],
          stops: const [0, .3, .5, .7, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(GlassDiscPainter old) =>
      old.tone != tone ||
      old.selected != selected ||
      old.dark != dark ||
      old.solid != solid ||
      old.solidFill != solidFill ||
      old.solidEdge != solidEdge ||
      old.diameter != diameter;
}
