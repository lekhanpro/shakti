import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/check_in_planner.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/services.dart' show ReminderPrecision;
import '../../escort/presentation/pin_check_sheet.dart';
import '../../lock/application/pin_verifier.dart';
import '../application/check_in_controller.dart';

/// Asks for the PIN to answer the open "Are you safe?". The duress PIN is
/// accepted like the real one (and raises a silent SOS).
Future<bool> confirmCheckIn(BuildContext context, WidgetRef ref) {
  final ctrl = ref.read(checkInControllerProvider.notifier);
  return showPinCheckSheet(
    context,
    title: 'Are you safe?',
    message: 'Enter your PIN to confirm. Your circle is not messaged.',
    submitLabel: "I'm safe",
    verify: (pin) async => await ctrl.confirm(pin) != PinVerdict.wrong,
  );
}

String _time(BuildContext context, int hour, int minute) =>
    MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour: hour, minute: minute));

/// "Check on me": scheduled check-ins with a PIN confirm and SOS fallback.
class CheckInScreen extends ConsumerWidget {
  const CheckInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final p = context.shakti;
    final s = ref.watch(checkInControllerProvider);
    final ctrl = ref.read(checkInControllerProvider.notifier);
    // Opening the screen also starts the controller if startup has not yet.
    if (!s.loaded) Future.microtask(ctrl.start);
    final awaiting = s.awaiting;
    final deadline = s.deadline;

    return Scaffold(
      appBar: AppBar(title: const Text('Check on me')),
      body: SafeArea(
        child: ListView(
          padding: ShaktiSpace.screen.copyWith(bottom: ShaktiSpace.xl),
          children: [
            if (awaiting != null && deadline != null) ...[
              ShaktiCard(
                key: const ValueKey('check-in-awaiting'),
                borderColor: p.sos.withValues(alpha: 0.6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(header: true, child: Text('Are you safe?', style: t.titleLarge)),
                    const SizedBox(height: ShaktiSpace.xs),
                    Text(
                      'Confirm by ${_time(context, deadline.hour, deadline.minute)} or your SOS countdown starts.',
                      style: t.bodyMedium,
                    ),
                    const SizedBox(height: ShaktiSpace.sm),
                    GlassButton(
                      key: const ValueKey('check-in-confirm'),
                      label: "I'm safe",
                      icon: Icons.verified_user_outlined,
                      tone: GlassTone.safe,
                      expand: true,
                      onPressed: () => confirmCheckIn(context, ref),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ShaktiSpace.md),
            ],
            Text(
              'Pick a time. Shakti then asks "Are you safe?". Confirm with your PIN. '
              'If you do not confirm before the grace time ends, the normal SOS countdown starts, '
              'and you can still cancel it.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: ShaktiSpace.xs),
            Text(
              'The reminder shows even when Shakti is closed. The SOS itself can only start while '
              'Shakti is running in the background, or when you reopen it within 30 minutes.',
              style: t.bodySmall?.copyWith(color: p.textMid),
            ),
            if (s.precision == ReminderPrecision.inexact) ...[
              const SizedBox(height: ShaktiSpace.sm),
              const StatusPill.warn('Reminders may be a few minutes late on this phone', wrap: true),
            ],
            if (s.precision == ReminderPrecision.off) ...[
              const SizedBox(height: ShaktiSpace.sm),
              const StatusPill.warn('Notifications are off for Shakti, so reminders will not show', wrap: true),
            ],
            const SizedBox(height: ShaktiSpace.md),
            if (s.loaded && s.schedules.isEmpty)
              const EmptyState(
                icon: Icons.alarm_on_outlined,
                title: 'No check-ins yet',
                message: 'Add one for a late walk home or a daily time you want someone to know you are fine.',
              ),
            for (final sch in s.schedules) ...[
              _ScheduleTile(schedule: sch),
              const SizedBox(height: ShaktiSpace.xs),
            ],
            const SizedBox(height: ShaktiSpace.md),
            GlassButton(
              key: const ValueKey('check-in-add'),
              label: 'Add a check-in',
              icon: Icons.add_alarm_rounded,
              expand: true,
              onPressed: () => _add(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final draft = await showModalBottomSheet<_Draft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AddSheet(),
    );
    if (draft == null) return;
    await ref
        .read(checkInControllerProvider.notifier)
        .add(
          hour: draft.time.hour,
          minute: draft.time.minute,
          daily: draft.daily,
          graceMinutes: draft.grace,
          label: draft.label,
        );
  }
}

class _ScheduleTile extends ConsumerWidget {
  const _ScheduleTile({required this.schedule});

  final CheckInSchedule schedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final s = schedule;
    final ctrl = ref.read(checkInControllerProvider.notifier);
    final time = _time(context, s.hour, s.minute);
    final when = s.daily ? 'Every day' : 'Once';
    final outcome = s.lastOutcome;
    return ShaktiCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(time, style: t.titleLarge),
                Text(
                  [when, '${s.graceMinutes} min to confirm', if (s.label.isNotEmpty) s.label].join(' · '),
                  style: t.bodySmall,
                ),
                if (outcome != null) Text('Last: ${outcome.label}', style: t.bodySmall),
              ],
            ),
          ),
          Semantics(
            label: 'Check-in at $time ${s.enabled ? 'on' : 'off'}',
            child: Switch(value: s.enabled, onChanged: (v) => ctrl.setEnabled(s.id, v)),
          ),
          IconButton(
            tooltip: 'Delete check-in at $time',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => ctrl.remove(s.id),
          ),
        ],
      ),
    );
  }
}

