import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/engines.dart';
import '../../../domain/entities/entities.dart';
import '../../escort/application/escort_controller.dart';
import '../../home/application/home_providers.dart';
import '../application/circle_broadcast.dart';

/// Ride Safe: note the vehicle before getting in and tell the circle by SMS.
/// Optionally starts a Walk With Me timer for the expected trip length.
class RideScreen extends ConsumerStatefulWidget {
  const RideScreen({super.key});

  static const vehicles = ['Cab', 'Auto', 'Bike taxi', 'Bus'];
  static const etas = [15, 30, 45, 60];

  @override
  ConsumerState<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends ConsumerState<RideScreen> {
  final _plate = TextEditingController();
  final _driver = TextEditingController();
  final _destination = TextEditingController();
  String _vehicle = RideScreen.vehicles.first;
  int? _eta = 30;
  bool _alsoEscort = false;
  BroadcastState? _result;

  @override
  void initState() {
    super.initState();
    for (final c in [_plate, _driver, _destination]) {
      c.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _plate.dispose();
    _driver.dispose();
    _destination.dispose();
    super.dispose();
  }

  void _changed() => setState(() => _result = null);

  RideDetails get _details => RideDetails(
    vehicle: _vehicle,
    plate: _plate.text,
    driver: _driver.text,
    destination: _destination.text,
    etaMinutes: _eta,
  );

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(circleBroadcastProvider.notifier)
        .sendRide(_details);
    if (!mounted) return;
    var escortStarted = false;
    if (result is BroadcastSent && _alsoEscort && _eta != null) {
      final escort = ref.read(escortControllerProvider.notifier);
      if (!ref.read(escortControllerProvider).running) {
        unawaited(escort.start(Duration(minutes: _eta!)));
        escortStarted = true;
      }
    }
    setState(() => _result = result);
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          BroadcastSent(:final recipients) =>
            'Handed to SMS for $recipients ${recipients == 1 ? 'contact' : 'contacts'}'
                '${escortStarted ? '. Walk With Me started' : ''}',
          BroadcastFailed(:final reason) => reason,
          _ => 'Not sent',
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final settings =
        ref.watch(liveSettingsProvider).value ?? const SafetySettings();
    final contacts = ref.watch(liveContactsProvider);
    final active = (contacts.value ?? const <EmergencyContact>[])
        .where((c) => c.isActive)
        .length;
    final sending = ref.watch(circleBroadcastProvider) is BroadcastSending;
    final escortRunning = ref.watch(
      escortControllerProvider.select((s) => s.running),
    );
    final broadcast = ref.read(circleBroadcastProvider.notifier);
    final preview = broadcast.previewRide(
      _details,
      settings.userName,
      location: broadcast.lastKnownPoint(),
    );
    final segments = SmsComposer.segments(preview);

    return Scaffold(
      appBar: AppBar(title: const Text('Ride safe')),
      body: ShaktiBackdrop(
        child: ListView(
          padding: ShaktiSpace.screen.copyWith(
            top: ShaktiSpace.sm,
            bottom: ShaktiSpace.xl,
          ),
          children: [
            Text(
              'Note the vehicle before you get in. Your circle gets an SMS '
              'with the plate, where you are going and where you started.',
              style: t.bodyMedium?.copyWith(color: context.shakti.textMid),
            ),
            const SectionHeader('Vehicle'),
            _Choices<String>(
              values: RideScreen.vehicles,
              selected: _vehicle,
              label: (v) => v,
              semanticsPrefix: 'Vehicle',
              onSelected: (v) => setState(() {
                _vehicle = v;
                _result = null;
              }),
            ),
            const SizedBox(height: ShaktiSpace.md),
            _PlateField(controller: _plate),
            const SizedBox(height: ShaktiSpace.md),
            TextField(
              key: const ValueKey('ride-driver'),
              controller: _driver,
              maxLength: 40,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Driver name (optional)',
              ),
            ),
            const SizedBox(height: ShaktiSpace.xs),
            TextField(
              key: const ValueKey('ride-destination'),
              controller: _destination,
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Destination (optional)',
              ),
            ),
            const SectionHeader('Expected trip time'),
            _Choices<int>(
              values: RideScreen.etas,
              selected: _eta,
              label: (m) => '$m min',
              semanticsPrefix: 'Expected trip time',
              onSelected: (m) => setState(() {
                _eta = _eta == m ? null : m;
                _result = null;
              }),
            ),
            const SizedBox(height: ShaktiSpace.md),
            GlassSurface(
              blur: true,
              clear: true,
              padding: const EdgeInsets.symmetric(
                horizontal: ShaktiSpace.md,
                vertical: ShaktiSpace.xs,
              ),
              child: MergeSemantics(
                child: SwitchListTile(
                  key: const ValueKey('ride-escort'),
                  contentPadding: EdgeInsets.zero,
                  value: _alsoEscort && _eta != null && !escortRunning,
                  onChanged: _eta == null || escortRunning
                      ? null
                      : (v) => setState(() => _alsoEscort = v),
                  title: const Text('Also start Walk With Me'),
                  subtitle: Text(
                    escortRunning
                        ? 'A Walk With Me timer is already running.'
                        : _eta == null
                        ? 'Pick an expected trip time to use the timer.'
                        : 'If you do not check in within $_eta min, an SOS '
                              'starts. You can extend or end it with your PIN.',
                  ),
                ),
              ),
            ),
            const SectionHeader('Message preview'),
            _Preview(text: preview, segments: segments),
            const SizedBox(height: ShaktiSpace.lg),
            if (contacts.hasValue && active == 0)
              OutlinedButton.icon(
                onPressed: () => context.push(Routes.contacts),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(ShaktiSize.minTap),
                ),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('Add a trusted contact first'),
              )
            else
              FilledButton.icon(
                key: const ValueKey('ride-send'),
                onPressed: sending || active == 0 ? null : _send,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                icon: sending
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  sending
                      ? 'Sending...'
                      : 'Send to $active ${active == 1 ? 'contact' : 'contacts'}',
                ),
              ),
            if (_result case final BroadcastState result
                when result is BroadcastSent || result is BroadcastFailed) ...[
              const SizedBox(height: ShaktiSpace.md),
              _ResultCard(result: result),
            ],
            const SizedBox(height: ShaktiSpace.md),
            Text(
              'SMS handoff is not delivery confirmation. Carrier SMS needs '
              'signal and SMS permission. In danger, use SOS or call 112.',
              style: t.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Plate input with a live, advisory plausibility hint and formatted preview.
class _PlateField extends StatelessWidget {
  const _PlateField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final raw = controller.text;
    final normalized = VehiclePlate.normalize(raw);
    final plausible = VehiclePlate.isPlausible(raw);
    final String helper;
    final Color color;
    if (normalized.isEmpty) {
      helper = 'For example KA 01 AB 1234 or 22 BH 1234 AA';
      color = context.shakti.textMid;
    } else if (plausible) {
      helper = 'Looks complete: ${VehiclePlate.format(raw)}';
      color = context.shakti.safe;
    } else {
      helper =
          'Check the plate: ${VehiclePlate.format(raw)}. You can still send it.';
      color = context.shakti.warn;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const ValueKey('ride-plate'),
          controller: controller,
          maxLength: 16,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: 'Number plate',
            counterText: '',
          ),
        ),
        const SizedBox(height: ShaktiSpace.xxs),
        Semantics(
          liveRegion: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                normalized.isEmpty
                    ? Icons.info_outline_rounded
                    : plausible
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
                size: 18,
                color: color,
              ),
              const SizedBox(width: ShaktiSpace.xs),
              Expanded(
                child: Text(
                  helper,
                  key: const ValueKey('ride-plate-hint'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A wrap of single-choice glass chips. Each chip meets the 48 dp target.
class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    required this.semanticsPrefix,
  });

  final List<T> values;
  final T? selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final String semanticsPrefix;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Wrap(
      spacing: ShaktiSpace.xs,
      runSpacing: ShaktiSpace.xs,
      children: [
        for (final v in values)
          Semantics(
            button: true,
            selected: v == selected,
            label: '$semanticsPrefix: ${label(v)}',
            onTap: () => onSelected(v),
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: ShaktiSize.minTap,
                minWidth: ShaktiSize.minTap,
              ),
              child: GlassSurface(
                blur: true,
                clear: true,
                radius: ShaktiRadius.pill,
                padding: const EdgeInsets.symmetric(
                  horizontal: ShaktiSpace.md,
                  vertical: ShaktiSpace.sm,
                ),
                color: v == selected ? context.shakti.accentContainer : null,
                borderColor: v == selected ? context.shakti.accent : null,
                onTap: () => onSelected(v),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (v == selected) ...[
                      Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: context.shakti.accent,
                      ),
                      const SizedBox(width: ShaktiSpace.xxs),
                    ],
                    Text(label(v), style: t.labelLarge),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.text, required this.segments});

  final String text;
  final int segments;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassSurface(
      blur: true,
      clear: true,
      semanticLabel: 'SMS preview, $segments ${segments == 1 ? 'part' : 'parts'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            text,
            key: const ValueKey('ride-preview'),
            style: t.bodyMedium,
          ),
          const SizedBox(height: ShaktiSpace.sm),
          Text(
            '$segments SMS ${segments == 1 ? 'part' : 'parts'} per contact. '
            'Your location link is added when you send, if available.',
            key: const ValueKey('ride-segments'),
            style: t.bodySmall?.copyWith(color: context.shakti.textMid),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final BroadcastState result;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ok = result is BroadcastSent;
    final title = switch (result) {
      BroadcastSent(:final recipients) =>
        'Handed to SMS for $recipients ${recipients == 1 ? 'contact' : 'contacts'}',
      BroadcastFailed() => 'Not sent',
      _ => '',
    };
    final body = switch (result) {
      BroadcastSent() =>
        'Your phone passed the message to the carrier. That is not delivery '
            'confirmation, so call someone if it matters.',
      BroadcastFailed(:final reason) => reason,
      _ => '',
    };
    return Semantics(
      liveRegion: true,
      child: GlassSurface(
        key: ValueKey(ok ? 'ride-result-ok' : 'ride-result-failed'),
        color: ok
            ? context.shakti.safeContainer
            : context.shakti.warningContainer,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              ok ? Icons.mark_chat_read_outlined : Icons.sms_failed_outlined,
              color: ok ? context.shakti.safe : context.shakti.warn,
            ),
            const SizedBox(width: ShaktiSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.titleSmall),
                  const SizedBox(height: ShaktiSpace.xxs),
                  Text(body, style: t.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
