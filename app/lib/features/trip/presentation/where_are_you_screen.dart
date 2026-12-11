import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/sms_composer.dart';
import '../../../domain/entities/entities.dart';
import '../../home/application/home_providers.dart';
import '../application/circle_broadcast.dart';

/// "Where are you?" reply: pick the contact who asked and send them your
/// location in one SMS. Shakti never reads your messages; this is only ever
/// sent when you tap send.
class WhereAreYouScreen extends ConsumerWidget {
  const WhereAreYouScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final contacts = ref.watch(liveContactsProvider);
    final list = contacts.value ?? const <EmergencyContact>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Where are you? reply')),
      body: SafeArea(
        child: ListView(
          padding: ShaktiSpace.screen.copyWith(bottom: ShaktiSpace.xl),
          children: [
            Text(
              'Someone in your circle asked where you are? Pick them and Shakti texts your '
              'current location to that one person. Your messages are never read.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: ShaktiSpace.md),
            if (contacts.isLoading && list.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (list.isEmpty)
              EmptyState(
                icon: Icons.group_add_outlined,
                title: 'No contacts yet',
                message: 'Add the people who check on you.',
                action: OutlinedButton(
                  onPressed: () => context.push(Routes.contacts),
                  child: const Text('Add a contact'),
                ),
              )
            else
              for (final c in list) ...[
                ShaktiCard(
                  key: ValueKey('where-${c.id}'),
                  semanticLabel: 'Reply to ${c.name} with my location',
                  onTap: () => _reply(context, ref, c),
                  child: Row(
                    children: [
                      const GlassIcon(Icons.person_pin_circle_outlined, size: 40),
                      const SizedBox(width: ShaktiSpace.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: t.titleMedium),
                            Text(c.phone, style: t.bodySmall),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: ShaktiSpace.xs),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _reply(BuildContext context, WidgetRef ref, EmergencyContact c) async {
    final messenger = ScaffoldMessenger.of(context);
    final broadcast = ref.read(circleBroadcastProvider.notifier);
    final preview = broadcast.previewWhereAmI(location: broadcast.lastKnownPoint());
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) {
        final t = Theme.of(sheet).textTheme;
        final segments = SmsComposer.segments(preview);
        return SafeArea(
          child: Padding(
            padding: ShaktiSpace.screen.copyWith(bottom: ShaktiSpace.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(header: true, child: Text('Send to ${c.name}?', style: t.titleLarge)),
                const SizedBox(height: ShaktiSpace.sm),
                GlassSurface(
                  semanticLabel: 'Message preview',
                  child: Text(preview, style: t.bodyMedium),
                ),
                const SizedBox(height: ShaktiSpace.xs),
                Text(
                  '$segments SMS ${segments == 1 ? 'part' : 'parts'}. A fresh location is used when sending.',
                  style: t.bodySmall,
                ),
                const SizedBox(height: ShaktiSpace.md),
                GlassButton(
                  key: const ValueKey('where-send'),
                  label: 'Send my location',
                  icon: Icons.send_rounded,
                  tone: GlassTone.safe,
                  expand: true,
                  onPressed: () => Navigator.of(sheet).pop(true),
                ),
                const SizedBox(height: ShaktiSpace.xs),
                OutlinedButton(
                  onPressed: () => Navigator.of(sheet).pop(false),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(ShaktiSize.minTap)),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (ok != true) return;
    final result = await broadcast.sendWhereAmI(c);
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          BroadcastSent() => 'Location handed to SMS for ${c.name}. Handoff is not delivery confirmation.',
          BroadcastFailed(:final reason) => 'Not sent. $reason',
          _ => 'Not sent.',
        }),
      ),
    );
  }
}
