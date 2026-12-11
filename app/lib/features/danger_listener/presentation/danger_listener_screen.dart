import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/detection_policy.dart';
import '../../../domain/entities/danger_listener.dart';
import '../../home/application/home_providers.dart';
import '../application/danger_listener_controller.dart';

/// Phrases shown to the user. Keep in step with `dangerKeywords` in
/// lib/data/audio/danger_models.dart (features may not import lib/data).
const dangerListenerPhrases = [
  'help me',
  'please help',
  'somebody help',
  'help help',
  'let me go',
  'leave me alone',
  'get away',
  'stop it',
  'bachao',
  'koi bachao',
  'mujhe chhodo',
  'chhodo mujhe',
];

const dangerListenerSounds = ['Screaming', 'Shouting or yelling', 'Crying, sobbing', 'Glass breaking'];

/// Settings and consent for the opt-in, on-device danger listener.
class DangerListenerScreen extends ConsumerStatefulWidget {
  const DangerListenerScreen({super.key});

  @override
  ConsumerState<DangerListenerScreen> createState() => _DangerListenerScreenState();
}

class _DangerListenerScreenState extends ConsumerState<DangerListenerScreen> {
  late final DangerListenerController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(dangerListenerControllerProvider.notifier);
  }

  @override
  void dispose() {
    // Test mode never outlives the screen. Deferred: providers must not be
    // modified while the tree is being finalised.
    final ctrl = _ctrl;
    Future.microtask(() {
      try {
        ctrl.setTestMode(false);
      } catch (_) {
        // Controller already disposed.
      }
    });
    super.dispose();
  }

  Future<void> _save(DangerListenerSettings s) async {
    try {
      await _ctrl.updateSettings(s);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save. Try again.')));
    }
  }

  Future<void> _pickMinute(int current, void Function(int) onPicked) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked != null && mounted) onPicked(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(dangerListenerControllerProvider);
    final s = st.settings;
    final voiceOn = ref.watch(liveSettingsProvider).value?.voiceTrigger ?? false;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Danger listener')),
      body: ShaktiBackdrop(
        child: !st.loaded
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: ShaktiSpace.screen.copyWith(bottom: ShaktiSpace.xl),
                children: [
                  ShaktiPageHeader(
                    title: 'Listen for danger',
                    subtitle: 'Optional. Starts your SOS countdown when it hears a cry for help.',
                    trailing: _StatusBadge(state: st),
                  ),
                  if (!s.consentGiven)
                    _ConsentCard(onAccept: () => _save(s.copyWith(consentGiven: true, enabled: true)))
                  else ...[
                    const _PrivacySummary(),
                    const SizedBox(height: ShaktiSpace.md),
                    _SwitchTile(
                      icon: Icons.hearing_rounded,
                      title: 'Danger listener',
                      subtitle: 'Listens only while Shakti is open or Walk with me is running.',
                      value: s.enabled,
                      onChanged: (v) => _save(s.copyWith(enabled: v)),
                    ),
                    if (st.error != null) ...[
                      const SizedBox(height: ShaktiSpace.xs),
                      StatusPill.warn(st.error!, wrap: true),
                    ],
                    if (voiceOn && s.enabled) ...[
                      const SizedBox(height: ShaktiSpace.xs),
                      const StatusPill.warn(
                        'Voice trigger is also on. Both use the microphone; on some phones only one will hear you.',
                        wrap: true,
                      ),
                    ],
                    const SectionHeader('What to listen for'),
                    _SwitchTile(
                      icon: Icons.record_voice_over_rounded,
                      title: 'Cries for help',
                      subtitle: 'English and Hindi phrases: ${dangerListenerPhrases.join(', ')}.',
                      value: s.keywordDetection,
                      onChanged: (v) => _save(s.copyWith(keywordDetection: v)),
                    ),
                    const SizedBox(height: ShaktiSpace.xs),
                    _SwitchTile(
                      icon: Icons.graphic_eq_rounded,
                      title: 'Sounds of danger',
                      subtitle: '${dangerListenerSounds.join(', ')}.',
                      value: s.soundDetection,
                      onChanged: (v) => _save(s.copyWith(soundDetection: v)),
                    ),
                    const SectionHeader('Sensitivity'),
                    ShaktiCard(
                      padding: const EdgeInsets.symmetric(vertical: ShaktiSpace.xs),
                      child: RadioGroup<DangerSensitivity>(
                        groupValue: s.sensitivity,
                        onChanged: (v) {
                          if (v != null) _save(s.copyWith(sensitivity: v));
                        },
                        child: Column(
                          children: [
                            for (final level in DangerSensitivity.values)
                              RadioListTile<DangerSensitivity>(
                                value: level,
                                title: Text(level.label),
                                subtitle: Text(level.description),
                                controlAffinity: ListTileControlAffinity.trailing,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SectionHeader('Quiet hours'),
                    _SwitchTile(
                      icon: Icons.bedtime_rounded,
                      title: 'Pause at night',
                      subtitle: s.quietHoursEnabled
                          ? 'Not listening ${_hhmm(s.quietStartMinute)} to ${_hhmm(s.quietEndMinute)}.'
                          : 'Listen at any hour.',
                      value: s.quietHoursEnabled,
                      onChanged: (v) => _save(s.copyWith(quietHoursEnabled: v)),
                    ),
                    if (s.quietHoursEnabled)
                      Padding(
                        padding: const EdgeInsets.only(top: ShaktiSpace.xs),
                        child: Wrap(
                          spacing: ShaktiSpace.xs,
                          runSpacing: ShaktiSpace.xs,
                          children: [
                            GlassButton(
                              label: 'From ${_hhmm(s.quietStartMinute)}',
                              icon: Icons.schedule_rounded,
                              variant: GlassVariant.tinted,
                              tone: GlassTone.neutral,
                              semanticLabel: 'Quiet hours start, ${_hhmm(s.quietStartMinute)}. Change',
                              onPressed: () =>
                                  _pickMinute(s.quietStartMinute, (m) => _save(s.copyWith(quietStartMinute: m))),
                            ),
                            GlassButton(
                              label: 'Until ${_hhmm(s.quietEndMinute)}',
                              icon: Icons.schedule_rounded,
                              variant: GlassVariant.tinted,
                              tone: GlassTone.neutral,
                              semanticLabel: 'Quiet hours end, ${_hhmm(s.quietEndMinute)}. Change',
                              onPressed: () =>
                                  _pickMinute(s.quietEndMinute, (m) => _save(s.copyWith(quietEndMinute: m))),
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: ShaktiSpace.sm),
                      child: Text(
                        'Also pauses below ${s.minBatteryPercent}% battery, and during an SOS so the evidence '
                        'recorder can use the microphone.',
                        style: t.bodySmall,
                      ),
                    ),
                  ],
                  const SectionHeader('Test it'),
                  _TestPanel(state: st, onToggle: _ctrl.setTestMode),
                ],
              ),
      ),
    );
  }
}

String _hhmm(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.state});
  final DangerListenerState state;

  @override
  Widget build(BuildContext context) {
    final label = switch (state.status) {
      DangerListenerStatus.listening => state.testMode ? 'Testing' : 'Listening',
      DangerListenerStatus.paused => switch (state.pausedBecause) {
          DangerPause.background => 'Paused',
          DangerPause.sosActive => 'Paused for SOS',
          DangerPause.quietHours => 'Quiet hours',
          DangerPause.lowBattery => 'Low battery',
          null => 'Paused',
        },
      DangerListenerStatus.error => 'Not working',
      DangerListenerStatus.off => 'Off',
    };
    return Semantics(
      label: 'Danger listener status: $label',
      excludeSemantics: true,
      child: switch (state.status) {
        DangerListenerStatus.listening => StatusPill.safe(label),
        DangerListenerStatus.error => StatusPill.warn(label),
        _ => StatusPill.info(label),
      },
    );
  }
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({required this.onAccept});
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShaktiCard(
      padding: const EdgeInsets.all(ShaktiSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text('Before you turn this on', style: t.titleMedium)),
          const SizedBox(height: ShaktiSpace.sm),
          const _Point(Icons.phone_android_rounded, 'Everything runs on this phone. No audio ever leaves it.'),
          const _Point(Icons.mic_off_rounded,
              'Nothing is recorded or saved while listening. Recording starts only if an SOS begins and evidence recording is on.'),
          const _Point(Icons.visibility_rounded,
              'It listens only while Shakti is open, or while Walk with me is running.'),
          const _Point(Icons.warning_amber_rounded,
              'False alarms can happen (TV, games, festivals). Every detection starts the usual SOS countdown, which you can cancel.'),
          const _Point(Icons.group_rounded,
              'If you do not cancel, your trusted contacts are alerted. It never calls 112 by itself.'),
          const _Point(Icons.battery_alert_rounded, 'Listening uses extra battery.'),
          const SizedBox(height: ShaktiSpace.md),
          GlassButton(
            label: 'I understand, turn it on',
            icon: Icons.hearing_rounded,
            expand: true,
            onPressed: onAccept,
            semanticLabel: 'I understand. Turn on the danger listener. Android will ask for microphone access.',
          ),
        ],
      ),
    );
  }
}

