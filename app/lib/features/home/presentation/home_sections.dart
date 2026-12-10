import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/proximity.dart';
import '../../../domain/entities/entities.dart';
import '../../escort/application/escort_controller.dart';
import '../../onboarding/application/permission_gateway.dart';
import '../../panic/application/trigger_hub.dart';
import '../application/home_status.dart';

/// One readiness item: what SOS depends on, and how to fix it in place.
typedef ReadinessCheck = ({String label, String fix, bool ok, VoidCallback onFix});

/// Builds the checks that decide whether an SOS would actually reach anyone.
List<ReadinessCheck> readinessChecks(BuildContext context, WidgetRef ref, int activeContacts) {
  final perms = ref.watch(homePermissionsProvider).value;
  Future<void> request(AppPermission p) async {
    final gw = ref.read(permissionGatewayProvider);
    final outcome = await gw.request(p);
    if (outcome == PermissionOutcome.permanentlyDenied) await gw.openSettings();
    ref.invalidate(homePermissionsProvider);
  }

  return [
    (
      label: activeContacts == 0 ? 'No trusted contact' : '$activeContacts trusted ${activeContacts == 1 ? 'contact' : 'contacts'}',
      fix: 'Add',
      ok: activeContacts > 0,
      onFix: () => context.push(Routes.contacts),
    ),
    if (perms != null) ...[
      (
        label: perms.sms ? 'SMS alerts allowed' : 'SMS permission needed',
        fix: 'Allow',
        ok: perms.sms,
        onFix: () => request(AppPermission.sms),
      ),
      (
        label: perms.location ? 'Location allowed' : 'Location permission needed',
        fix: 'Allow',
        ok: perms.location,
        onFix: () => request(AppPermission.location),
      ),
    ],
  ];
}

/// Battery, network and armed triggers in one quiet row.
class HomeStatusStrip extends ConsumerWidget {
  const HomeStatusStrip({required this.settings, super.key});
  final SafetySettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final battery = ref.watch(homeBatteryProvider).value;
    final online = ref.watch(homeOnlineProvider).value;
    final hub = ref.watch(triggerHubProvider);
    final triggers = [
      if (settings.powerTrigger) 'Power ×3',
      if (settings.shakeTrigger && hub.shake) 'Shake',
      if (settings.voiceTrigger && hub.voice) 'Voice',
    ];
    final items = [
      (
        Icons.battery_std_rounded,
        battery == null ? 'Battery' : '$battery%',
        battery != null && battery <= 15 ? context.shakti.warn : context.shakti.textMid,
      ),
      (
        online == false ? Icons.cloud_off_rounded : Icons.cloud_done_outlined,
        online == false ? 'Offline · SMS still works' : 'Online',
        online == false ? context.shakti.warn : context.shakti.textMid,
      ),
      (
        Icons.bolt_rounded,
        triggers.isEmpty ? 'Tap only' : triggers.join(' · '),
        context.shakti.textMid,
      ),
    ];
    final t = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: ShaktiSpace.xs,
      runSpacing: ShaktiSpace.xs,
      children: [
        for (final (icon, label, color) in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: ShaktiSpace.sm, vertical: 6),
            decoration: BoxDecoration(
              color: context.shakti.surface,
              borderRadius: BorderRadius.circular(ShaktiRadius.pill),
              border: Border.all(color: context.shakti.outline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Flexible(child: Text(label, style: t.labelMedium?.copyWith(color: color))),
              ],
            ),
          ),
      ],
    );
  }
}

