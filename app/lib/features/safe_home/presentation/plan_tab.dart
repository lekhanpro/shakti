import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/entities/entities.dart';
import '../application/safe_home_content.dart';
import '../application/safe_home_controller.dart';

/// Owns its controller so it is disposed only after the dialog has closed.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.item, required this.initial});

  final PlanItem item;
  final String initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.item.title),
    content: TextField(
      key: ValueKey('plan-note-field-${widget.item.id}'),
      controller: _text,
      autofocus: true,
      maxLength: 300,
      maxLines: 3,
      minLines: 1,
      decoration: InputDecoration(labelText: widget.item.noteHint),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: () => Navigator.pop(context, _text.text), child: const Text('Save')),
    ],
  );
}

/// Offline safety-plan checklist. Ticks and answers are stored encrypted.
class PlanTab extends ConsumerWidget {
  const PlanTab({super.key});

  Future<void> _editNote(BuildContext context, WidgetRef ref, PlanItem item, String initial) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(item: item, initial: initial),
    );
    if (value != null) await ref.read(safetyPlanProvider.notifier).setNote(item.id, value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(safetyPlanProvider);
    return plan.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const EmptyState(icon: Icons.checklist_rounded, title: 'Could not open your plan'),
      data: (p) {
        final all = [for (final s in safetyPlanSections) ...s.items];
        final done = all.where((i) => p.isDone(i.id)).length;
        return ListView(
          padding: ShaktiSpace.screen.copyWith(top: ShaktiSpace.md, bottom: ShaktiSpace.lg),
          children: [
            Semantics(
              label: '$done of ${all.length} steps done',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$done of ${all.length} steps done', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: ShaktiSpace.xs),
                  LinearProgressIndicator(value: all.isEmpty ? 0 : done / all.length),
                ],
              ),
            ),
            for (final section in safetyPlanSections) ...[
              SectionHeader(section.title),
              GlassSurface(
                padding: const EdgeInsets.symmetric(vertical: ShaktiSpace.xxs),
                child: Column(
                  children: [
                    for (final item in section.items)
                      _PlanRow(item: item, plan: p, onEditNote: () => _editNote(context, ref, item, p.note(item.id))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: ShaktiSpace.md),
            const SmsVisibilityCard(),
          ],
        );
      },
    );
  }
}

class _PlanRow extends ConsumerWidget {
  const _PlanRow({required this.item, required this.plan, required this.onEditNote});

  final PlanItem item;
  final SafetyPlan plan;
  final VoidCallback onEditNote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final note = plan.note(item.id);
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckboxListTile(
            key: ValueKey('plan-item-${item.id}'),
            value: plan.isDone(item.id),
            onChanged: (v) => ref.read(safetyPlanProvider.notifier).toggle(item.id, v ?? false),
            title: Text(item.title),
            subtitle: Text(item.detail),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (item.noteHint != null)
            Padding(
              padding: const EdgeInsets.only(left: ShaktiSpace.xxl, right: ShaktiSpace.md, bottom: ShaktiSpace.xs),
              child: TextButton.icon(
                key: ValueKey('plan-note-${item.id}'),
                style: TextButton.styleFrom(minimumSize: const Size(ShaktiSize.minTap, ShaktiSize.minTap)),
                onPressed: onEditNote,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(
                  note.isEmpty ? 'Add: ${item.noteHint}' : note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The honest SMS sent-list warning, shared by Safe Home and Settings.
class SmsVisibilityCard extends StatelessWidget {
  const SmsVisibilityCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ShaktiCard(
      key: const ValueKey('sms-visibility-card'),
      semanticLabel: '$smsVisibilityTitle. $smsVisibilityText $smsNeutralText',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.sms_failed_outlined, color: context.shakti.warn),
          const SizedBox(width: ShaktiSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(smsVisibilityTitle, style: t.titleSmall),
                const SizedBox(height: ShaktiSpace.xxs),
                Text(smsVisibilityText, style: t.bodySmall),
                const SizedBox(height: ShaktiSpace.xxs),
                Text('$smsNeutralText Turn this on in Settings, under Messages from Shakti.', style: t.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
