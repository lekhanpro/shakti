import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Glass optics for Material buttons, wired in through
/// [ButtonStyle.backgroundBuilder].
///
/// The layer never paints the button's fill, so a call site that overrides
/// `backgroundColor` (the rose SOS buttons, for example) still shows its own
/// Material color. Over that color it adds a specular sheen, a bottom inner
/// glow, a luminous rim and a press "energy" highlight.
///
/// When [translucent] is true and the platform asks for high contrast, the
/// layer paints an opaque surface behind the content. That is the only fill
/// it ever paints. It exists because translucent outlined buttons get their
/// see-through background from the theme, which cannot read `MediaQuery`.
///
/// The returned tree always has the same shape, so toggling enabled or
/// pressed never remounts the button's label.
///
/// A [quiet] layer (for text buttons) has no resting optics, only the press
/// highlight.
ButtonLayerBuilder liquidGlassLayer({
  bool translucent = false,
  bool quiet = false,
  double radius = ShaktiRadius.md,
}) =>
    (context, states, child) => _LiquidGlassLayer(
      states: states,
      translucent: translucent,
      quiet: quiet,
      radius: radius,
      child: child,
    );

class _LiquidGlassLayer extends StatelessWidget {
  const _LiquidGlassLayer({
    required this.states,
    required this.translucent,
    required this.quiet,
    required this.radius,
    required this.child,
  });

  final Set<WidgetState> states;
  final bool translucent;
  final bool quiet;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final reduced = ShaktiMotion.reduced(context);
    final disabled = states.contains(WidgetState.disabled);
    final optics = !disabled && !highContrast;
    final active =
        states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.focused);
    final dark = context.shakti.isDark;

    Widget back = const SizedBox.shrink();
    Widget front = const SizedBox.shrink();
    if (highContrast && translucent) {
      // Opaque in high contrast; pressing darkens it because the ink splash
      // underneath is hidden by this fill.
      back = ColoredBox(
        color: states.contains(WidgetState.pressed)
            ? Color.alphaBlend(
                context.shakti.textHi.withValues(alpha: 0.12),
                context.shakti.surface,
              )
            : context.shakti.surface,
      );
    } else if (optics) {
      back = TweenAnimationBuilder<double>(
        tween: Tween(end: active && !reduced ? 1 : 0),
        duration: reduced ? Duration.zero : ShaktiMotion.press,
        curve: ShaktiMotion.curve,
        builder: (context, energy, _) => CustomPaint(
          painter: LiquidGlassPainter(
            radius: radius,
            dark: dark,
            energy: energy,
            sheen: !quiet,
          ),
        ),
      );
      if (!quiet) {
        front = CustomPaint(
          painter: LiquidGlassPainter(
            radius: radius,
            dark: dark,
            ink: context.shakti.textHi,
            rim: true,
          ),
        );
      }
    }

    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: IgnorePointer(child: back)),
        child ?? const SizedBox.shrink(),
        Positioned.fill(child: IgnorePointer(child: front)),
      ],
    );
  }
}

/// Paints liquid-glass optics over whatever fill sits beneath it.
///
/// With [rim] false it paints the body: a faint top specular sheen, a soft
/// inner glow along the bottom edge and, scaled by [energy], a highlight
/// centred on [light] (the fingertip). With [rim] true it paints only the
/// thin luminous edge, which belongs above the content.
///
/// The corner radius never exceeds half the shortest side, so the rim still
/// reads correctly on short or circular shapes.
class LiquidGlassPainter extends CustomPainter {
  const LiquidGlassPainter({
    required this.radius,
    required this.dark,
    this.ink = Colors.white,
    this.energy = 0,
    this.light = Alignment.topCenter,
    this.rim = false,
    this.rimBoost = 0,
    this.sheen = true,
  });

  final double radius;
  final bool dark;
  final Color ink;
  final double energy;
  final Alignment light;
  final bool rim;

  /// Extra rim brightness, used while pressed or focused.
  final double rimBoost;

  /// Whether the resting sheen and bottom glow are painted.
  final bool sheen;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final r = math.min(radius, size.shortestSide / 2);
    final shape = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(r),
    );

    if (rim) {
      final boost = rimBoost.clamp(0.0, 1.0);
      canvas.drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = SweepGradient(
            colors: [
              Colors.white.withValues(
                alpha: (dark ? 0.26 : 0.55) + boost * 0.2,
              ),
              ink.withValues(alpha: 0.10),
              Colors.white.withValues(
                alpha: (dark ? 0.40 : 0.70) + boost * 0.2,
              ),
              Colors.white.withValues(alpha: 0.05),
              Colors.white.withValues(
                alpha: (dark ? 0.26 : 0.55) + boost * 0.2,
              ),
            ],
            stops: const [0, 0.22, 0.53, 0.78, 1],
            transform: const GradientRotation(-0.7),
          ).createShader(rect),
      );
      return;
    }

    if (sheen) {
      // Top specular sheen: kept faint and above the label so text contrast
      // holds on light fills.
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: dark ? 0.16 : 0.14),
              Colors.white.withValues(alpha: 0.03),
              Colors.white.withValues(alpha: 0),
            ],
            stops: const [0, 0.38, 0.55],
          ).createShader(rect),
      );

      // Bottom inner glow: light gathering in the lower lip of the glass.
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.white.withValues(alpha: dark ? 0.08 : 0.10),
              Colors.white.withValues(alpha: 0),
            ],
            stops: const [0, 0.3],
          ).createShader(rect),
      );
    }

    if (energy > 0) {
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = RadialGradient(
            center: light,
            radius: 1.1,
            colors: [
              Colors.white.withValues(alpha: energy * (dark ? 0.16 : 0.22)),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(LiquidGlassPainter old) =>
      radius != old.radius ||
      dark != old.dark ||
      ink != old.ink ||
      energy != old.energy ||
      light != old.light ||
      rim != old.rim ||
      sheen != old.sheen ||
      rimBoost != old.rimBoost;
}