/// Only shown while something needs fixing; otherwise the status pill says
/// "Ready" and this disappears.
class HomeReadinessCard extends StatelessWidget {
  const HomeReadinessCard({required this.checks, super.key});
  final List<ReadinessCheck> checks;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final open = checks.where((c) => !c.ok).toList();
    return ShaktiCard(
      key: const ValueKey('no-contacts-warning'),
      color: context.shakti.warningContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            open.length == 1 ? 'One thing before SOS can reach anyone' : '${open.length} things before SOS can reach anyone',
            style: t.titleMedium,
          ),
          const SizedBox(height: ShaktiSpace.xs),
          for (final c in checks)
            Padding(
              padding: const EdgeInsets.only(top: ShaktiSpace.xxs),
              child: Row(
                children: [
                  Icon(
                    c.ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                    size: 22,
                    color: c.ok ? context.shakti.safe : context.shakti.warn,
                  ),
                  const SizedBox(width: ShaktiSpace.sm),
                  Expanded(child: Text(c.label, style: t.bodyMedium?.copyWith(color: context.shakti.textHi))),
                  if (!c.ok)
                    FilledButton.tonal(
                      onPressed: c.onFix,
                      // Compact visual size; the padded tap target stays 48 dp.
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(64, 36),
                        padding: const EdgeInsets.symmetric(horizontal: ShaktiSpace.md),
                        tapTargetSize: MaterialTapTargetSize.padded,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ShaktiRadius.pill)),
                      ),
                      child: Text(c.fix),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A running walk takes over this slot with its live countdown; otherwise it
/// offers to start one.
class HomeSessionCard extends ConsumerWidget {
  const HomeSessionCard({super.key});

  static String _clock(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final escort = ref.watch(escortControllerProvider);
    final t = Theme.of(context).textTheme;
    if (!escort.running) return const SizedBox.shrink();
    final where = escort.destination?.name;
    return ShaktiCard(
      semanticLabel: 'Walk with me running, ${_clock(escort.remaining)} left. Open',
      onTap: () => context.push(Routes.escort),
      color: context.shakti.accentContainer,
      child: Row(
        children: [
          SizedBox.square(
            dimension: 52,
            child: CircularProgressIndicator(
              value: 1 - escort.progress,
              strokeWidth: 5,
              color: context.shakti.accent,
              backgroundColor: context.shakti.outline,
            ),
          ),
          const SizedBox(width: ShaktiSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(where == null ? 'Walk with me is on' : 'Walking to $where', style: t.titleMedium),
                const SizedBox(height: 2),
                Text('${_clock(escort.remaining)} left · check in with your PIN', style: t.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: context.shakti.textLo),
        ],
      ),
    );
  }
}

/// Nearest place to go right now, from the offline cache.
class HomeNearestHaven extends ConsumerWidget {
  const HomeNearestHaven({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearest = ref.watch(homeNearestHavenProvider).value;
    final t = Theme.of(context).textTheme;
    if (nearest == null) {
      return ShaktiCard(
        semanticLabel: 'Find police, hospitals and pharmacies near you. Open map',
        onTap: () => context.go(Routes.map),
        child: Row(
          children: [
            Icon(Icons.local_police_outlined, color: context.shakti.police),
            const SizedBox(width: ShaktiSpace.md),
            Expanded(child: Text('Find safe places near you', style: t.titleSmall)),
            Icon(Icons.chevron_right_rounded, color: context.shakti.textLo),
          ],
        ),
      );
    }
    final h = nearest.haven;
    final (icon, color) = switch (h.category) {
      HavenCategory.police => (Icons.local_police_rounded, context.shakti.police),
      HavenCategory.hospital => (Icons.local_hospital_rounded, context.shakti.hospital),
      HavenCategory.pharmacy => (Icons.local_pharmacy_rounded, context.shakti.pharmacy),
      HavenCategory.shelter => (Icons.night_shelter_rounded, context.shakti.shelter),
    };
    final phone = h.phone;
    return ShaktiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: ShaktiSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(h.name, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      '${Proximity.formatDistance(nearest.meters)} · ${h.category.label}${h.open24h ? ' · Open 24 hours' : ''}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: ShaktiSpace.sm),
          Wrap(
            spacing: ShaktiSpace.xs,
            children: [
              if (phone != null)
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: const Text('Call'),
                ),
              OutlinedButton.icon(
                onPressed: () => context.go(Routes.map),
                icon: const Icon(Icons.directions_walk_rounded, size: 18),
                label: const Text('Show on map'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A short line about the latest alert, linking to the full history.
class HomeLastIncident extends ConsumerWidget {
  const HomeLastIncident({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(homeLastIncidentProvider).value;
    if (last == null) return const SizedBox.shrink();
    final l = MaterialLocalizations.of(context);
    final when = '${l.formatMediumDate(last.createdAt)}, ${l.formatTimeOfDay(TimeOfDay.fromDateTime(last.createdAt))}';
    final outcome = switch (last.status) {
      IncidentStatus.falseAlarm => 'marked as a false alarm',
      IncidentStatus.resolved => 'resolved',
      _ => 'still open',
    };
    return Padding(
      padding: const EdgeInsets.only(top: ShaktiSpace.md),
      child: Semantics(
        button: true,
        label: 'Last alert $when, $outcome. Open history',
        onTap: () => context.push(Routes.history),
        excludeSemantics: true,
        child: TextButton.icon(
          onPressed: () => context.push(Routes.history),
          icon: const Icon(Icons.history_rounded, size: 18),
          label: Text('Last alert $when · $outcome'),
        ),
      ),
    );
  }
}
