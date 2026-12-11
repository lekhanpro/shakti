import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:motor/motor.dart';

import '../theme/tokens.dart';
import '../widgets/glass_refraction.dart';

/// Shakti's one glass material.
///
/// Every surface in the app (the floating dock, the Tools button, cards,
/// sheets, dialogs, chips, fields, snackbars, map controls) speaks the same
/// optical language as the liquid-glass dock:
///
///  * a **veil** of the surface colour that keeps ink readable,
///  * a **diagonal sheen** and a **curved specular rim** (bright at the top
///    left and bottom right, a faint ink contour between),
///  * a **touch light** that follows the fingertip,
///  * an **outside-only shadow**: the shadow is clipped out of the shape so a
///    translucent pane never shows a filled shadow plane (or a rectangle)
///    through itself,
///  * a **spring press** that degrades to nothing under reduced motion.
///
/// Floating styles ([GlassStyle.bar], [GlassStyle.control],
/// [GlassStyle.sheet]) also sample and refract what is behind them through
/// [GlassRefraction], always inside a rounded clip so the filter can never
/// paint outside the shape. In-flow styles ([GlassStyle.card],
/// [GlassStyle.field], [GlassStyle.chip]) sit on the page ground and keep the
/// rim, sheen and shadow without a backdrop filter ("The Bounded Material
/// Rule" in `DESIGN.md`): lists stay cheap to scroll.
///
/// High contrast and accessible navigation replace the material with an
/// opaque surface and a solid border; nothing optical remains.
@immutable
class GlassStyle {
  const GlassStyle({
    required this.radius,
    required this.backdrop,
    required this.veilLight,
    required this.veilDark,
    this.sheen = 1,
    this.rim = 1.25,
    this.hairline = false,
    this.shadow = 1,
    this.pressScale = 1,
    this.protectText = false,
  });

  /// Corner radius; clamped to half the shortest side, so [ShaktiRadius.pill]
  /// gives a capsule.
  final double radius;

  /// Whether the glass samples and refracts the scene behind it. Only for
  /// floating material.
  final bool backdrop;

  /// Opacity of the surface veil in the light and dark appearance.
  final double veilLight;
  final double veilDark;

  /// Strength of the diagonal sheen, 0 to 1.
  final double sheen;

  /// Width of the specular rim in logical pixels.
  final double rim;

  /// Whether a neutral hairline sits under the rim, so a pale pane keeps its
  /// edge on a pale ground.
  final bool hairline;

  /// Strength of the outside-only shadow, 0 for none.
  final double shadow;

  /// Scale while pressed (with a tap handler); 1 for none.
  final double pressScale;

  /// Grades the veil denser across the middle band, so navigation ink stays
  /// separate from words scrolling beneath.
  final bool protectText;

  double veil(bool dark) => dark ? veilDark : veilLight;

  /// The floating navigation material: the phone dock's solid fallback, the
  /// wide-screen rail and other bars content scrolls under.
  static const bar = GlassStyle(
    radius: ShaktiRadius.dock,
    backdrop: true,
    veilLight: 0.57,
    veilDark: 0.76,
    protectText: true,
  );

  /// A small floating control (map buttons, the round Tools button, glass
  /// pills over content). Clear, like the dock.
  static const control = GlassStyle(
    radius: ShaktiRadius.md,
    backdrop: true,
    veilLight: 0.57,
    veilDark: 0.76,
    pressScale: 0.94,
  );

  /// Floating text-rich overlays: sheets, dialogs, snackbars and menus. A
  /// denser veil, because body copy sits on it.
  static const sheet = GlassStyle(
    radius: ShaktiRadius.lg,
    backdrop: true,
    veilLight: 0.88,
    veilDark: 0.9,
    shadow: 0.8,
  );

  /// Grouped content on the page ground: cards, list sections, tiles.
  static const card = GlassStyle(
    radius: ShaktiRadius.card,
    backdrop: false,
    veilLight: 0.82,
    veilDark: 0.86,
    sheen: 0.8,
    hairline: true,
    shadow: 0.55,
    pressScale: 0.985,
  );

  /// Text fields and search boxes on the page ground.
  static const field = GlassStyle(
    radius: ShaktiRadius.md,
    backdrop: false,
    veilLight: 0.9,
    veilDark: 0.8,
    sheen: 0.5,
    hairline: true,
    shadow: 0,
  );

  /// Chips and small pills on the page ground.
  static const chip = GlassStyle(
    radius: ShaktiRadius.pill,
    backdrop: false,
    veilLight: 0.86,
    veilDark: 0.82,
    sheen: 0.7,
    hairline: true,
    shadow: 0.3,
    pressScale: 0.96,
  );

