import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/providers.dart';
import '../../../core/router/gate.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../home/application/home_providers.dart';

/// Blood groups offered in the editor. An empty stored value means unknown.
const medicalBloodGroups = [
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
  'Unknown',
];

/// Medical ID: what a responder needs if the user cannot speak. Editable
/// when unlocked; read-only from the lock screen, and only if opted in.
class MedicalIdScreen extends ConsumerStatefulWidget {
  const MedicalIdScreen({super.key});

  @override
  ConsumerState<MedicalIdScreen> createState() => _MedicalIdScreenState();
}

class _MedicalIdScreenState extends ConsumerState<MedicalIdScreen> {
  bool _editing = false;

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(
        ref.read(appGateProvider) == AppGate.locked ? Routes.lock : Routes.home,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(appGateProvider) == AppGate.locked;
    final settingsAsync = ref.watch(liveSettingsProvider);
    final editing = _editing && !locked;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _leave,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Medical ID'),
        actions: [
          if (!locked && !editing && settingsAsync.hasValue)
            TextButton(
              key: const ValueKey('medical-edit'),
              onPressed: () => setState(() => _editing = true),
              child: const Text('Edit'),
            ),
        ],
      ),
      body: ShaktiBackdrop(
        child: settingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => EmptyState(
            icon: Icons.medical_information_outlined,
            title: 'Could not load Medical ID',
            message: 'Your saved details could not be read.',
            action: OutlinedButton.icon(
              onPressed: () => ref.invalidate(liveSettingsProvider),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ),
          data: (s) {
            if (locked && (!s.medicalIdOnLock || s.stealthMode)) {
              return const _HiddenWhileLocked();
            }
            if (editing) {
              return _Editor(
                initial: s,
                onDone: () => setState(() => _editing = false),
              );
            }
            return _Card(settings: s, locked: locked);
          },
        ),
      ),
    );
  }
}

class _HiddenWhileLocked extends StatelessWidget {
  const _HiddenWhileLocked();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: ShaktiSpace.screen.copyWith(top: ShaktiSpace.xl),
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 40,
          color: context.shakti.textMid,
        ),
        const SizedBox(height: ShaktiSpace.md),
        Semantics(
          header: true,
          child: Text(
            'Medical ID is private',
            key: const ValueKey('medical-hidden'),
            style: t.titleLarge,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: ShaktiSpace.xs),
        Text(
          'The owner has not chosen to show it on the lock screen. '
          'In an emergency, call 112.',
          style: t.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: ShaktiSpace.lg),
        const _CallRow(number: '112', label: 'Emergency', name: '112'),
      ],
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({required this.settings, required this.locked});

  final SafetySettings settings;
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final contacts =
        (ref.watch(liveContactsProvider).value ?? const <EmergencyContact>[])
            .where((c) => c.isActive)
            .toList();
    final name = settings.userName.trim();
    final blood = settings.bloodGroup.trim();

    Widget field(String label, String value, {String empty = 'Not added'}) =>
        MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(bottom: ShaktiSpace.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: t.labelMedium?.copyWith(color: context.shakti.textMid),
                ),
                const SizedBox(height: 2),
                Text(
                  value.trim().isEmpty ? empty : value.trim(),
                  style: t.bodyLarge,
                ),
              ],
            ),
          ),
        );

    return ListView(
      padding: ShaktiSpace.screen.copyWith(
        top: ShaktiSpace.sm,
        bottom: ShaktiSpace.xl,
      ),
      children: [
        GlassSurface(
          key: const ValueKey('medical-card'),
          blur: true,
          clear: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.medical_information_rounded,
                    color: context.shakti.sosGlow,
                    size: 32,
                  ),
                  const SizedBox(width: ShaktiSpace.sm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        name.isEmpty ? 'Name not set' : name,
                        style: t.titleLarge,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: ShaktiSpace.md),
              field(
                'Blood group',
                blood.isEmpty ? 'Unknown' : blood,
              ),
              field('Allergies', settings.allergies),
              field('Medical notes', settings.medicalNotes),
            ],
          ),
        ),
        const SectionHeader('Emergency contacts'),
        if (contacts.isEmpty)
          Text('No active contacts.', style: t.bodyMedium)
        else
          for (final c in contacts) ...[
            _CallRow(number: c.phone, label: c.relationship, name: c.name),
            const SizedBox(height: ShaktiSpace.xs),
          ],
        const SectionHeader('Helpline'),
        const _CallRow(number: '112', label: 'Emergency', name: '112'),
        const SizedBox(height: ShaktiSpace.md),
        Text(
          locked
              ? 'Shown because the owner allowed it on the lock screen.'
              : settings.medicalIdOnLock
              ? 'Visible from the lock screen without your PIN.'
              : 'Only visible after unlocking. Edit to show it on the lock screen.',
          style: t.bodySmall,
        ),
      ],
    );
  }
}

