import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/entities/entities.dart';
import '../application/safe_home_controller.dart';
import 'journal_tab.dart';
import 'safe_home_screen.dart';

/// Writes a new entry, or the next version of an existing one. Saving never
/// overwrites: an edit is stored as a new record and earlier versions stay.
class JournalEditorScreen extends ConsumerStatefulWidget {
  const JournalEditorScreen({this.entry, super.key});

  /// The current version when editing; null for a new entry.
  final JournalEntry? entry;

  @override
  ConsumerState<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends ConsumerState<JournalEditorScreen> {
  late final _description = TextEditingController(text: widget.entry?.description ?? '');
  late final _injuries = TextEditingController(text: widget.entry?.injuries ?? '');
  late final _witnesses = TextEditingController(text: widget.entry?.witnesses ?? '');
  late DateTime _occurredAt = widget.entry?.occurredAt.toLocal() ?? ref.read(clockProvider).now();
  late IncidentKind _kind = widget.entry?.kind ?? IncidentKind.verbal;
  late final Set<String> _evidence = {...?widget.entry?.evidenceIds};
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    _injuries.dispose();
    _witnesses.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: ref.read(clockProvider).now(),
    );
    if (d != null && mounted) {
      setState(() => _occurredAt = DateTime(d.year, d.month, d.day, _occurredAt.hour, _occurredAt.minute));
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_occurredAt));
    if (t != null && mounted) {
      setState(() => _occurredAt = DateTime(_occurredAt.year, _occurredAt.month, _occurredAt.day, t.hour, t.minute));
    }
  }

  Future<void> _save() async {
    if (_description.text.trim().isEmpty) {
      setState(() => _error = 'Write a few words about what happened.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final base = widget.entry;
    final evidence = _evidence.toList()..sort();
    final entry = base == null
        ? JournalEntry(
            entryId: const Uuid().v4(),
            occurredAt: _occurredAt,
            kind: _kind,
            description: _description.text.trim(),
            injuries: _injuries.text.trim(),
            witnesses: _witnesses.text.trim(),
            evidenceIds: evidence,
          )
        : base.revise(
            occurredAt: _occurredAt,
            kind: _kind,
            description: _description.text.trim(),
            injuries: _injuries.text.trim(),
            witnesses: _witnesses.text.trim(),
            evidenceIds: evidence,
          );
    final ok = await ref.read(journalControllerProvider.notifier).save(entry);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _error = 'Could not save. Nothing was changed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final editing = widget.entry != null;
    final history = editing
        ? ref.watch(journalControllerProvider).value?.history(widget.entry!.entryId) ?? const []
        : const <JournalRecord>[];
    final evidence = ref.watch(attachableEvidenceProvider);
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit entry' : 'New entry'), actions: const [QuickExitButton()]),
      body: ShaktiBackdrop(
        child: ListView(
          padding: ShaktiSpace.screen.copyWith(top: ShaktiSpace.md, bottom: ShaktiSpace.xl),
          children: [
            if (editing)
              Padding(
                padding: const EdgeInsets.only(bottom: ShaktiSpace.sm),
                child: Text(
                  'Saving adds a new version. Earlier versions are kept and stay in the record.',
                  style: t.bodySmall,
                ),
              ),
            const SectionHeader('When did it happen?'),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('editor-date'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(ShaktiSize.minTap)),
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(formatWhen(_occurredAt).split(',').first),
                  ),
                ),
                const SizedBox(width: ShaktiSpace.xs),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('editor-time'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(ShaktiSize.minTap)),
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule_rounded),
                    label: Text(formatWhen(_occurredAt).split(', ').last),
                  ),
                ),
              ],
            ),
            const SectionHeader('What kind of incident?'),
            Wrap(
              spacing: ShaktiSpace.xs,
              runSpacing: ShaktiSpace.xs,
              children: [
                for (final k in IncidentKind.values)
                  ChoiceChip(
                    key: ValueKey('editor-kind-${k.name}'),
                    label: Text(k.label),
                    selected: _kind == k,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SectionHeader('What happened'),
            TextField(
              key: const ValueKey('editor-description'),
              controller: _description,
              minLines: 4,
              maxLines: 12,
              maxLength: 5000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'What happened',
                hintText: 'What was said or done, where, and how it ended',
                errorText: _error,
              ),
            ),
            const SizedBox(height: ShaktiSpace.sm),
            TextField(
              key: const ValueKey('editor-injuries'),
              controller: _injuries,
              maxLines: 4,
              minLines: 1,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Injuries (optional)',
                hintText: 'Any injury, pain, or medical visit',
              ),
            ),
            const SizedBox(height: ShaktiSpace.sm),
            TextField(
              key: const ValueKey('editor-witnesses'),
              controller: _witnesses,
              maxLines: 3,
              minLines: 1,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Witnesses (optional)', hintText: 'Who saw or heard it'),
            ),
            const SectionHeader('Recordings from the evidence vault'),
            evidence.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Text('Recordings could not be listed.', style: t.bodySmall),
              data: (items) => items.isEmpty
                  ? Text('No recordings in the evidence vault.', style: t.bodySmall)
                  : Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: [
                          for (final item in items)
                            CheckboxListTile(
                              key: ValueKey('editor-evidence-${evidenceIdOf(item)}'),
                              contentPadding: EdgeInsets.zero,
                              value: _evidence.contains(evidenceIdOf(item)),
                              title: Text('Recording, ${formatWhen(item.createdAt)}'),
                              onChanged: (v) => setState(() {
                                final id = evidenceIdOf(item);
                                v == true ? _evidence.add(id) : _evidence.remove(id);
                              }),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: ShaktiSpace.lg),
            FilledButton.icon(
              key: const ValueKey('editor-save'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(ShaktiSize.minTap)),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.lock_outline_rounded),
              label: Text(editing ? 'Save new version' : 'Save entry'),
            ),
            if (history.length > 1) ...[
              const SectionHeader('Earlier versions'),
              for (final r in history.reversed.skip(1))
                Padding(
                  padding: const EdgeInsets.only(bottom: ShaktiSpace.xs),
                  child: Text(
                    'Version ${r.entry?.revision ?? '?'}, written ${r.createdAt.isEmpty ? 'unknown' : formatWhen(DateTime.parse(r.createdAt))}: '
                    '${r.entry?.description ?? 'could not be read'}',
                    style: t.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