  GlassStyle copyWith({
    double? radius,
    bool? backdrop,
    double? veilLight,
    double? veilDark,
    double? shadow,
    double? pressScale,
    bool? protectText,
    bool? hairline,
  }) => GlassStyle(
    radius: radius ?? this.radius,
    backdrop: backdrop ?? this.backdrop,
    veilLight: veilLight ?? this.veilLight,
    veilDark: veilDark ?? this.veilDark,
    sheen: sheen,
    rim: rim,
    hairline: hairline ?? this.hairline,
    shadow: shadow ?? this.shadow,
    pressScale: pressScale ?? this.pressScale,
    protectText: protectText ?? this.protectText,
  );

  /// True when the platform asks for opaque, bordered material.
  static bool solidFor(BuildContext context) =>
      MediaQuery.highContrastOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
}

/// Springs shared by every glass surface, so presses, lenses and sheets move
/// alike. All of them are skipped under [ShaktiMotion.reduced].
abstract final class GlassMotion {
  /// Press down: quick and firm.
  static const press = CupertinoMotion.snappy(
    duration: Duration(milliseconds: 260),
  );

  /// Release: a small, lively overshoot back to rest.
  static const release = CupertinoMotion.bouncy(
    duration: Duration(milliseconds: 420),
  );

  /// Sheets and dialogs arriving.
  static const present = CupertinoMotion.smooth(
    duration: Duration(milliseconds: 380),
  );
}

/// The glass material. See [GlassStyle] for the presets.
class ShaktiGlass extends StatefulWidget {
  const ShaktiGlass({
    required this.child,
    this.style = GlassStyle.card,
    this.padding = const EdgeInsets.all(ShaktiSpace.md),
    this.borderRadius,
    this.color,
    this.borderColor,
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final GlassStyle style;
  final EdgeInsetsGeometry padding;

  /// Overrides the style's uniform radius, for sheets with square bottoms.
  final BorderRadius? borderRadius;

  /// The veil colour; the surface colour when null.
  final Color? color;

  /// The hairline and solid-fallback border colour.
  final Color? borderColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;

  @override
  State<ShaktiGlass> createState() => _ShaktiGlassState();
}

class _ShaktiGlassState extends State<ShaktiGlass> {
  bool _pressed = false;
  Alignment _light = Alignment.topLeft;

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  void _down(Offset point) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    setState(() {
      _pressed = true;
      _light = Alignment(
        (point.dx / box.size.width * 2 - 1).clamp(-1.0, 1.0),
        (point.dy / box.size.height * 2 - 1).clamp(-1.0, 1.0),
      );
    });
  }

  void _up() {
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.shakti;
    final style = widget.style;
    final solid = GlassStyle.solidFor(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final reduced = ShaktiMotion.reduced(context);
    final dark = p.isDark;
    // A translucent tint (`safe.withValues(alpha: 0.1)`) is flattened over
    // the surface first, so the veil never turns it into a strong fill.
    final base = Color.alphaBlend(widget.color ?? p.surface, p.surface);
    final radius = widget.borderRadius ?? BorderRadius.circular(style.radius);
    final edge = widget.borderColor ?? p.outline;

    Widget content = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        borderRadius: radius,
        splashColor: p.accent.withValues(alpha: 0.08),
        highlightColor: p.accent.withValues(alpha: 0.05),
        child: Padding(padding: widget.padding, child: widget.child),
      ),
    );

    if (solid) {
      // Opaque, bordered material: no veil, no optics, no backdrop filter.
      content = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: base,
          border: Border.all(
            color: highContrast ? p.textHi : edge,
            width: highContrast ? 2 : 1,
          ),
        ),
        child: ClipRRect(borderRadius: radius, child: content),
      );
      return Semantics(
        button: _interactive ? true : null,
        label: widget.semanticLabel,
        child: content,
      );
    }

    final veil = style.veil(dark);
    content = Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: style.protectText ? null : base.withValues(alpha: veil),
                gradient: style.protectText
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          base.withValues(alpha: veil),
                          base.withValues(alpha: 0.94),
                          base.withValues(alpha: 0.94),
                          base.withValues(alpha: veil),
                        ],
                        stops: const [0, 0.22, 0.8, 1],
                      )
                    : null,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _pressed && !reduced ? 1 : 0),
              duration: reduced ? Duration.zero : ShaktiMotion.press,
              curve: ShaktiMotion.curve,
              builder: (context, energy, _) => CustomPaint(
                painter: GlassBodyPainter(
                  radius: radius,
                  dark: dark,
                  sheen: style.sheen,
                  light: reduced ? Alignment.topLeft : _light,
                  energy: energy,
                ),
              ),
            ),
          ),
        ),
        content,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: GlassRimPainter(
                radius: radius,
                dark: dark,
                ink: p.textHi,
                width: style.rim,
                hairline: style.hairline ? edge : null,
                boost: _pressed ? 1 : 0,
              ),
            ),
          ),
        ),
      ],
    );
    if (style.backdrop) {
      content = GlassRefraction(radius: radius.topLeft.x, child: content);
    }
    // The clip bounds every optical layer, the backdrop filter included, to
    // the rounded shape: nothing rectangular can leave the pane.
    content = ClipRRect(borderRadius: radius, child: content);
    if (style.shadow > 0) {
      content = CustomPaint(
        painter: GlassShadowPainter(
          radius: radius,
          color: p.textHi.withValues(
            alpha: (dark ? 0.12 : 0.10) * style.shadow,
          ),
        ),
        child: content,
      );
    }

    final pressable = _interactive && style.pressScale != 1 && !reduced;
    if (pressable) {
      content = SingleMotionBuilder(
        value: _pressed ? style.pressScale : 1,
        motion: _pressed ? GlassMotion.press : GlassMotion.release,
        child: content,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
      );
    }

    // Only pressable glass listens: a static card under a scrolling finger
    // must not rebuild.
    if (_interactive) {
      content = Listener(
        onPointerDown: (event) => _down(event.localPosition),
        onPointerUp: (_) => _up(),
        onPointerCancel: (_) => _up(),
        child: content,
      );
    }
    return Semantics(
      button: _interactive ? true : null,
      label: widget.semanticLabel,
      child: content,
    );
  }
}

