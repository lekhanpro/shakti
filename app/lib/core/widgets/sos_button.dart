import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';

/// The Shield hero: a 220 dp rose glass orb.
///
/// Built in layers: a soft rose glow that breathes, a press ripple, a bezel,
/// a domed body that is lighter where the light enters at the top left and
/// deepens toward the rim, a specular highlight and a glass rim. The
/// highlight stays above the lettering, so "SOS" and its hint always sit on
/// the deep rose and keep their contrast.
///
/// A single tap activates it (spec A2). [onPressed] runs synchronously on the
/// tap: nothing here awaits before the SOS starts. A light tap-down haptic
/// confirms the touch when [haptics] is on; the panic controller owns the
/// strong trigger haptic and stays silent in stealth mode, so pass
/// `haptics: false` there too. Reduced motion draws the glow statically and
/// skips the press scale and ripple.
class SosButton extends StatefulWidget {
  const SosButton({
    required this.onPressed,
    this.size = ShaktiSize.sosButton,
    this.enabled = true,
    this.haptics = true,
    super.key,
  });

  final VoidCallback onPressed;
  final double size;
  final bool enabled;
  final bool haptics;

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton> with TickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: ShaktiMotion.breathe * 2,
  );

  /// One-shot ring that spreads from the rim on each press.
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: ShaktiMotion.slow * 1.4,
  );
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  void _syncMotion() {
    if (ShaktiMotion.reduced(context) || !widget.enabled) {
      _breath
        ..stop()
        ..value = 0.5;
      _ripple
        ..stop()
        ..value = 0;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(SosButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) _syncMotion();
  }

  @override
  void dispose() {
    _breath.dispose();
    _ripple.dispose();
    super.dispose();
  }

  void _down() {
    if (!widget.enabled) return;
    if (widget.haptics) HapticFeedback.lightImpact();
    if (!ShaktiMotion.reduced(context)) _ripple.forward(from: 0);
    _setPressed(true);
  }

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = ShaktiMotion.reduced(context);
    final size = widget.size;
    final p = context.shakti;
    // The canvas extends beyond the orb so the glow and ripple have room.
    final canvas = size * 1.2;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: 'Send SOS',
      hint: 'Starts a 5 second countdown you can cancel',
      onTap: widget.enabled ? widget.onPressed : null,
      excludeSemantics: true,
      child: SizedBox(
        width: canvas,
        height: canvas,
        child: Stack(
          alignment: Alignment.center,
          children: [
            IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_breath, _ripple]),
                  builder: (_, _) => CustomPaint(
                    size: Size.square(canvas),
                    painter: _AuraPainter(
                      breath: Curves.easeInOut.transform(_breath.value),
                      ripple: _ripple.value,
                      orbRadius: size / 2,
                      color: p.sos,
                      enabled: widget.enabled,
                      dark: p.isDark,
                    ),
                  ),
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: widget.enabled ? (_) => _down() : null,
              onTapCancel: () => _setPressed(false),
              onTapUp: (_) => _setPressed(false),
              onTap: widget.enabled ? widget.onPressed : null,
              child: AnimatedScale(
                scale: _pressed && !reduced ? 0.95 : 1,
                duration: reduced ? Duration.zero : ShaktiMotion.press,
                curve: _pressed ? ShaktiMotion.curve : Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: widget.enabled ? 1 : 0.5,
                  duration: reduced ? Duration.zero : ShaktiMotion.base,
                  child: _Orb(size: size, pressed: _pressed),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.pressed});

  final double size;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.shakti;
    final solid = MediaQuery.highContrastOf(context);
    // Text sits on the deep rose. White on sosDeep is above 6:1.
    const ink = Colors.white;
    return CustomPaint(
      painter: _OrbPainter(
        sos: p.sos,
        sosDeep: p.sosDeep,
        pressed: pressed,
        solid: solid,
        edge: p.textHi,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: EdgeInsets.all(size * 0.14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: size * 0.06),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'SOS',
                  maxLines: 1,
                  style: t.displayLarge?.copyWith(
                    color: ink,
                    fontSize: size * 0.24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: size * 0.025,
                    height: 1,
                    shadows: solid
                        ? null
                        : [
                            Shadow(
                              color: p.sosDeep.withValues(alpha: 0.6),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                ),
              ),
              SizedBox(height: size * 0.04),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Tap for help',
                  maxLines: 1,
                  style: t.labelLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The orb itself: bezel, domed body, inner depth, specular highlight and
/// glass rim. High contrast draws a flat deep rose disc with a strong edge.
class _OrbPainter extends CustomPainter {
  const _OrbPainter({
    required this.sos,
    required this.sosDeep,
    required this.pressed,
    required this.solid,
    required this.edge,
  });

  final Color sos;
  final Color sosDeep;
  final bool pressed;
  final bool solid;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final rect = Rect.fromCircle(center: c, radius: r);

    if (solid) {
      canvas.drawCircle(c, r, Paint()..color = sosDeep);
      canvas.drawCircle(
        c,
        r - 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = edge,
      );
      return;
    }

    final deeper = Color.lerp(sosDeep, Colors.black, 0.28)!;
    final lit = Color.lerp(sos, Colors.white, 0.14)!;

    // Contact shadow: the orb sits a little above the page.
    canvas.drawCircle(
      c.translate(0, r * 0.07),
      r * 0.96,
      Paint()
        ..color = deeper.withValues(alpha: pressed ? 0.30 : 0.42)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, pressed ? 10 : 18),
    );

    // Bezel: a thin ring of lit glass around the body.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lit, sosDeep, deeper],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );

    // Body: domed, lit from the top left, deepening toward the rim. The
    // center, where the words sit, is between sos and sosDeep.
    final body = r * 0.955;
    final bodyRect = Rect.fromCircle(center: c, radius: body);
    canvas.drawCircle(
      c,
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.55),
          radius: 0.85,
          colors: [lit, sos, sosDeep, deeper],
          stops: const [0, 0.3, 0.75, 1],
        ).createShader(bodyRect),
    );

    // Inner depth: the lower rim falls into shade, like a thick lens.
    canvas.drawCircle(
      c,
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 0.62,
          colors: [deeper.withValues(alpha: 0), deeper.withValues(alpha: 0.4)],
          stops: const [0.7, 1],
        ).createShader(bodyRect),
    );

    // Specular highlight: a soft crescent of light high on the dome, kept
    // clear of the lettering.
    final hi = Rect.fromCenter(
      center: c.translate(-r * 0.04, -r * 0.6),
      width: r * 1.1,
      height: r * 0.5,
    );
    canvas.drawOval(
      hi,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: pressed ? 0.30 : 0.42),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(hi),
    );

    // Bottom catch light: light passing through the glass and out the base.
    final catchLight = Rect.fromCenter(
      center: c.translate(0, r * 0.8),
      width: r * 0.9,
      height: r * 0.16,
    );
    canvas.drawOval(
      catchLight,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(catchLight),
    );

    // Glass rim: bright at the top left, faint at the sides, warm below.
    canvas.drawCircle(
      c,
      body - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = SweepGradient(
          transform: const GradientRotation(-math.pi * 0.75),
          colors: [
            Colors.white.withValues(alpha: 0.75),
            Colors.white.withValues(alpha: 0.08),
            lit.withValues(alpha: 0.45),
            Colors.white.withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.75),
          ],
          stops: const [0, 0.3, 0.5, 0.7, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.sos != sos ||
      old.sosDeep != sosDeep ||
      old.pressed != pressed ||
      old.solid != solid ||
      old.edge != edge;
}

/// The breathing glow and the press ripple around the orb.
class _AuraPainter extends CustomPainter {
  const _AuraPainter({
    required this.breath,
    required this.ripple,
    required this.orbRadius,
    required this.color,
    required this.enabled,
    required this.dark,
  });

  /// 0..1, eased; 0.5 when static.
  final double breath;

  /// 0..1 progress of the press ripple; 0 when idle.
  final double ripple;
  final double orbRadius;
  final Color color;
  final bool enabled;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (!enabled) return;
    final c = size.center(Offset.zero);
    final base = dark ? 0.42 : 0.30;

    // Glow: swells and brightens with each breath.
    canvas.drawCircle(
      c,
      orbRadius * (0.98 + 0.03 * breath),
      Paint()
        ..color = color.withValues(alpha: base + 0.14 * breath)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.outer,
          orbRadius * (0.10 + 0.05 * breath),
        ),
    );

    // Halo ring: a faint ring that drifts outward on the in-breath.
    canvas.drawCircle(
      c,
      orbRadius + 6 + 6 * breath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..color = color.withValues(alpha: 0.16 * (1 - breath) + 0.04),
    );

    // Press ripple: spreads from the rim and fades.
    if (ripple > 0 && ripple < 1) {
      final e = Curves.easeOutCubic.transform(ripple);
      canvas.drawCircle(
        c,
        orbRadius + (size.shortestSide / 2 - orbRadius) * e,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - e) + 1
          ..color = color.withValues(alpha: 0.5 * (1 - e)),
      );
    }
  }

  @override
  bool shouldRepaint(_AuraPainter old) =>
      old.breath != breath ||
      old.ripple != ripple ||
      old.orbRadius != orbRadius ||
      old.color != color ||
      old.enabled != enabled ||
      old.dark != dark;
}
