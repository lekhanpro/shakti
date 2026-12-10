import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/entities/entities.dart';
import '../application/safe_home_controller.dart';
import 'journal_editor_screen.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// `12 Sep 2026, 20:05` in local time.
String formatWhen(DateTime d) {
  final l = d.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${l.day} ${_months[l.month - 1]} ${l.year}, ${two(l.hour)}:${two(l.minute)}';
}

class JournalTab extends ConsumerWidget {
  const JournalTab({super.key});

  Future<void> _open(BuildContext context, [JournalEntry? entry]) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => JournalEditorScreen(entry: entry)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journal = ref.watch(journalControllerProvider);
    return journal.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => EmptyState(
        icon: Icons.lock_outline_rounded,
        title: 'Could not open the journal',
        message: 'Your entries could not be read. Try again.',
        action: OutlinedButton.icon(
          onPressed: () => ref.invalidate(journalControllerProvider),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Try again'),
        ),
      ),
      data: (state) {
        final entries = state.entries;
        return ListView(
          padding: ShaktiSpace.screen.copyWith(top: ShaktiSpace.md, bottom: ShaktiSpace.lg),
          children: [
            _ChainStatus(state: state),
            const SizedBox(height: ShaktiSpace.sm),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('journal-new'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(ShaktiSize.minTap)),
                    onPressed: () => _open(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('New entry'),
                  ),
                ),
                const SizedBox(width: ShaktiSpace.xs),
                _JournalMenu(hasEntries: entries.isNotEmpty),
              ],
            ),
            const SectionHeader('Entries'),
            if (entries.isEmpty)
              const EmptyState(
                icon: Icons.edit_note_rounded,
                title: 'Nothing written yet',
                message: 'Write down what happened, when, and who saw it. Only you can open this.',
              )
            else
              for (final e in entries) ...[
                _EntryCard(entry: e, onTap: () => _open(context, e)),
                const SizedBox(height: ShaktiSpace.xs),
              ],
          ],
        );
      },
    );
  }
}

class _ChainStatus extends StatelessWidget {
  const _ChainStatus({required this.state});

  final JournalState state;

  @override
  Widget build(BuildContext context) {
    final r = state.report;
    return ShaktiCard(
      key: const ValueKey('journal-chain-status'),
      semanticLabel: r.isValid ? 'Integrity check passed. ${r.summary}' : 'Integrity check failed. ${r.summary}',
      child: Row(
        children: [
          Icon(
            r.isValid ? Icons.verified_user_outlined : Icons.gpp_bad_outlined,
            color: r.isValid ? context.shakti.safe : context.shakti.sosGlow,
          ),
          const SizedBox(width: ShaktiSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.isValid ? 'Records unchanged' : 'Records were changed',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(r.summary, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, required this.onTap});

  final JournalEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final edits = entry.revision - 1;
    final edited = edits == 0 ? '' : ' Edited ${edits == 1 ? 'once' : '$edits times'}.';
    return ShaktiCard(
      key: ValueKey('journal-entry-${entry.entryId}'),
      onTap: onTap,
      semanticLabel: '${entry.kind.label}, ${formatWhen(entry.occurredAt)}.$edited Open',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(entry.kind.label, style: t.titleSmall)),
              if (edits > 0) StatusPill.info('Edited', key: ValueKey('journal-edited-${entry.entryId}')),
            ],
          ),
          const SizedBox(height: ShaktiSpace.xxs),
          Text(formatWhen(entry.occurredAt), style: t.bodySmall),
          const SizedBox(height: ShaktiSpace.xs),
          Text(entry.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: t.bodyMedium),
          if (entry.evidenceIds.isNotEmpty) ...[
            const SizedBox(height: ShaktiSpace.xs),
            Text(
              '${entry.evidenceIds.length} recording${entry.evidenceIds.length == 1 ? '' : 's'} attached',
              style: t.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

enum _MenuAction { export, erase }

class _JournalMenu extends ConsumerWidget {
  const _JournalMenu({required this.hasEntries});

  final bool hasEntries;

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Before you export'),
        content: const Text(
          'The PDF is not encrypted. Anyone who gets the file can read every entry.\n\n'
          'The app you share it with may keep its own copy, for example in a chat or in Downloads.\n\n'
          'Share it only with someone you trust, such as a Protection Officer, lawyer or support worker. '
          'It is a personal record, not an official complaint.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            key: const ValueKey('journal-export-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create PDF'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final result = await ref.read(journalControllerProvider.notifier).exportPdf();
    if (!context.mounted) return;
    if (result case Err(:final message)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _erase(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Erase Safe Home?'),
        content: const Text(
          'This deletes every journal entry and your safety plan from this phone, and destroys the key '
          'that protects them. It cannot be undone. Recordings in the evidence vault are not deleted.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            key: const ValueKey('journal-erase-confirm'),
            style: FilledButton.styleFrom(backgroundColor: context.shakti.sosDeep),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Erase'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(journalControllerProvider.notifier).eraseAll();
      ref.invalidate(safetyPlanProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<_MenuAction>(
    key: const ValueKey('journal-menu'),
    tooltip: 'More options',
    icon: const Icon(Icons.more_vert_rounded),
    onSelected: (a) => switch (a) {
      _MenuAction.export => _export(context, ref),
      _MenuAction.erase => _erase(context, ref),
    },
    itemBuilder: (_) => [
      PopupMenuItem(
        value: _MenuAction.export,
        enabled: hasEntries,
        child: const ListTile(leading: Icon(Icons.picture_as_pdf_outlined), title: Text('Export PDF')),
      ),
      const PopupMenuItem(
        value: _MenuAction.erase,
        child: ListTile(leading: Icon(Icons.delete_forever_outlined), title: Text('Erase Safe Home')),
      ),
    ],
  );
}