/// The veil's sheen and the fingertip light, beneath the content.
class GlassBodyPainter extends CustomPainter {
  const GlassBodyPainter({
    required this.radius,
    required this.dark,
    this.sheen = 1,
    this.light = Alignment.topLeft,
    this.energy = 0,
  });

  final BorderRadius radius;
  final bool dark;
  final double sheen;
  final Alignment light;
  final double energy;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final shape = glassRRect(rect.deflate(0.7), radius);
    if (sheen > 0) {
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: (dark ? 0.10 : 0.32) * sheen),
              Colors.white.withValues(alpha: 0.01),
              Colors.white.withValues(alpha: (dark ? 0.03 : 0.10) * sheen),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(rect),
      );
    }
    if (energy > 0) {
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = RadialGradient(
            center: light,
            radius: 0.9,
            colors: [
              Colors.white.withValues(alpha: energy * (dark ? 0.06 : 0.38)),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(GlassBodyPainter old) =>
      radius != old.radius ||
      dark != old.dark ||
      sheen != old.sheen ||
      light != old.light ||
      energy != old.energy;
}

/// The curved specular rim, above the content. With a [hairline] colour, a
/// neutral edge sits under the light so a pale pane keeps its outline on a
/// pale ground.
class GlassRimPainter extends CustomPainter {
  const GlassRimPainter({
    required this.radius,
    required this.dark,
    required this.ink,
    this.width = 1.25,
    this.hairline,
    this.boost = 0,
  });

  final BorderRadius radius;
  final bool dark;
  final Color ink;
  final double width;
  final Color? hairline;
  final double boost;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    paintGlassRim(
      canvas,
      glassRRect((Offset.zero & size).deflate(width / 2), radius),
      dark: dark,
      ink: ink,
      width: width,
      hairline: hairline,
      boost: boost,
    );
  }

  @override
  bool shouldRepaint(GlassRimPainter old) =>
      radius != old.radius ||
      dark != old.dark ||
      ink != old.ink ||
      width != old.width ||
      hairline != old.hairline ||
      boost != old.boost;
}

/// Paints the rim along [shape]. Shared with [GlassRimBorder] so Material
/// surfaces (dialogs, sheets, chips, snackbars) carry the same light.
void paintGlassRim(
  Canvas canvas,
  RRect shape, {
  required bool dark,
  required Color ink,
  double width = 1.25,
  Color? hairline,
  double boost = 0,
}) {
  final rect = shape.outerRect;
  if (hairline != null) {
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = hairline.withValues(alpha: hairline.a * (dark ? 0.9 : 0.75)),
    );
  }
  final lift = boost.clamp(0.0, 1.0) * 0.15;
  canvas.drawRRect(
    shape,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = SweepGradient(
        colors: [
          Colors.white.withValues(alpha: (dark ? 0.20 : 0.78) + lift),
          ink.withValues(alpha: 0.12),
          Colors.white.withValues(alpha: (dark ? 0.42 : 0.95) + lift),
          Colors.white.withValues(alpha: 0.04),
          Colors.white.withValues(alpha: (dark ? 0.20 : 0.78) + lift),
        ],
        stops: const [0, 0.22, 0.53, 0.78, 1],
        transform: const GradientRotation(-0.7),
      ).createShader(rect),
  );
}

