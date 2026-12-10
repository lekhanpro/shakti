import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/di/providers.dart';
import 'package:shakti/core/result.dart';
import 'package:shakti/data/remote/openfreemap_style_service.dart';
import 'package:shakti/domain/engines/proximity.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/domain/services/services.dart';
import 'package:shakti/features/safety_map/application/map_controller.dart';
import 'package:shakti/features/safety_map/presentation/map_basemap.dart';

import '../fakes/fakes.dart';

class _PendingRoute implements RoutingService {
  final result = Completer<Result<List<WalkRoute>>>();
  @override
  Future<Result<List<WalkRoute>>> walkingRoutes(GeoPoint from, GeoPoint to) =>
      result.future;
}

void main() {
  late Fakes f;
  late ProviderContainer c;
  setUp(() {
    f = Fakes();
    c = ProviderContainer(overrides: f.overrides());
  });
  tearDown(() => c.dispose());

  Future<MapController> loaded() async {
    final ctrl = c.read(mapControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    return ctrl;
  }

  test(
    'denied GPS does not query default Bengaluru as nearby places',
    () async {
      f.location.permission = false;
      await loaded();
      final state = c.read(mapControllerProvider);
      expect(state.phase, MapPhase.permissionDenied);
      expect(state.me, isNull);
      expect(state.locationError, isNotNull);
      expect(f.havens.calls, isEmpty);
    },
  );

  test('GPS failure is visible even when permission was granted', () async {
    f.location.error = 'GPS unavailable';
    await loaded();
    final state = c.read(mapControllerProvider);
    expect(state.phase, MapPhase.error);
    expect(state.locationError, contains('Turn on device location'));
    expect(f.havens.calls, isEmpty);
  });

  test(
    'provider failure retains local places with an explicit error',
    () async {
      f.havenCache.havens = List.of(f.havens.havens);
      f.havens.error = 'Overpass unavailable';
      await loaded();
      final state = c.read(mapControllerProvider);
      expect(state.havens, hasLength(2));
      expect(state.fromCache, isTrue);
      expect(state.placesError, isNotNull);
    },
  );

  test('cache from another city is not presented as nearby', () async {
    f.connectivity.online = false;
    f.havenCache.havens = const [
      SafeHaven(
        id: 'far',
        name: 'Distant hospital',
        category: HavenCategory.hospital,
        point: GeoPoint(28.6, 77.2),
      ),
    ];
    await loaded();
    expect(c.read(mapControllerProvider).havens, isEmpty);
    expect(c.read(mapControllerProvider).placesError, contains('offline'));
  });

  test('clearing a route ignores a late network response', () async {
    c.dispose();
    final routing = _PendingRoute();
    c = ProviderContainer(
      overrides: [
        locationServiceProvider.overrideWithValue(f.location),
        connectivityServiceProvider.overrideWithValue(f.connectivity),
        havenServiceProvider.overrideWithValue(f.havens),
        havenCacheRepositoryProvider.overrideWithValue(f.havenCache),
        routingServiceProvider.overrideWithValue(routing),
      ],
    );
    final ctrl = await loaded();
    final request = ctrl.walkTo(f.havens.havens.first);
    ctrl.clearRoute();
    routing.result.complete(Ok(f.routing.routes));
    await request;
    expect(c.read(mapControllerProvider).bestRoute, isNull);
    expect(c.read(mapControllerProvider).routeTarget, isNull);
    expect(c.read(mapControllerProvider).routeLoading, isFalse);
  });

  test('location turned off is reported with a settings action', () async {
    f.location.access = LocationAccess.servicesOff;
    await loaded();
    final state = c.read(mapControllerProvider);
    expect(state.phase, MapPhase.permissionDenied);
    expect(state.needsLocationServices, isTrue);
    expect(state.locationError, contains('Device location is turned off'));
    expect(f.location.currentFixCalls, 0);
    await c.read(mapControllerProvider.notifier).openLocationSettings();
    expect(f.location.openedLocationSettings, 1);
  });

  test('permanently denied permission points to app settings', () async {
    f.location.access = LocationAccess.deniedForever;
    await loaded();
    final state = c.read(mapControllerProvider);
    expect(state.needsAppSettings, isTrue);
    expect(state.locationError, contains('Open app settings'));
    expect(f.havens.calls, isEmpty);
  });

  test('approximate location still loads places but warns with accuracy', () async {
    f.location.access = LocationAccess.approximate;
    f.location.fix = LocationFix(
      point: const GeoPoint(12.97, 77.59),
      at: DateTime.utc(2026),
      accuracyM: 1800,
    );
    await loaded();
    final state = c.read(mapControllerProvider);
    expect(state.phase, MapPhase.ready);
    expect(state.me, isNotNull);
    expect(state.needsAppSettings, isTrue);
    expect(locationLabel(state), 'Approximate location ±1.8 km');
  });

  test('map waits longer than the SOS budget for a cold GPS fix', () async {
    await loaded();
    expect(f.location.lastTimeout, MapController.fixTimeout);
    expect(MapController.fixTimeout, greaterThan(const Duration(seconds: 4)));
    final state = c.read(mapControllerProvider);
    expect(state.me, isNotNull);
    expect(state.accuracyM, 8);
    expect(locationLabel(state), 'Your location ±8 m');
  });

  test('a cold start with no cached fix shows the searching state', () async {
    f.location.fix = null;
    final pending = Completer<void>();
    c.listen(mapControllerProvider, (_, next) {
      if (next.locating && next.me == null && !pending.isCompleted) pending.complete();
    });
    await loaded();
    expect(pending.isCompleted, isTrue);
    expect(locationLabel(const MapState(locating: true)), 'Finding your location…');
    await Future<void>.delayed(Duration.zero);
    expect(c.read(mapControllerProvider).locating, isFalse);
  });

  test('locate me refreshes the position without reloading places', () async {
    final ctrl = await loaded();
    final before = f.havens.calls.length;
    f.location.fix = LocationFix(
      point: const GeoPoint(12.98, 77.60),
      at: DateTime.utc(2026),
      accuracyM: 5,
    );
    final point = await ctrl.locate();
    expect(point, const GeoPoint(12.98, 77.60));
    expect(c.read(mapControllerProvider).accuracyM, 5);
    expect(c.read(mapControllerProvider).locating, isFalse);
    expect(f.havens.calls.length, before);
  });

  test('following updates the live position and loads places after a late first fix', () async {
    f.location.fix = null;
    final ctrl = await loaded();
    await Future<void>.delayed(Duration.zero);
    expect(c.read(mapControllerProvider).me, isNull);
    ctrl.startFollowing();
    expect(f.location.lastWatchInterval, MapController.followInterval);
    f.location.fix = FakeLocationService.defaultFix;
    f.location.watchController.add(FakeLocationService.defaultFix);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(mapControllerProvider).me, isNotNull);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(f.havens.calls, isNotEmpty);
    ctrl.stopFollowing();
  });

  test('OpenFreeMap uses distinct light and dark styles with full attribution', () {
    final light = OpenFreeMapStyleService.urlFor(dark: false);
    final dark = OpenFreeMapStyleService.urlFor(dark: true);
    expect(light, startsWith('https://tiles.openfreemap.org/styles/'));
    expect(dark, startsWith('https://tiles.openfreemap.org/styles/'));
    expect(light, isNot(dark));
    expect(MapBasemap.attribution, '© OpenFreeMap © OpenMapTiles © OpenStreetMap contributors');
  });

  test('walking to a searched place routes there without inventing a haven', () async {
    final ctrl = await loaded();
    await ctrl.load();
    const place = PlaceResult(id: 'osm:N9', name: 'MG Road Metro', point: GeoPoint(12.9755, 77.6067));
    await ctrl.walkToPlace(place);
    final s = c.read(mapControllerProvider);
    expect(s.destination, place);
    expect(s.routeTarget, isNull);
    expect(s.bestRoute, isNotNull);
    expect(f.routing.calls.last.$2, place.point);
    ctrl.clearRoute();
    expect(c.read(mapControllerProvider).destination, isNull);
  });

  test('walking to a haven records it as both target and destination', () async {
    final ctrl = await loaded();
    await ctrl.load();
    final h = f.havens.havens.first;
    await ctrl.walkTo(h);
    final s = c.read(mapControllerProvider);
    expect(s.routeTarget, h);
    expect(s.destination?.point, h.point);
    expect(s.destination?.name, h.name);
  });

  test('accuracy ring is closed and about the requested radius', () {
    const center = GeoPoint(12.9716, 77.5946);
    final ring = Proximity.circle(center, 120, segments: 32);
    expect(ring.length, 33);
    expect(ring.first.lat, closeTo(ring.last.lat, 1e-9));
    expect(ring.first.lng, closeTo(ring.last.lng, 1e-9));
    for (final p in ring) {
      expect(Proximity.haversineM(center, p), closeTo(120, 0.5));
    }
  });
}
