import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../application/safe_home_content.dart';
import 'plan_tab.dart';

/// Offline rights guidance plus how Safe Home stays discreet.
class HelpTab extends StatelessWidget {
  const HelpTab({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: ShaktiSpace.screen.copyWith(top: ShaktiSpace.md, bottom: ShaktiSpace.lg),
      children: [
        Text(rightsDisclaimer, key: const ValueKey('rights-disclaimer'), style: t.bodySmall),
        const SectionHeader('Your rights'),
        for (final topic in rightsTopics) ...[
          GlassSurface(
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              key: ValueKey('rights-${topic.title}'),
              title: Text(topic.title, style: t.titleSmall),
              childrenPadding: const EdgeInsets.fromLTRB(ShaktiSpace.md, 0, ShaktiSpace.md, ShaktiSpace.md),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final point in topic.points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: ShaktiSpace.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(child: Text('•  ', style: t.bodyMedium)),
                        Expanded(child: Text(point, style: t.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: ShaktiSpace.xs),
        ],
        const SectionHeader('Keeping Safe Home private'),
        ShaktiCard(
          key: const ValueKey('safe-home-discretion'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(safeHomeSecretEntry, style: t.bodyMedium),
              const SizedBox(height: ShaktiSpace.xs),
              Text(safeHomeDuressNote, style: t.bodyMedium),
              const SizedBox(height: ShaktiSpace.xs),
              Text(
                'Exit opens a plain notes screen straight away. To leave the notes screen, hold its title '
                'for 3 seconds; Shakti then asks for your PIN.',
                style: t.bodyMedium,
              ),
              const SizedBox(height: ShaktiSpace.xs),
              Text(
                'Safe Home is hidden from screenshots and the recent-apps preview, and locks again when you leave the app. '
                'Shakti still appears in the recent-apps list.',
                style: t.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: ShaktiSpace.sm),
        const SmsVisibilityCard(),
      ],
    );
  }
}