/// A soft cast shadow painted only outside the shape. A translucent pane
/// must not show a filled shadow plane through itself, and a shadow drawn
/// into a rectangular layer reads as a box; this one has neither.
class GlassShadowPainter extends CustomPainter {
  const GlassShadowPainter({required this.radius, required this.color});

  final BorderRadius radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || color.a == 0) return;
    final rect = Offset.zero & size;
    final shape = glassRRect(rect, radius);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(shape.inflate(40))
      ..addRRect(shape);
    canvas
      ..save()
      ..clipPath(outside)
      ..drawRRect(
        shape.deflate(4).shift(const Offset(0, 8)),
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(GlassShadowPainter old) =>
      radius != old.radius || color != old.color;
}

/// [radius] on [rect], each corner clamped to half the shortest side.
RRect glassRRect(Rect rect, BorderRadius radius) {
  final limit = math.max(0.0, rect.shortestSide / 2);
  Radius c(Radius r) =>
      Radius.elliptical(math.min(r.x, limit), math.min(r.y, limit));
  return RRect.fromRectAndCorners(
    rect,
    topLeft: c(radius.topLeft),
    topRight: c(radius.topRight),
    bottomLeft: c(radius.bottomLeft),
    bottomRight: c(radius.bottomRight),
  );
}

/// A [RoundedRectangleBorder] that also paints the glass rim, so themed
/// Material surfaces (dialogs, bottom sheets, chips, snackbars, menus,
/// cards) share the dock's light without changing their call sites.
class GlassRimBorder extends RoundedRectangleBorder {
  const GlassRimBorder({
    super.side,
    super.borderRadius,
    this.dark = false,
    this.ink = Colors.black,
  });

  final bool dark;
  final Color ink;

  @override
  GlassRimBorder copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
  }) => GlassRimBorder(
    side: side ?? this.side,
    borderRadius: borderRadius ?? this.borderRadius,
    dark: dark,
    ink: ink,
  );

  @override
  GlassRimBorder scale(double t) => GlassRimBorder(
    side: side.scale(t),
    borderRadius: borderRadius * t,
    dark: dark,
    ink: ink,
  );

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    super.paint(canvas, rect, textDirection: textDirection);
    if (rect.isEmpty) return;
    final r = borderRadius.resolve(textDirection);
    paintGlassRim(
      canvas,
      glassRRect(rect.deflate(0.6), r),
      dark: dark,
      ink: ink,
      width: 1.1,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassRimBorder &&
      other.side == side &&
      other.borderRadius == borderRadius &&
      other.dark == dark &&
      other.ink == ink;

  @override
  int get hashCode => Object.hash(side, borderRadius, dark, ink);
}

/// Opens a modal bottom sheet made of [GlassStyle.sheet] glass, with a
/// spring arrival and a drag handle inside the pane.
///
/// Mirrors the [showModalBottomSheet] parameters Shakti uses. Under reduced
/// motion the sheet appears without animation.
Future<T?> showShaktiSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  bool useRootNavigator = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = true,
}) {
  final reduced = ShaktiMotion.reduced(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    elevation: 0,
    clipBehavior: Clip.none,
    sheetAnimationStyle: reduced
        ? AnimationStyle.noAnimation
        : AnimationStyle(
            curve: MotionCurve(motion: GlassMotion.present),
            duration: const Duration(milliseconds: 380),
            reverseCurve: Curves.easeInCubic,
            reverseDuration: const Duration(milliseconds: 220),
          ),
    builder: (sheetContext) => GlassSheet(
      showDragHandle: showDragHandle,
      child: Builder(builder: builder),
    ),
  );
}

/// The pane [showShaktiSheet] wraps its content in. Use it directly for a
/// sheet built some other way.
class GlassSheet extends StatelessWidget {
  const GlassSheet({
    required this.child,
    this.showDragHandle = true,
    super.key,
  });

  final Widget child;
  final bool showDragHandle;

  static const _radius = BorderRadius.vertical(
    top: Radius.circular(ShaktiRadius.lg),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.shakti;
    return ShaktiGlass(
      style: GlassStyle.sheet,
      borderRadius: _radius,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showDragHandle)
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: ShaktiSpace.sm),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.textMid.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(ShaktiRadius.pill),
                    ),
                  ),
                ),
              ),
            ),
          Flexible(child: child),
        ],
      ),
    );
  }
}
