import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/liquid_glass_layer.dart';
import '../theme/tokens.dart';

/// The color family of a [GlassButton]. [sos] is for emergency actions only.
enum GlassTone { accent, neutral, safe, sos }

/// [filled] is a strong, nearly opaque tone; [tinted] is clear glass with a
/// light wash of the tone and tone-colored ink.
enum GlassVariant { filled, tinted }

/// A liquid-glass button with a spring press.
///
/// Pressing sinks the pane to 0.96 quickly; releasing lets it overshoot back
/// with [Curves.easeOutBack]. A highlight follows the fingertip. Reduced
/// motion keeps the button still, high contrast swaps the glass for a solid
/// fill with a strong border, and a disabled button fades to 0.45 opacity.
///
/// While [busy] the button shows a small progress ring and ignores taps, so
/// an action cannot be submitted twice.
class GlassButton extends StatefulWidget {
  const GlassButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = GlassTone.accent,
    this.variant = GlassVariant.filled,
    this.expand = false,
    this.semanticLabel,
    this.busy = false,
    super.key,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final IconData? icon;
  final GlassTone tone;
  final GlassVariant variant;

  /// Fill the available width.
  final bool expand;

  /// Spoken instead of [label] when given.
  final String? semanticLabel;
  final bool busy;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  static const _pressedScale = 0.96;
  static const _pressDown = Duration(milliseconds: 90);
  static const _release = Duration(milliseconds: 320);
  static const _radius = ShaktiRadius.md;

  bool _pressed = false;
  bool _focused = false;
  Alignment _light = Alignment.topCenter;

  bool get _enabled => widget.onPressed != null;
  bool get _interactive => _enabled && !widget.busy;

  void _fire() {
    if (!_interactive) return;
    HapticFeedback.selectionClick();
    widget.onPressed!();
  }

  void _down(TapDownDetails details) {
    final box = context.findRenderObject();
    var light = Alignment.topCenter;
    if (box is RenderBox && box.hasSize && !box.size.isEmpty) {
      final p = details.localPosition;
      light = Alignment(
        (p.dx / box.size.width * 2 - 1).clamp(-1.0, 1.0),
        (p.dy / box.size.height * 2 - 1).clamp(-1.0, 1.0),
      );
    }
    setState(() {
      _pressed = true;
      _light = light;
    });
  }

  void _up() {
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  void didUpdateWidget(GlassButton old) {
    super.didUpdateWidget(old);
    if (!_interactive) _pressed = false;
  }

  ({Color tone, Color onTone}) _colors(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = context.shakti;
    return switch (widget.tone) {
      GlassTone.accent => (tone: p.accent, onTone: p.onAccent),
      GlassTone.neutral => (tone: p.surfaceHigh, onTone: p.textHi),
      GlassTone.safe => (tone: p.safe, onTone: scheme.onSecondary),
      GlassTone.sos => (tone: p.sos, onTone: scheme.onError),
    };
  }

  /// Ink for the tinted variant, chosen to read on a light wash of the tone.
  Color _tintInk(BuildContext context) => switch (widget.tone) {
    GlassTone.accent => context.shakti.accent,
    GlassTone.neutral => context.shakti.textHi,
    GlassTone.safe => context.shakti.safe,
    GlassTone.sos => context.shakti.sosGlow,
  };

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final reduced = ShaktiMotion.reduced(context);
    final dark = context.shakti.isDark;
    final filled = widget.variant == GlassVariant.filled;
    final (:tone, :onTone) = _colors(context);
    final ink = filled ? onTone : _tintInk(context);
    final radius = BorderRadius.circular(_radius);
    final pressed = _pressed && _interactive;

    final BoxDecoration decoration;
    if (highContrast) {
      decoration = BoxDecoration(
        borderRadius: radius,
        color: filled ? tone : context.shakti.surface,
        border: Border.all(
          color: filled ? context.shakti.textHi : ink,
          width: 2,
        ),
      );
    } else if (filled) {
      final top = Color.lerp(tone, Colors.white, dark ? 0.10 : 0.16)!;
      decoration = BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top.withValues(alpha: 0.96), tone.withValues(alpha: 0.92)],
        ),
        boxShadow: widget.tone == GlassTone.neutral
            ? null
            : [
                BoxShadow(
                  color: tone.withValues(alpha: pressed ? 0.20 : 0.30),
                  blurRadius: pressed ? 10 : 18,
                  offset: Offset(0, pressed ? 3 : 8),
                ),
              ],
      );
    } else {
      final wash = widget.tone == GlassTone.neutral
          ? context.shakti.surface
          : tone;
      final strength = widget.tone == GlassTone.neutral
          ? (dark ? 0.46 : 0.58)
          : (dark ? 0.20 : 0.14);
      decoration = BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            wash.withValues(alpha: strength + 0.06),
            wash.withValues(alpha: strength),
          ],
        ),
        border: Border.all(color: ink.withValues(alpha: dark ? 0.30 : 0.24)),
      );
    }

    final labelStyle = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: ink);
    final Widget? leading = widget.busy
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: ink),
          )
        : widget.icon == null
        ? null
        : Icon(widget.icon, size: 20, color: ink);

    Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShaktiSpace.lg,
        vertical: ShaktiSpace.sm,
      ),
      child: Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading,
            const SizedBox(width: ShaktiSpace.xs),
          ],
          Flexible(
            child: Text(
              widget.label,
              style: labelStyle,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );

    final optics = !highContrast;
    content = DecoratedBox(
      decoration: decoration,
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: optics
                    ? TweenAnimationBuilder<double>(
                        tween: Tween(end: pressed && !reduced ? 1 : 0),
                        duration: reduced
                            ? Duration.zero
                            : (pressed ? _pressDown : ShaktiMotion.base),
                        curve: ShaktiMotion.curve,
                        builder: (context, energy, _) => CustomPaint(
                          painter: LiquidGlassPainter(
                            radius: _radius,
                            dark: dark,
                            energy: energy,
                            light: _light,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            content,
            Positioned.fill(
              child: IgnorePointer(
                child: optics
                    ? CustomPaint(
                        painter: LiquidGlassPainter(
                          radius: _radius,
                          dark: dark,
                          ink: ink,
                          rim: true,
                          rimBoost: pressed || _focused ? 1 : 0,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );

    content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: 56,
        minWidth: ShaktiSize.minTap,
      ),
      child: content,
    );
    if (widget.expand) {
      content = SizedBox(width: double.infinity, child: content);
    }

    // One container node: the focus action from the detector merges in, while
    // the label text underneath is excluded so it is not announced twice.
    return Semantics(
      container: true,
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? widget.label,
      onTap: _interactive ? _fire : null,
      child: FocusableActionDetector(
        enabled: _interactive,
        mouseCursor: _interactive
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _fire();
              return null;
            },
          ),
        },
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapDown: _interactive ? _down : null,
            onTapUp: _interactive ? (_) => _up() : null,
            onTapCancel: _interactive ? _up : null,
            onTap: _interactive ? _fire : null,
            child: Opacity(
              opacity: _enabled ? 1 : 0.45,
              child: AnimatedScale(
                scale: pressed && !reduced ? _pressedScale : 1,
                duration: reduced
                    ? Duration.zero
                    : (pressed ? _pressDown : _release),
                curve: pressed ? ShaktiMotion.curve : Curves.easeOutBack,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
