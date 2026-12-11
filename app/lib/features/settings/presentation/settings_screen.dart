import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../home/application/home_providers.dart';
import '../../lock/application/lock_controller.dart';
import '../../safe_home/presentation/plan_tab.dart' show SmsVisibilityCard;

/// Settings grouped by what the user is deciding: who gets alerted, what
/// starts an SOS, what happens during one, and how the app is protected.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  Future<void> _save(SafetySettings value) async {
    setState(() => _busy = true);
    try {
      await ref.read(settingsRepositoryProvider).save(value);
      await ref
          .read(nativeGuardServiceProvider)
          .setSecureScreen(value.secureScreen);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not apply settings.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(
    String title,
    String initial,
    void Function(String) save,
  ) async {
    final text = TextEditingController(text: initial);
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: TextField(
          controller: text,
          autofocus: true,
          maxLength: 100,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.pop(ctx, value.trim()),
          decoration: InputDecoration(labelText: title),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, text.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    text.dispose();
    if (value != null && mounted) save(value);
  }

  Future<void> _pickCountdown(SafetySettings s) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Countdown before SOS'),
        children: [
          for (final secs in const [3, 5, 10, 15])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, secs),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: ShaktiSize.minTap),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('$secs seconds${secs == s.countdownSeconds ? ' (current)' : ''}'),
                ),
              ),
            ),
        ],
      ),
    );
    if (picked != null && mounted) await _save(s.copyWith(countdownSeconds: picked));
  }

  Widget _toggle(
    IconData icon,
    String title,
    String subtitle,
    bool value,
    SafetySettings Function(bool) update,
  ) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: ShaktiSpace.md,
      vertical: ShaktiSpace.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _TileIcon(icon),
            const SizedBox(width: ShaktiSpace.sm),
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            const SizedBox(width: ShaktiSpace.xs),
            Semantics(
              label: title,
              child: Switch(
                value: value,
                onChanged: _busy ? null : (v) => _save(update(v)),
              ),
            ),
          ],
        ),
        const SizedBox(height: ShaktiSpace.xxs),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );

  Widget _link(
    IconData icon,
    String title,
    String? subtitle,
    VoidCallback? onTap,
  ) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(ShaktiSpace.md),
      child: Row(
        children: [
          _TileIcon(icon),
          const SizedBox(width: ShaktiSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: ShaktiSpace.xxs),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(width: ShaktiSpace.xs),
          Icon(
            Icons.chevron_right_rounded,
            color: context.shakti.textLo,
            size: 20,
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final contacts =
        ref.watch(liveContactsProvider).value ?? const <EmergencyContact>[];
    final activeCount = contacts.where((c) => c.isActive).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ShaktiBackdrop(
        child: ref
            .watch(liveSettingsProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => EmptyState(
                icon: Icons.tune_rounded,
                title: 'Could not load settings',
                message: 'Your saved preferences could not be read. Try again.',
                action: OutlinedButton.icon(
                  onPressed: () => ref.invalidate(liveSettingsProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try again'),
                ),
              ),
              data: (s) => ListView(
                padding: ShaktiSpace.screen.copyWith(
                  bottom: ShaktiSpace.dockClearance,
                ),
                children: [
                  const ShaktiPageHeader(
                    title: 'Your safety, your way.',
                    subtitle: 'Choose how Shakti responds when you need it.',
                  ),
                  _Profile(
                    name: s.userName,
                    onEdit: _busy
                        ? null
                        : () => _edit(
                            'Your name',
                            s.userName,
                            (v) => _save(s.copyWith(userName: v)),
                          ),
                  ),
                  const SectionHeader('Appearance'),
                  _AppearanceChoices(
                    value: s.appearance,
                    enabled: !_busy,
                    onChanged: (value) => _save(s.copyWith(appearance: value)),
                  ),
                  const SectionHeader('Your safety network'),
                  _Group(
                    children: [
                      _link(
                        Icons.group_rounded,
                        'Trusted contacts',
                        '$activeCount of 5 receive SOS',
                        () => context.push(Routes.contacts),
                      ),
                      _link(
                        Icons.place_rounded,
                        'Safe places',
                        'Arrival points for Walk with me',
                        () => context.push(Routes.safePlaces),
                      ),
                      _link(
                        Icons.medical_information_outlined,
                        'Medical ID',
                        s.medicalIdOnLock
                            ? 'Shown on the lock screen for responders'
                            : 'Blood group, allergies, notes',
                        () => context.push(Routes.medicalId),
                      ),
                      _link(
                        Icons.menu_book_outlined,
                        'Safety guides',
                        'Practical advice, works offline',
                        () => context.push(Routes.guides),
                      ),
                      _link(
                        Icons.alarm_on_outlined,
                        'Check on me',
                        'Scheduled "Are you safe?" with SOS fallback',
                        () => context.push(Routes.checkIns),
                      ),
                      _link(
                        Icons.download_for_offline_outlined,
                        'Offline safety pack',
                        'Save nearby police, hospitals and shelters',
                        () => context.push(Routes.safetyPack),
                      ),
                      _link(
                        Icons.person_pin_circle_outlined,
                        'Where are you? reply',
                        'Text your location to one contact',
                        () => context.push(Routes.whereAreYou),
                      ),
                    ],
                  ),
                  const SectionHeader('What starts an SOS'),
                  _Group(
                    children: [
                      _toggle(
                        Icons.power_settings_new_rounded,
                        'Power trigger',
                        'Triple screen-toggle detection; test on your device.',
                        s.powerTrigger,
                        (v) => s.copyWith(powerTrigger: v),
                      ),
                      _toggle(
                        Icons.vibration_rounded,
                        'Shake trigger',
                        'Raise an SOS countdown by shaking the phone.',
                        s.shakeTrigger,
                        (v) => s.copyWith(shakeTrigger: v),
                      ),
                      _toggle(
                        Icons.mic_rounded,
                        'Voice trigger',
                        'While the app is listening: Shakti help / help me now.',
                        s.voiceTrigger,
                        (v) => s.copyWith(voiceTrigger: v),
                      ),
                      _link(
                        Icons.hearing_rounded,
                        'Danger listener',
                        'Optional. On-device cry and scream detection',
                        () => context.push(Routes.dangerListener),
                      ),
                    ],
                  ),
                  const SectionHeader('During an SOS'),
                  _Group(
                    children: [
                      _toggle(
                        Icons.campaign_rounded,
                        'Siren during SOS',
                        'Draw attention with sound.',
                        s.sirenOnSos,
                        (v) => s.copyWith(sirenOnSos: v),
                      ),
                      _toggle(
                        Icons.graphic_eq_rounded,
                        'Record evidence',
                        'Record up to 60 seconds; microphone permission required.',
                        s.recordAudio,
                        (v) => s.copyWith(recordAudio: v),
                      ),
                      _toggle(
                        Icons.visibility_off_rounded,
                        'Silent mode',
                        'Suppress siren and haptics during SOS.',
                        s.stealthMode,
                        (v) => s.copyWith(stealthMode: v),
                      ),
                      _toggle(
                        Icons.medical_information_outlined,
                        'Medical info in SOS SMS',
                        s.bloodGroup.trim().isEmpty && s.allergies.trim().isEmpty
                            ? 'Adds blood group and allergies from your Medical ID. Fill in Medical ID first.'
                            : 'Adds blood group and allergies. Left out if the SMS would be too long.',
                        s.medicalInSos,
                        (v) => s.copyWith(medicalInSos: v),
                      ),
                      _link(
                        Icons.timer_outlined,
                        'Countdown before SOS',
                        '${s.countdownSeconds} seconds to cancel',
                        _busy ? null : () => _pickCountdown(s),
                      ),
                    ],
                  ),
                  const SectionHeader('Cloud alerts'),
                  _Group(
                    children: [
                      _toggle(
                        Icons.cloud_outlined,
                        'Cloud alerts',
                        'Internet and configured backend required.',
                        s.cloudEnabled,
                        (v) => s.copyWith(cloudEnabled: v),
                      ),
                      _link(
                        Icons.send_rounded,
                        'Telegram group ID',
                        s.telegramChatId.isEmpty
                            ? 'Not configured'
                            : s.telegramChatId,
                        _busy
                            ? null
                            : () => _edit(
                                'Telegram group ID',
                                s.telegramChatId,
                                (v) => _save(s.copyWith(telegramChatId: v)),
                              ),
                      ),
                    ],
                  ),
                  const SectionHeader('Privacy and records'),
                  _Group(
                    children: [
                      _toggle(
                        Icons.fingerprint_rounded,
                        'Biometric unlock',
                        'Use your device biometrics when available.',
                        s.biometricUnlock,
                        (v) => s.copyWith(biometricUnlock: v),
                      ),
                      _link(
                        Icons.history_rounded,
                        'Incident history',
                        null,
                        () => context.push(Routes.history),
                      ),
                      _link(
                        Icons.lock_rounded,
                        'Evidence vault',
                        'Encrypted on this phone',
                        () => context.push(Routes.evidence),
                      ),
                      _toggle(
                        Icons.home_outlined,
                        'Show Safe Home',
                        'A private journal and safety plan. Off keeps it out of this list.',
                        s.showSafeHome,
                        (v) => s.copyWith(showSafeHome: v),
                      ),
                      if (s.showSafeHome)
                        _link(
                          Icons.shield_moon_outlined,
                          'Safe Home',
                          'Asks for your PIN every time',
                          () => context.push(Routes.safeHome),
                        ),
                    ],
                  ),
                  const SectionHeader('Messages from Shakti'),
                  const SmsVisibilityCard(),
                  const SizedBox(height: ShaktiSpace.xs),
                  _Group(
                    children: [
                      _toggle(
                        Icons.chat_bubble_outline_rounded,
                        'Neutral wording',
                        'Check-in, arrival and ride texts read like ordinary chat. SOS texts never change.',
                        s.neutralCircleSms,
                        (v) => s.copyWith(neutralCircleSms: v),
                      ),
                      if (s.neutralCircleSms)
                        _link(
                          Icons.short_text_rounded,
                          'Check-in text',
                          s.neutralCircleText,
                          _busy
                              ? null
                              : () => _edit(
                                  'Check-in text',
                                  s.neutralCircleText,
                                  (v) => _save(
                                    s.copyWith(
                                      neutralCircleText: v.isEmpty
                                          ? SafetySettings.defaultNeutralText
                                          : v,
                                    ),
                                  ),
                                ),
                        ),
                    ],
                  ),
                  const SectionHeader('About Shakti'),
                  _Group(
                    children: [
                      _link(
                        Icons.description_outlined,
                        'Licenses',
                        'Open-source software and bundled fonts',
                        () => showLicensePage(
                          context: context,
                          applicationName: 'Shakti',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ShaktiSpace.lg),
                  FilledButton.icon(
                    onPressed: () =>
                        ref.read(lockControllerProvider.notifier).lockNow(),
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Lock now'),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: ShaktiSpace.md,
                      horizontal: ShaktiSpace.xxs,
                    ),
                    child: Text(
                      'Carrier SMS needs cellular service, SMS permission and a suitable mobile plan. Delivery is not guaranteed.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }
}

/// Identity header: brand badge, the name used in SOS messages, and edit.
class _Profile extends StatelessWidget {
  const _Profile({required this.name, required this.onEdit});

  final String name;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShaktiCard(
      semanticLabel: 'Your name, ${name.isEmpty ? 'not set' : name}. Edit',
      onTap: onEdit,
      child: Row(
        children: [
          // Secret entry to Safe Home while it is hidden (documented inside
          // Safe Home). Safe Home still asks for the PIN.
          GestureDetector(
            key: const ValueKey('settings-mark'),
            behavior: HitTestBehavior.opaque,
            onLongPress: () => context.push(Routes.safeHome),
            child: const SizedBox(
              width: ShaktiSize.minTap + 4,
              height: ShaktiSize.minTap + 4,
              child: ShaktiMark(size: 52, badge: true),
            ),
          ),
          const SizedBox(width: ShaktiSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your name', style: t.bodySmall),
                Text(name.isEmpty ? 'Not set' : name, style: t.titleLarge),
                Text(
                  'Shown to your circle in SOS messages',
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
          Icon(Icons.edit_outlined, color: context.shakti.lilac),
        ],
      ),
    );
  }
}

/// One rounded surface per section, with hairline dividers between rows.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: const EdgeInsets.symmetric(vertical: ShaktiSpace.xxs),
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0)
              const Divider(
                indent: ShaktiSpace.md,
                endIndent: ShaktiSpace.md,
                height: 1,
              ),
            child,
          ],
        ],
      ),
    );
  }
}

class _TileIcon extends StatelessWidget {
  const _TileIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: context.shakti.accentContainer,
        borderRadius: BorderRadius.circular(ShaktiRadius.sm),
      ),
      child: Icon(icon, color: context.shakti.lilac, size: 20),
    );
  }
}

class _AppearanceChoices extends StatelessWidget {
  const _AppearanceChoices({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final AppearancePreference value;
  final bool enabled;
  final ValueChanged<AppearancePreference> onChanged;

  @override
  Widget build(BuildContext context) => RadioGroup<AppearancePreference>(
    groupValue: value,
    onChanged: (next) {
      if (enabled && next != null) onChanged(next);
    },
    child: _Group(
      children: [
        for (final (choice, label, icon) in const [
          (AppearancePreference.light, 'Light', Icons.light_mode_outlined),
          (AppearancePreference.dark, 'Dark', Icons.dark_mode_outlined),
          (
            AppearancePreference.system,
            'System',
            Icons.brightness_auto_outlined,
          ),
        ])
          RadioListTile<AppearancePreference>(
            key: ValueKey('appearance-${choice.name}'),
            value: choice,
            enabled: enabled,
            selected: choice == value,
            selectedTileColor: context.shakti.accentContainer,
            activeColor: context.shakti.accent,
            secondary: Icon(icon, color: context.shakti.accent),
            controlAffinity: ListTileControlAffinity.trailing,
            title: Text(label),
            subtitle: choice == AppearancePreference.system
                ? const Text('Follow your device setting')
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: ShaktiSpace.md,
              vertical: ShaktiSpace.xs,
            ),
          ),
      ],
    ),
  );
}
