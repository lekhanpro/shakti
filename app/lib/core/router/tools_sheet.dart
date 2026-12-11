import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/trip/presentation/check_in_sheet.dart';
import '../theme/tokens.dart';
import '../widgets/glass_icon.dart';
import 'routes.dart';

/// One entry of the Tools menu.
typedef ShaktiTool = ({
  IconData icon,
  String label,
  String hint,
  String? route,
});

/// The safety tools that are not tabs. Walk with me (Escort) leads: it was a
/// tab before and is the tool people reach for most. A null route opens the
/// "I'm safe" check-in sheet instead of a screen.
const shaktiTools = <ShaktiTool>[
  (
    icon: Icons.directions_walk_rounded,
    label: 'Walk with me',
    hint: 'A check-in timer home',
    route: Routes.escort,
  ),
  (
    icon: Icons.local_taxi_outlined,
    label: 'Ride safe',
    hint: 'Send the plate first',
    route: Routes.ride,
  ),
  (
    icon: Icons.verified_user_outlined,
    label: "I'm safe",
    hint: 'One-tap check-in',
    route: null,
  ),
  (
    icon: Icons.alarm_on_outlined,
    label: 'Check on me',
    hint: 'Asks "Are you safe?" at a time',
    route: Routes.checkIns,
  ),
  (
    icon: Icons.person_pin_circle_outlined,
    label: 'Where are you?',
    hint: 'Reply with your location',
    route: Routes.whereAreYou,
  ),
  (
    icon: Icons.download_for_offline_outlined,
    label: 'Offline pack',
    hint: 'Safe places without data',
    route: Routes.safetyPack,
  ),
  (
    icon: Icons.phone_callback_outlined,
    label: 'Fake call',
    hint: 'A reason to leave',
    route: Routes.fakeCall,
  ),
  (
    icon: Icons.campaign_outlined,
    label: 'Siren',
    hint: 'Loud alarm and flash',
    route: Routes.siren,
  ),
  (
    icon: Icons.medical_information_outlined,
    label: 'Medical ID',
    hint: 'For responders',
    route: Routes.medicalId,
  ),
  (
    icon: Icons.menu_book_outlined,
    label: 'Safety guides',
    hint: 'Works offline',
    route: Routes.guides,
  ),
  (
    icon: Icons.folder_special_outlined,
    label: 'Evidence vault',
    hint: 'Recordings and photos',
    route: Routes.evidence,
  ),
];

/// Opens the Tools menu over the dock. The routes are pushed with the
/// router captured here, after the sheet has closed, so its own context is
/// never used once it is gone.
Future<void> showToolsSheet(BuildContext context) async {
  final router = GoRouter.of(context);
  final tool = await showModalBottomSheet<ShaktiTool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const ToolsSheet(),
  );
  if (tool == null || !context.mounted) return;
  final route = tool.route;
  if (route == null) {
    await showCheckInSheet(context);
  } else {
    router.push(route);
  }
}

/// The Tools menu: a two-column grid of glass icon tiles.
class ToolsSheet extends StatelessWidget {
  const ToolsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          ShaktiSpace.lg,
          0,
          ShaktiSpace.lg,
          ShaktiSpace.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text('Tools', style: t.titleLarge)),
            const SizedBox(height: ShaktiSpace.xxs),
            Text(
              'Everything that is not a tab, one tap away.',
              style: t.bodySmall,
            ),
            const SizedBox(height: ShaktiSpace.md),
            LayoutBuilder(
              builder: (context, box) {
                final columns =
                    box.maxWidth >= 300 &&
                        MediaQuery.textScalerOf(context).scale(14) <= 20
                    ? 2
                    : 1;
                final width =
                    (box.maxWidth - (columns - 1) * ShaktiSpace.sm) / columns;
                return Wrap(
                  spacing: ShaktiSpace.sm,
                  runSpacing: ShaktiSpace.sm,
                  children: [
                    for (final tool in shaktiTools)
                      SizedBox(
                        width: width,
                        child: _ToolTile(tool: tool),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.tool});

  final ShaktiTool tool;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.shakti;
    void open() => Navigator.of(context).pop(tool);
    return Semantics(
      button: true,
      label: tool.label,
      hint: tool.hint,
      onTap: open,
      excludeSemantics: true,
      child: Material(
        color: p.surfaceHigh.withValues(alpha: p.isDark ? .55 : .7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShaktiRadius.md),
          side: BorderSide(color: p.outline.withValues(alpha: .6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('tool-${tool.label}'),
          onTap: open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.all(ShaktiSpace.sm),
              child: Row(
                children: [
                  GlassIcon(tool.icon, size: 40),
                  const SizedBox(width: ShaktiSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(tool.label, style: t.titleSmall),
                        Text(
                          tool.hint,
                          style: t.bodySmall?.copyWith(color: p.textMid),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
