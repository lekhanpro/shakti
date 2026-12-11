import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/engines.dart';
import '../../../domain/entities/entities.dart';
import '../../home/application/home_providers.dart';
import '../application/circle_broadcast.dart';

/// Asks for confirmation, then sends the "I'm safe" check-in and reports the
/// outcome in a snackbar.
Future<void> showCheckInSheet(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const CheckInSheet(),
  );
  if (confirmed != true) return;
  final result = await container
      .read(circleBroadcastProvider.notifier)
      .sendCheckIn();
  messenger.showSnackBar(
    SnackBar(
      content: Text(switch (result) {
        BroadcastSent(:final recipients) =>
          'Check-in handed to SMS for $recipients '
              '${recipients == 1 ? 'contact' : 'contacts'}. '
              'Handoff is not delivery confirmation.',
        BroadcastFailed(:final reason) => 'Check-in not sent. $reason',
        _ => 'Check-in not sent.',
      }),
    ),
  );
}

class CheckInSheet extends ConsumerWidget {
  const CheckInSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final settings =
        ref.watch(liveSettingsProvider).value ?? const SafetySettings();
    final active =
        (ref.watch(liveContactsProvider).value ?? const <EmergencyContact>[])
            .where((c) => c.isActive)
            .length;
    final broadcast = ref.read(circleBroadcastProvider.notifier);
    final preview = broadcast.previewCheckIn(
      settings.userName,
      location: broadcast.lastKnownPoint(),
      settings: settings,
    );
    final segments = SmsComposer.segments(preview);
    return SafeArea(
      child: SingleChildScrollView(
        padding: ShaktiSpace.screen.copyWith(bottom: ShaktiSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text("Tell your circle you're safe", style: t.titleLarge),
            ),
            const SizedBox(height: ShaktiSpace.xs),
            Text(
              active == 0
                  ? 'You have no active trusted contacts.'
                  : 'This SMS goes to $active '
                        '${active == 1 ? 'contact' : 'contacts'}.',
              style: t.bodyMedium?.copyWith(color: context.shakti.textMid),
            ),
            const SizedBox(height: ShaktiSpace.md),
            GlassSurface(
              blur: true,
              clear: true,
              semanticLabel: 'Message preview',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preview,
                    key: const ValueKey('checkin-preview'),
                    style: t.bodyMedium,
                  ),
                  const SizedBox(height: ShaktiSpace.xs),
                  Text(
                    '$segments SMS ${segments == 1 ? 'part' : 'parts'}. '
                    'Your location link is added if available.',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
            if (active == 0)
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).pop(false);
                  GoRouter.of(context).push(Routes.contacts);
                },
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('Add a trusted contact'),
              ),
            const SizedBox(height: ShaktiSpace.lg),
            GlassButton(
              key: const ValueKey('checkin-send'),
              onPressed: active == 0
                  ? null
                  : () => Navigator.of(context).pop(true),
              expand: true,
              tone: GlassTone.safe,
              icon: Icons.verified_user_outlined,
              label: "Send I'm safe",
            ),
            const SizedBox(height: ShaktiSpace.xs),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(ShaktiSize.minTap),
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
