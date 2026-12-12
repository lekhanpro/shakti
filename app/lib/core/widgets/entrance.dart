import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// A one-time staggered entrance: the child rises 16 dp and fades in on the
/// Material 3 Expressive emphasized curve, [index] steps of
/// [ShaktiMotion.stagger] after the first item.
///
/// It runs once, when the item first mounts, and never on rebuilds. Only an
/// opacity and a translation animate around a constant child, so nothing
/// below rebuilds per frame. Touches and semantics work from the first frame.
/// Under reduced motion the child is shown as it is.
class Entrance extends StatelessWidget {
  const Entrance({required this.child, this.index = 0, super.key});

  final Widget child;
  final int index;

  /// Later items join without waiting longer than this.
  static const _maxSteps = 8;
  static const _rise = 16.0;

  @override
  Widget build(BuildContext context) {
    if (ShaktiMotion.reduced(context)) return child;
    final steps = index.clamp(0, _maxSteps);
    final delay = ShaktiMotion.stagger * steps;
    final total = delay + ShaktiMotion.page;
    final start = delay.inMicroseconds / total.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: ShaktiMotion.emphasized),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * _rise),
          child: child,
        ),
      ),
    );
  }
}
