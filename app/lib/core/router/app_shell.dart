import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../glass/loupe_tab_bar.dart';
import '../theme/tokens.dart';
import '../widgets/glass_surface.dart';

const _tabs = [
  (Icons.shield_outlined, Icons.shield_rounded, 'Shield'),
  (Icons.map_outlined, Icons.map_rounded, 'Map'),
  (Icons.directions_walk_outlined, Icons.directions_walk_rounded, 'Escort'),
  (Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'Guardian'),
  (Icons.tune_outlined, Icons.tune_rounded, 'Settings'),
];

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
                            icon: Icon(icon),
                            selectedIcon: Icon(selected),
                            label: Text(label),
                          ),
                      ],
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
        extendBody: true,
        body: shell,
        bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : SafeArea(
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
      );
    },
  );
}

/// iOS 27-style navigation: one refractive glass capsule whose selection
/// becomes a clear loupe under the finger, follows the drag, and springs to
/// the chosen tab. Falls back to the solid dock when the user asks for less
/// motion, more contrast, or large text, so nothing depends on the effect.
/// Navigation never waits for the animation.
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

  @override
  Widget build(BuildContext context) {
    final solid =
        ShaktiMotion.reduced(context) ||
        MediaQuery.highContrastOf(context) ||
        MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.textScalerOf(context).scale(10) > 13;
    if (solid) {
      return _SolidDock(selectedIndex: selectedIndex, onSelected: onSelected);
    }
    final brightness = Theme.of(context).brightness;
    return LiquidGlassLayer(
      settings: LiquidGlassSettings.ios27Regular(brightness: brightness),
      defaultAppearance: LiquidGlassAppearance.ios27Regular(
        brightness: brightness,
      ),
      child: LiquidGlassBlendGroup(
        blend: 5,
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
          shadows: _shadows,
          fake: !ui.ImageFilter.isShaderFilterSupported,
          tint: context.shakti.accent,
          tintBrightness: brightness,
        ),
      ),
    );
  }
}

/// Solid fallback: one bounded filter and a gliding highlight.
class _SolidDock extends StatelessWidget {
  const _SolidDock({required this.selectedIndex, required this.onSelected});
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => GlassSurface(
    blur: true,
    clear: true,
    protectText: true,
    radius: 24,
    padding: const EdgeInsets.all(6),
    color: context.shakti.surface,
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
                tween: Tween(
                  begin: selectedIndex.toDouble(),
                  end: selectedIndex.toDouble(),
                ),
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
                      color: context.shakti.accentContainer.withValues(
                        alpha: 0.78,
                      ),
                      border: Border.all(
                        color: context.shakti.accent.withValues(alpha: 0.12),
                      ),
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
                      child: Semantics(
                        label: _tabs[i].$3,
                        button: true,
                        selected: selectedIndex == i,
                        onTap: () => onSelected(i),
                        excludeSemantics: true,
                        child: Tooltip(
                          message: _tabs[i].$3,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => onSelected(i),
                            child: SizedBox(
                              height: height,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedSwitcher(
                                    duration: ShaktiMotion.reduced(context)
                                        ? Duration.zero
                                        : ShaktiMotion.press,
                                    child: Icon(
                                      selectedIndex == i
                                          ? _tabs[i].$2
                                          : _tabs[i].$1,
                                      key: ValueKey('$i-${selectedIndex == i}'),
                                      size: 24,
                                      color: selectedIndex == i
                                          ? context.shakti.accent
                                          : context.shakti.textHi,
                                    ),
                                  ),
                                  if (labels) ...[
                                    const SizedBox(height: ShaktiSpace.xxs),
                                    Text(
                                      _tabs[i].$3,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            fontWeight: selectedIndex == i
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: selectedIndex == i
                                                ? context.shakti.accent
                                                : context.shakti.textHi,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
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