class _PrivacySummary extends StatelessWidget {
  const _PrivacySummary();

  @override
  Widget build(BuildContext context) => const ShaktiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Point(Icons.phone_android_rounded, 'On-device only. No audio leaves your phone; nothing is recorded.'),
            _Point(Icons.timer_rounded, 'A detection starts the SOS countdown. Cancel it if it is a false alarm.'),
          ],
        ),
      );
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: ShaktiSpace.xxs),
        child: MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 20, color: context.shakti.accent)),
              const SizedBox(width: ShaktiSpace.sm),
              Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
            ],
          ),
        ),
      );
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ShaktiCard(
        child: MergeSemantics(
          child: Row(
            children: [
              ExcludeSemantics(child: Icon(icon, color: context.shakti.accent)),
              const SizedBox(width: ShaktiSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: ShaktiSpace.xxs),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: ShaktiSpace.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: ShaktiSize.minTap, minHeight: ShaktiSize.minTap),
                child: Switch(value: value, onChanged: onChanged),
              ),
            ],
          ),
        ),
      );
}

class _TestPanel extends StatelessWidget {
  const _TestPanel({required this.state, required this.onToggle});
  final DangerListenerState state;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final last = state.lastSignal;
    final reduced = ShaktiMotion.reduced(context);
    final level = state.testMode && state.listening ? state.level : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SwitchTile(
          icon: Icons.science_rounded,
          title: 'Test mode',
          subtitle: 'Say a phrase or play a sound. Detections show here and never start an SOS.',
          value: state.testMode,
          onChanged: onToggle,
        ),
        if (state.testMode) ...[
          const SizedBox(height: ShaktiSpace.xs),
          ShaktiCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Semantics(
              label: 'Microphone level',
              value: '${(level * 100).round()} percent',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(ShaktiRadius.pill),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: level),
                  duration: reduced ? Duration.zero : ShaktiMotion.fast,
                  builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 12),
                ),
              ),
            ),
            const SizedBox(height: ShaktiSpace.sm),
            Semantics(
              liveRegion: true,
              child: Text(
                last == null
                    ? 'Listening for a detection...'
                    : 'Heard "${last.label}" (${(last.confidence * 100).round()}%): ${_outcome(state.lastOutcome)}',
                style: t.bodyMedium,
              ),
            ),
            const SizedBox(height: ShaktiSpace.xxs),
            Text('Evidence: ${state.hits} of ${state.hitsRequired} needed', style: t.bodySmall),
            if (state.testConfirmations > 0) ...[
              const SizedBox(height: ShaktiSpace.xs),
              StatusPill.danger(
                'Would have started the SOS countdown${state.testConfirmations > 1 ? ' (${state.testConfirmations} times)' : ''}',
                wrap: true,
              ),
            ],
            if (state.error != null) ...[
              const SizedBox(height: ShaktiSpace.xs),
              StatusPill.warn(state.error!, wrap: true),
            ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _outcome(DetectionOutcome? o) => switch (o) {
        DetectionOutcome.confirmed => 'confirmed',
        DetectionOutcome.pending => 'counted, waiting for more',
        DetectionOutcome.belowThreshold => 'too faint, ignored',
        DetectionOutcome.debounced => 'same event, ignored',
        DetectionOutcome.coolingDown => 'just confirmed, cooling down',
        DetectionOutcome.kindDisabled => 'that kind is off',
        DetectionOutcome.quietHours => 'quiet hours',
        DetectionOutcome.lowBattery => 'low battery',
        null => 'waiting',
      };
}
