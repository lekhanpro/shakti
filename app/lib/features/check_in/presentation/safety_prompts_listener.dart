import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../trip/application/battery_watch.dart';
import '../../trip/application/circle_broadcast.dart';
import '../application/check_in_controller.dart';
import 'check_in_screen.dart';

/// Shows the "Are you safe?" check-in prompt and the low-battery offer on any
/// tab or pushed screen. The decisions live in the controllers; this only
/// surfaces them.
class SafetyPromptsListener extends ConsumerWidget {
  const SafetyPromptsListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(checkInControllerProvider.select((s) => s.awaitingDue), (prev, next) {
      if (next == null || next == prev || !context.mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          key: const ValueKey('check-in-snackbar'),
          content: const Text('Are you safe? Confirm your check-in with your PIN.'),
          duration: const Duration(minutes: 1),
          action: SnackBarAction(
            label: "I'm safe",
            onPressed: () {
              if (context.mounted) confirmCheckIn(context, ref);
            },
          ),
        ),
      );
    });
    ref.listen(batteryWatchProvider.select((s) => s.offer), (prev, next) {
      if (!next || prev == true || !context.mounted) return;
      final level = ref.read(batteryWatchProvider).level ?? 0;
      final messenger = ScaffoldMessenger.maybeOf(context);
      // Callbacks may run after this widget rebuilt; use the container.
      final container = ProviderScope.containerOf(context, listen: false);
      messenger
          ?.showSnackBar(
            SnackBar(
              key: const ValueKey('battery-snackbar'),
              content: Text('Battery at $level%. Tell your circle your phone may switch off?'),
              duration: const Duration(seconds: 20),
              action: SnackBarAction(
                label: 'Send notice',
                onPressed: () async {
                  final result = await container.read(circleBroadcastProvider.notifier).sendLowBattery(level);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(switch (result) {
                        BroadcastSent(:final recipients) =>
                          'Low-battery notice handed to SMS for $recipients '
                              '${recipients == 1 ? 'contact' : 'contacts'}.',
                        BroadcastFailed(:final reason) => 'Notice not sent. $reason',
                        _ => 'Notice not sent.',
                      }),
                    ),
                  );
                },
              ),
            ),
          )
          .closed
          .then((_) => container.read(batteryWatchProvider.notifier).dismiss());
    });
    return child;
  }
}
