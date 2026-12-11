import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../glass/loupe_tab_bar.dart';
import '../glass/shakti_glass.dart';
import '../theme/tokens.dart';
import '../widgets/glass_icon.dart';
import '../widgets/glass_surface.dart';
import 'tools_sheet.dart';

/// The four original destinations. Walk with me (Escort) moved out of the
/// tab bar into the Tools menu, which the round glass button beside the bar
/// opens; `/escort` is a full-screen route.
const _tabs = [
  (Icons.shield_outlined, Icons.shield_rounded, 'Shield'),
  (Icons.map_outlined, Icons.map_rounded, 'Map'),
  (Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'Guardian'),
  (Icons.tune_outlined, Icons.tune_rounded, 'Settings'),
];

/// Height of the floating dock, the tab capsule and the Tools button.
const _dockHeight = 62.0;

/// Existing branch state stays alive. The glass dock yields to the keyboard.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});
  final StatefulNavigationShell shell;
  void _select(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth >= 760) {
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.all(ShaktiSpace.md),
                  child: GlassSurface(
                    blur: true,
                    padding: EdgeInsets.zero,
                    child: NavigationRail(
                      backgroundColor: Colors.transparent,
                      selectedIndex: shell.currentIndex,
                      onDestinationSelected: _select,
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final (icon, selected, label) in _tabs)
                          NavigationRailDestination(
                            icon: GlassIcon(icon, size: 36),
                            selectedIcon: GlassIcon(
                              selected,
                              size: 36,
                              selected: true,
                            ),
                            label: Text(label),
                          ),
                      ],
                      trailing: const Padding(
                        padding: EdgeInsets.only(top: ShaktiSpace.md),
                        child: _ToolsButton(solid: true),
                      ),
                    ),
                  ),
                ),
                Expanded(child: shell),
              ],
            ),
          ),
        );
      }
      return Scaffold(
        // Content scrolls under the floating dock; there is no bar behind it,
        // only a soft scroll-edge fade.
        extendBody: true,
        body: shell,
        bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : DockScrollEdge(
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(
                    ShaktiSpace.md,
                    0,
                    ShaktiSpace.md,
                    ShaktiSpace.sm,
                  ),
                  child: ShaktiDock(
                    selectedIndex: shell.currentIndex,
                    onSelected: _select,
                  ),
                ),
              ),
      );
    },
  );
}

