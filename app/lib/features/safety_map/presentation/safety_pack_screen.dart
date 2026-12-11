import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/safety_pack_policy.dart';
import '../../../domain/entities/entities.dart';
import '../application/safety_pack_controller.dart';
import 'haven_style.dart';

/// Offline safety pack: save nearby police, hospitals, 24/7 pharmacies and
/// shelters for use without mobile data.
class SafetyPackScreen extends ConsumerWidget {
  const SafetyPackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final p = context.shakti;
    final s = ref.watch(safetyPackProvider);
    final ctrl = ref.read(safetyPackProvider.notifier);
    final now = ref.read(clockProvider).now();
    final pack = s.pack;
    final counts = SafetyPackPolicy.countByCategory(s.havens);

    ref.listen(safetyPackProvider.select((v) => v.message ?? v.error), (_, next) {
      if (next != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(next)));
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Offline safety pack')),
      body: SafeArea(
        child: ListView(
          padding: ShaktiSpace.screen.copyWith(bottom: ShaktiSpace.xl),
          children: [
            Text(
              'Save the police stations, hospitals, 24/7 pharmacies and shelters around you. '
              'The Map tab lists them, with distances, even with no mobile data.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: ShaktiSpace.md),
            ShaktiCard(
              key: const ValueKey('pack-status'),
              child: s.loading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pack == null ? 'No pack saved yet' : 'Pack saved', style: t.titleMedium),
                        const SizedBox(height: ShaktiSpace.xxs),
                        if (pack != null) ...[
                          Text(
                            [
                              if (pack.label.isNotEmpty) pack.label,
                              'Within ${SafetyPackPolicy.radiusLabel(pack.radiusM)}',
                              'Updated ${SafetyPackPolicy.ageLabel(pack.updatedAt, now)}',
                            ].join(' · '),
                            style: t.bodySmall,
                          ),
                          if (SafetyPackPolicy.isStale(pack, now)) ...[
                            const SizedBox(height: ShaktiSpace.xs),
                            const StatusPill.warn('Over a month old. Refresh when you have data.', wrap: true),
                          ],
                        ],
                        const SizedBox(height: ShaktiSpace.sm),
                        Text('${s.havens.length} places on this phone', style: t.bodyMedium),
                        const SizedBox(height: ShaktiSpace.xs),
                        Wrap(
                          spacing: ShaktiSpace.xs,
                          runSpacing: ShaktiSpace.xs,
                          children: [
                            for (final c in HavenCategory.values)
                              StatusPill(label: '${c.label}: ${counts[c]}', icon: c.icon, color: c.color(context)),
                          ],
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: ShaktiSpace.md),
            Semantics(header: true, child: Text('Area to save', style: t.titleSmall)),
            const SizedBox(height: ShaktiSpace.xs),
            Wrap(
              spacing: ShaktiSpace.xs,
              children: [
                for (final r in SafetyPackPolicy.radiusChoicesM)
                  ChoiceChip(
                    key: ValueKey('pack-radius-${r.round()}'),
                    label: Text(SafetyPackPolicy.radiusLabel(r)),
                    selected: s.radiusM == r,
                    onSelected: s.downloading ? null : (_) => ctrl.setRadius(r),
                  ),
              ],
            ),
            const SizedBox(height: ShaktiSpace.xs),
            Text(
              'Centred on where you are now. A larger area takes longer to download.',
              style: t.bodySmall?.copyWith(color: p.textMid),
            ),
            const SizedBox(height: ShaktiSpace.md),
            GlassButton(
              key: const ValueKey('pack-download'),
              label: pack == null ? 'Download pack' : 'Refresh pack',
              icon: Icons.download_for_offline_outlined,
              expand: true,
              busy: s.downloading,
              onPressed: s.downloading ? null : ctrl.download,
            ),
            const SizedBox(height: ShaktiSpace.md),
            Text(
              'Map tiles are not saved: the map background needs internet. Offline map tiles '
              'would need a hosted style URL, while Shakti uses a locally filtered style. '
              'Place data: OpenStreetMap contributors (ODbL).',
              style: t.bodySmall?.copyWith(color: p.textMid),
            ),
          ],
        ),
      ),
    );
  }
}