class _Draft {
  const _Draft(this.time, this.daily, this.grace, this.label);
  final TimeOfDay time;
  final bool daily;
  final int grace;
  final String label;
}

class _AddSheet extends StatefulWidget {
  const _AddSheet();

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  late TimeOfDay _time = TimeOfDay.fromDateTime(DateTime.now().add(const Duration(minutes: 30)));
  bool _daily = false;
  int _grace = CheckInSchedule.defaultGraceMinutes;
  final _label = TextEditingController();

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null && mounted) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: ShaktiSpace.screen.copyWith(
          bottom: ShaktiSpace.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text('New check-in', style: t.titleLarge)),
            const SizedBox(height: ShaktiSpace.md),
            OutlinedButton.icon(
              key: const ValueKey('check-in-time'),
              onPressed: _pickTime,
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(ShaktiSize.minTap)),
              icon: const Icon(Icons.schedule_rounded),
              label: Text('Time: ${_time.format(context)}'),
            ),
            SwitchListTile(
              value: _daily,
              onChanged: (v) => setState(() => _daily = v),
              title: const Text('Repeat every day'),
              subtitle: Text(
                _daily ? 'Asks at this time every day' : 'Asks once, at the next ${_time.format(context)}',
              ),
            ),
            const SizedBox(height: ShaktiSpace.xs),
            Text('Time to confirm before the SOS countdown', style: t.titleSmall),
            const SizedBox(height: ShaktiSpace.xs),
            Wrap(
              spacing: ShaktiSpace.xs,
              children: [
                for (final g in CheckInSchedule.graceChoices)
                  ChoiceChip(
                    label: Text('$g min'),
                    selected: _grace == g,
                    onSelected: (_) => setState(() => _grace = g),
                  ),
              ],
            ),
            const SizedBox(height: ShaktiSpace.sm),
            TextField(
              controller: _label,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'Note (optional)', hintText: 'Walking back from class'),
            ),
            const SizedBox(height: ShaktiSpace.sm),
            GlassButton(
              key: const ValueKey('check-in-save'),
              label: 'Save check-in',
              icon: Icons.check_rounded,
              expand: true,
              onPressed: () => Navigator.of(context).pop(_Draft(_time, _daily, _grace, _label.text)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Short summary for Home and Settings, e.g. "Next at 22:30".
String checkInSummary(CheckInState s, DateTime now) {
  if (s.awaiting != null) return 'Waiting for your PIN';
  DateTime? next;
  for (final sch in s.schedules) {
    final st = CheckInPlanner.status(sch, now);
    if (st.phase == CheckInPhase.upcoming && (next == null || st.due!.isBefore(next))) next = st.due;
  }
  return next == null ? 'None scheduled' : 'Next at ${CheckInPlanner.hhmm(next.hour, next.minute)}';
}