/// iOS 27-style navigation: a refractive glass capsule of four tabs whose
/// selection turns into a clear loupe under the finger, follows the drag and
/// springs to the chosen tab, beside a round glass Tools button. Both are
/// fully transparent glass that bends what scrolls beneath them, merged in
/// one blend group. Falls back to the solid dock when the user asks for less
/// motion (instant), more contrast, or large text, so nothing depends on the
/// effect. Navigation never waits for the animation.
class ShaktiDock extends StatelessWidget {
  const ShaktiDock({
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  // No exterior shadow: inside a blend group the renderer paints glass
  // shadows into a rectangular save layer, which showed on device as a dark
  // box around the bar. The glass rim and refraction separate it instead.
  static const _shadows = <BoxShadow>[];

  static bool solidFor(BuildContext context) =>
      ShaktiMotion.reduced(context) ||
      MediaQuery.highContrastOf(context) ||
      MediaQuery.accessibleNavigationOf(context) ||
      MediaQuery.textScalerOf(context).scale(10) > 13;

  @override
  Widget build(BuildContext context) {
    if (solidFor(context)) {
      return Row(
        children: [
          Expanded(
            child: _SolidDock(
              selectedIndex: selectedIndex,
              onSelected: onSelected,
            ),
          ),
          const SizedBox(width: ShaktiSpace.xs),
          const _ToolsButton(solid: true),
        ],
      );
    }
    final brightness = Theme.of(context).brightness;
    // The capsule envelope bounds everything the glass layer paints. The
    // renderer filters through a rectangular clip around its shapes; with
    // this rounded clip above it, no filter output, contour or shadow can
    // leave the pill and the drop, so the dock can never show a box.
    return ClipPath(
      clipper: const DockEnvelopeClipper(),
      child: LiquidGlassLayer(
        settings: LiquidGlassSettings.ios27Regular(brightness: brightness),
        defaultAppearance: LiquidGlassAppearance.ios27Regular(
          brightness: brightness,
        ),
        child: LiquidGlassBlendGroup(
          blend: 5,
          child: Row(
            children: [
              Expanded(
                child: LoupeTabBar(
                  tabs: [
                    for (final (_, selected, label) in _tabs)
                      BottomBarTab(icon: selected, label: label),
                  ],
                  selectedIndex: selectedIndex,
                  onSelected: (i) {
                    HapticFeedback.selectionClick();
                    onSelected(i);
                  },
                  height: _dockHeight,
                  shadows: _shadows,
                  fake: !ui.ImageFilter.isShaderFilterSupported,
                  tint: context.shakti.accent,
                  tintBrightness: brightness,
                ),
              ),
              const SizedBox(width: ShaktiSpace.xs),
              const _ToolsButton(solid: false),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded envelope around the dock's capsule and Tools drop.
///
/// [margin] leaves room for the held loupe, which reaches about 11 dp past
/// the bar, and for the bar's 4.2% swell and end stretch. Every edge of the
/// envelope is round, so even a stray pixel inside it would read as part of
/// the glass rather than as a rectangle.
class DockEnvelopeClipper extends CustomClipper<Path> {
  const DockEnvelopeClipper({this.margin = 16});

  final double margin;

  @override
  Path getClip(Size size) {
    final drop = Rect.fromLTWH(
      size.width - _dockHeight,
      (size.height - _dockHeight) / 2,
      _dockHeight,
      _dockHeight,
    );
    final capsule = Rect.fromLTRB(
      0,
      drop.top,
      drop.left - ShaktiSpace.xs,
      drop.bottom,
    );
    RRect round(Rect r) {
      final grown = r.inflate(margin);
      return RRect.fromRectAndRadius(
        grown,
        Radius.circular(grown.shortestSide / 2),
      );
    }

    return Path()
      ..addRRect(round(capsule))
      ..addRRect(round(drop));
  }

  @override
  bool shouldReclip(DockEnvelopeClipper oldClipper) =>
      oldClipper.margin != margin;
}

/// The scroll-edge effect beneath the floating dock: the page ground rises
/// from clear, 24 dp above the dock, to a dense veil at the screen edge.
///
/// Cards and outlines that scroll under the dock fade out instead of
/// framing it, and the glass keeps a calm backdrop to refract. It never
/// takes a touch. High contrast makes the band solid; it is static, so
/// reduced motion needs no change.
class DockScrollEdge extends StatelessWidget {
  const DockScrollEdge({required this.child, super.key});

  final Widget child;

  static const rise = ShaktiSpace.lg;

  @override
  Widget build(BuildContext context) {
    final ground = context.shakti.bg;
    final solid = MediaQuery.highContrastOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: solid
                      ? [ground.withValues(alpha: 0), ground, ground]
                      : [
                          ground.withValues(alpha: 0),
                          ground.withValues(alpha: 0.82),
                          ground.withValues(alpha: 0.94),
                        ],
                  stops: const [0, 0.38, 1],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: rise),
          child: child,
        ),
      ],
    );
  }
}

/// The round Tools button. In the glass dock it is a glass drop that joins
/// the capsule's blend group, so the two merge like one liquid when the
/// screen is narrow; elsewhere it is a solid disc.
class _ToolsButton extends StatefulWidget {
  const _ToolsButton({required this.solid});

  final bool solid;

  static const tapKey = ValueKey('dock-tools');

  @override
  State<_ToolsButton> createState() => _ToolsButtonState();
}

class _ToolsButtonState extends State<_ToolsButton> {
  bool _pressed = false;

  void _open() {
    HapticFeedback.selectionClick();
    showToolsSheet(context);
  }

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.shakti;
    final reduced = ShaktiMotion.reduced(context);
    final icon = GlassIcon(
      _pressed ? Icons.grid_view_rounded : Icons.grid_view_outlined,
      size: 40,
      selected: _pressed,
    );
    final Widget body = widget.solid
        // The dock's fallback drop: the same glass as the fallback bar.
        ? ShaktiGlass(
            style: GlassStyle.bar.copyWith(radius: ShaktiRadius.pill),
            padding: EdgeInsets.zero,
            color: p.surface,
            child: SizedBox.square(
              dimension: _dockHeight,
              child: Center(child: icon),
            ),
          )
        : LiquidGlass.grouped(
            shape: const LiquidRoundedSuperellipse(
              borderRadius: _dockHeight / 2,
            ),
            clipBehavior: Clip.none,
            child: SizedBox.square(
              dimension: _dockHeight,
              child: Center(child: icon),
            ),
          );
    return Semantics(
      button: true,
      label: 'Tools',
      hint: 'Walk with me, Ride safe, Fake call and more',
      onTap: _open,
      excludeSemantics: true,
      child: Tooltip(
        message: 'Tools',
        child: GestureDetector(
          key: _ToolsButton.tapKey,
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _press(true),
          onTapCancel: () => _press(false),
          onTapUp: (_) => _press(false),
          onTap: _open,
          child: AnimatedScale(
            scale: _pressed && !reduced ? 1.08 : 1,
            duration: reduced ? Duration.zero : ShaktiMotion.press,
            curve: _pressed ? ShaktiMotion.curve : Curves.easeOutBack,
            child: body,
          ),
        ),
      ),
    );
  }
}

/// Solid fallback: an opaque bar, glass discs and a highlight that moves
/// instantly under reduced motion.
class _SolidDock extends StatelessWidget {
  const _SolidDock({required this.selectedIndex, required this.onSelected});
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.shakti;
    final highContrast = MediaQuery.highContrastOf(context);
    return GlassSurface(
      blur: true,
      radius: 24,
      padding: const EdgeInsets.all(6),
      color: p.surface,
      borderColor: highContrast ? p.textHi : null,
      child: LayoutBuilder(
        builder: (context, box) {
          final labels = MediaQuery.textScalerOf(context).scale(11) <= 15;
          final height = labels ? 64.0 : 56.0;
          final width = box.maxWidth / _tabs.length;
          return SizedBox(
            height: height,
            child: Stack(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: selectedIndex.toDouble()),
                  duration: ShaktiMotion.reduced(context)
                      ? Duration.zero
                      : ShaktiMotion.navigation,
                  curve: ShaktiMotion.curve,
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: p.accentContainer,
                        border: highContrast
                            ? Border.all(color: p.textHi, width: 2)
                            : null,
                      ),
                    ),
                  ),
                  builder: (_, value, child) => Transform.translate(
                    offset: Offset(value * width, 0),
                    child: child,
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      Expanded(
                        child: _SolidTab(
                          index: i,
                          selected: selectedIndex == i,
                          labels: labels,
                          height: height,
                          onSelected: onSelected,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SolidTab extends StatelessWidget {
  const _SolidTab({
    required this.index,
    required this.selected,
    required this.labels,
    required this.height,
    required this.onSelected,
  });

  final int index;
  final bool selected;
  final bool labels;
  final double height;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.shakti;
    final (icon, selectedIcon, label) = _tabs[index];
    final ink = selected ? p.accent : p.textHi;
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      onTap: () => onSelected(index),
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => onSelected(index),
          child: SizedBox(
            height: height,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GlassIcon(
                  selected ? selectedIcon : icon,
                  size: labels ? 32 : 36,
                  selected: selected,
                ),
                if (labels) ...[
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: ink,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
