import 'package:flutter/material.dart';

import '../glass/shakti_glass.dart';
import '../theme/tokens.dart';

/// Bounded glass for floating controls and grouped content: a thin wrapper
/// over [ShaktiGlass], kept for its established API.
///
/// Without [blur] it is in-flow [GlassStyle.card] material (no backdrop
/// filter). With [blur] it is floating glass that refracts the scene: [clear]
/// for bold controls, the denser sheet veil for text-rich overlays, and
/// [protectText] for navigation bars.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    this.padding = const EdgeInsets.all(ShaktiSpace.md),
    this.radius = ShaktiRadius.card,
    this.blur = false,
    this.clear = false,
    this.protectText = false,
    this.onTap,
    this.color,
    this.borderColor,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool blur;

  /// Clear glass is for bold controls; text-rich overlays use a stronger veil.
  final bool clear;

  /// A denser central band keeps navigation ink separate from scrolling words.
  final bool protectText;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final String? semanticLabel;

  /// The [GlassStyle] these settings select.
  GlassStyle get style {
    if (!blur) return GlassStyle.card.copyWith(radius: radius);
    if (protectText) return GlassStyle.bar.copyWith(radius: radius);
    final base = clear ? GlassStyle.control : GlassStyle.sheet;
    return base.copyWith(radius: radius, pressScale: 0.985);
  }

  @override
  Widget build(BuildContext context) => ShaktiGlass(
    style: style,
    padding: padding,
    color: color,
    borderColor: borderColor,
    onTap: onTap,
    semanticLabel: semanticLabel,
    child: child,
  );
}

/// One static ambient field shared by app pages; no background animation ticker.
class ShaktiBackdrop extends StatelessWidget {
  const ShaktiBackdrop({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: context.shakti.bg, child: child);
}

class ShaktiPageHeader extends StatelessWidget {
  const ShaktiPageHeader({
    required this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: ShaktiSpace.sm, bottom: ShaktiSpace.lg),
    child: LayoutBuilder(
      builder: (context, box) {
        final compactHeading =
            box.maxWidth < 360 &&
            MediaQuery.textScalerOf(context).scale(28) > 40;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: compactHeading
                          ? Theme.of(context).textTheme.headlineSmall
                          : Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: ShaktiSpace.xs),
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: ShaktiSpace.sm),
              trailing!,
            ],
          ],
        );
      },
    ),
  );
}