class _CallRow extends StatelessWidget {
  const _CallRow({
    required this.number,
    required this.label,
    required this.name,
  });

  final String number;
  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    void call() => launchUrl(Uri(scheme: 'tel', path: number));
    return Semantics(
      button: true,
      label: 'Call $name, $label',
      onTap: call,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: ShaktiSize.minTap),
        child: GlassSurface(
          blur: true,
          clear: true,
          padding: const EdgeInsets.symmetric(
            horizontal: ShaktiSpace.md,
            vertical: ShaktiSpace.sm,
          ),
          onTap: call,
          child: Row(
            children: [
              Icon(Icons.call_rounded, color: context.shakti.accent),
              const SizedBox(width: ShaktiSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: t.titleSmall),
                    Text('$label · $number', style: t.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({required this.initial, required this.onDone});

  final SafetySettings initial;
  final VoidCallback onDone;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final _allergies = TextEditingController(text: widget.initial.allergies);
  late final _notes = TextEditingController(text: widget.initial.medicalNotes);
  late String _blood = medicalBloodGroups.contains(widget.initial.bloodGroup)
      ? widget.initial.bloodGroup
      : 'Unknown';
  late bool _onLock = widget.initial.medicalIdOnLock;
  bool _saving = false;

  @override
  void dispose() {
    _allergies.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final repo = ref.read(settingsRepositoryProvider);
      final current = await repo.load();
      await repo.save(
        current.copyWith(
          bloodGroup: _blood == 'Unknown' ? '' : _blood,
          allergies: _allergies.text.trim(),
          medicalNotes: _notes.text.trim(),
          medicalIdOnLock: _onLock,
        ),
      );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Medical ID saved')),
      );
      widget.onDone();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save Medical ID')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: ShaktiSpace.screen.copyWith(
        top: ShaktiSpace.sm,
        bottom: ShaktiSpace.xl,
      ),
      children: [
        DropdownButtonFormField<String>(
          key: const ValueKey('medical-blood'),
          initialValue: _blood,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Blood group'),
          items: [
            for (final g in medicalBloodGroups)
              DropdownMenuItem(value: g, child: Text(g)),
          ],
          onChanged: _saving
              ? null
              : (v) => setState(() => _blood = v ?? 'Unknown'),
        ),
        const SizedBox(height: ShaktiSpace.md),
        TextField(
          key: const ValueKey('medical-allergies'),
          controller: _allergies,
          maxLength: 120,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Allergies',
            hintText: 'For example penicillin, peanuts',
          ),
        ),
        const SizedBox(height: ShaktiSpace.xs),
        TextField(
          key: const ValueKey('medical-notes'),
          controller: _notes,
          maxLength: 300,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Medical notes',
            hintText: 'Conditions, medicines, devices',
          ),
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
              key: const ValueKey('medical-on-lock'),
              contentPadding: EdgeInsets.zero,
              value: _onLock,
              onChanged: _saving ? null : (v) => setState(() => _onLock = v),
              title: const Text('Show on lock screen for responders'),
              subtitle: Text(
                'Anyone holding your phone could then see this card and call '
                'your emergency contacts without your PIN. Hidden in stealth mode.',
                style: t.bodySmall,
              ),
            ),
          ),
        ),
        const SizedBox(height: ShaktiSpace.lg),
        FilledButton(
          key: const ValueKey('medical-save'),
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(ShaktiSize.minTap),
          ),
          child: const Text('Save'),
        ),
        const SizedBox(height: ShaktiSpace.xs),
        OutlinedButton(
          onPressed: _saving ? null : widget.onDone,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(ShaktiSize.minTap),
          ),
          child: const Text('Cancel'),
        ),
        const SizedBox(height: ShaktiSpace.md),
        Text(
          'Stored only on this phone. It is not sent anywhere.',
          style: t.bodySmall,
        ),
      ],
    );
  }
}
