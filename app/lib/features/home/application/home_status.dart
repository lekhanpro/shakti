import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/engines/proximity.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/services.dart';
import '../../onboarding/application/permission_gateway.dart';

/// Read-only status for the Shield tab. Everything here is cheap and local:
/// the home screen never waits on GPS or the network to render.

/// Live online state; starts with a one-off check, then follows changes.
final homeOnlineProvider = StreamProvider<bool>((ref) async* {
  final c = ref.watch(connectivityServiceProvider);
  yield await c.isOnline();
  yield* c.onlineChanges;
});

/// Battery level, re-read when the provider is refreshed.
final homeBatteryProvider = FutureProvider<int?>((ref) {
  return ref.watch(batteryServiceProvider).level();
});

/// Whether SOS can text and locate: the two permissions SOS depends on.
final homePermissionsProvider = FutureProvider<({bool sms, bool location})>((ref) async {
  final gw = ref.watch(permissionGatewayProvider);
  final sms = await gw.status(AppPermission.sms);
  final location = await gw.status(AppPermission.location);
  return (sms: sms == PermissionOutcome.granted, location: location == PermissionOutcome.granted);
});

/// The nearest cached safe haven to the last known fix, with its distance.
/// Uses only the cache, so it is instant and works offline; the Map tab
/// refreshes the cache.
final homeNearestHavenProvider = FutureProvider<({SafeHaven haven, double meters})?>((ref) async {
  final location = ref.watch(locationServiceProvider);
  final me = switch (location) {
    final CachedLocationService cached => cached.cachedFix?.point,
    _ => null,
  };
  if (me == null) return null;
  final havens = await ref.watch(havenCacheRepositoryProvider).cached();
  if (havens.isEmpty) return null;
  final nearest = Proximity.sortByDistance(me, havens).first;
  return (haven: nearest, meters: Proximity.haversineM(me, nearest.point));
});

/// The most recent non-covert incident, if any.
final homeLastIncidentProvider = StreamProvider<Incident?>((ref) {
  return ref.watch(incidentRepositoryProvider).watchAll().map((all) {
    final visible = all.where((i) => !i.covert).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return visible.isEmpty ? null : visible.first;
  });
});
