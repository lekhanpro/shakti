import 'package:flutter/material.dart';

import 'tokens.dart';

/// Page transitions for every pushed route.
///
/// Android uses the predictive-back builder: the back gesture previews the
/// page underneath, and other pushes and pops use the Material 3 Expressive
/// fade-forwards shared axis (a horizontal slide with a fade-through).
/// Other platforms use the same fade-forwards axis.
///
/// Under reduced motion no transition is drawn: the new page simply
/// replaces the old one.
class ShaktiPageTransitionsBuilder extends PageTransitionsBuilder {
  const ShaktiPageTransitionsBuilder({required this.background});

  /// The ground shown between the two pages while they cross.
  final Color background;

  PageTransitionsBuilder get _android =>
      PredictiveBackPageTransitionsBuilder(fallbackColor: background);
  PageTransitionsBuilder get _other =>
      FadeForwardsPageTransitionsBuilder(backgroundColor: background);

  @override
  Duration get transitionDuration => _other.transitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _other.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (ShaktiMotion.reduced(context)) return child;
    final builder = Theme.of(context).platform == TargetPlatform.android
        ? _android
        : _other;
    return builder.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}
