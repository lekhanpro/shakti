import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../application/guide_content.dart';

/// Offline, searchable safety guides as expandable glass cards.
class GuidesScreen extends StatefulWidget {
  const GuidesScreen({super.key});

  @override
  State<GuidesScreen> createState() => _GuidesScreenState();
}

class _GuidesScreenState extends State<GuidesScreen> {
  final _search = TextEditingController();
  final Set<String> _open = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final query = _search.text;
    final visible = safetyGuides.where((g) => g.matches(query)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Safety guides')),
      body: ShaktiBackdrop(
        child: ListView(
          padding: ShaktiSpace.screen.copyWith(
            top: ShaktiSpace.sm,
            bottom: ShaktiSpace.xl,
          ),
          children: [
            TextField(
              key: const ValueKey('guides-search'),
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Search guides',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () => setState(_search.clear),
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: ShaktiSpace.md),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: ShaktiSpace.lg),
                child: Text(
                  'No guide matches "$query".',
                  key: const ValueKey('guides-empty'),
                  textAlign: TextAlign.center,
                  style: t.bodyMedium,
                ),
              ),
            for (final g in visible) ...[
              _GuideCard(
                guide: g,
                expanded: _open.contains(g.id) || query.trim().isNotEmpty,
                onToggle: () => setState(() {
                  if (!_open.remove(g.id)) _open.add(g.id);
                }),
              ),
              const SizedBox(height: ShaktiSpace.sm),
            ],
            const SizedBox(height: ShaktiSpace.sm),
            Text(
              guidesDisclaimer,
              key: const ValueKey('guides-disclaimer'),
              style: t.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.guide,
    required this.expanded,
    required this.onToggle,
  });

  final SafetyGuide guide;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final reduced = ShaktiMotion.reduced(context);
    return GlassSurface(
      blur: true,
      clear: true,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            label: guide.title,
            hint: expanded ? 'Collapse' : 'Expand',
            onTap: onToggle,
            excludeSemantics: true,
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(ShaktiRadius.card),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: ShaktiSize.minTap),
                child: Padding(
                  padding: const EdgeInsets.all(ShaktiSpace.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(guide.title, style: t.titleMedium),
                            const SizedBox(height: ShaktiSpace.xxs),
                            Text(
                              guide.summary,
                              style: t.bodySmall?.copyWith(
                                color: context.shakti.textMid,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: ShaktiSpace.xs),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: reduced ? Duration.zero : ShaktiMotion.fast,
                        child: Icon(
                          Icons.expand_more_rounded,
                          color: context.shakti.textMid,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _Reveal(
            reduced: reduced,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ShaktiSpace.md,
                      0,
                      ShaktiSpace.md,
                      ShaktiSpace.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final tip in guide.tips)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: ShaktiSpace.xs,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Icon(
                                    Icons.circle,
                                    size: 6,
                                    color: context.shakti.accent,
                                  ),
                                ),
                                const SizedBox(width: ShaktiSpace.sm),
                                Expanded(
                                  child: Text(tip, style: t.bodyMedium),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Animates the tips open; with reduced motion it switches instantly.
/// (AnimatedSize with a zero duration re-dirties itself during layout.)
class _Reveal extends StatelessWidget {
  const _Reveal({required this.reduced, required this.child});
  final bool reduced;
  final Widget child;

  @override
  Widget build(BuildContext context) => reduced
      ? child
      : AnimatedSize(
          duration: ShaktiMotion.base,
          curve: ShaktiMotion.curve,
          alignment: Alignment.topCenter,
          child: child,
        );
}
