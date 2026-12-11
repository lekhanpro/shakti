import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/result.dart';
import '../../../domain/engines/proximity.dart';
import '../../../domain/engines/safe_route_scorer.dart';
import '../../../domain/engines/safety_pack_policy.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/services.dart';

enum MapPhase { loading, ready, permissionDenied, error }

/// Default centre (Bengaluru) used when no fix is available.
const fallbackCenter = GeoPoint(12.9716, 77.5946);

/// A haven counts as "on the route" within this distance of any route vertex.
const routeCoverM = 200.0;

class MapState {
  const MapState({
    this.phase = MapPhase.loading,
    this.me,
    this.havens = const [],
    this.fromCache = false,
    this.filters = const {...HavenCategory.values},
    this.routeTarget,
    this.destination,
    this.routes = const [],
    this.bestIndex = -1,
    this.routeLoading = false,
    this.routeError,
    this.safePlacesOnRoute = 0,
    this.locationError,
    this.placesError,
    this.access,
    this.accuracyM,
    this.locating = false,
    this.savedPlaces = const [],
    this.pack,
  });

  /// The user's own places (Home, College, Work), drawn on the map.
  final List<SafePlace> savedPlaces;

  /// The offline safety pack, if one was downloaded.
  final HavenPack? pack;

  final MapPhase phase;
  final GeoPoint? me;

  /// Outcome of the last permission/services check; null before the first.
  final LocationAccess? access;

  /// Reported horizontal accuracy of [me], in metres.
  final double? accuracyM;

  /// True while a fresh GPS fix is being acquired (e.g. [me] is a last-known
  /// position being refined).
  final bool locating;

  /// Shown when only approximate (coarse) location was allowed.
  static const approximateWarning =
      'Precise location is off, so your position can be off by a kilometre or more. '
      'Open app settings, choose Location and turn on "Use precise location".';

  /// True when the user can fix location only from system settings.
  bool get needsAppSettings => access == LocationAccess.deniedForever || access == LocationAccess.approximate;
  bool get needsLocationServices => access == LocationAccess.servicesOff;

  /// Sorted nearest-first when [me] is known.
  final List<SafeHaven> havens;

  /// True when [havens] came from the offline cache.
  final bool fromCache;
  final Set<HavenCategory> filters;
  /// The haven being routed to, if the destination is a haven.
  final SafeHaven? routeTarget;

  /// Where the current walking route goes: a haven or a searched place.
  final PlaceResult? destination;
  final List<WalkRoute> routes;
  final int bestIndex;
  final bool routeLoading;
  final String? routeError;
  final int safePlacesOnRoute;
  final String? locationError;
  final String? placesError;

  GeoPoint get center =>
      me ?? (havens.isEmpty ? fallbackCenter : havens.first.point);

  List<SafeHaven> get visible => [
    for (final h in havens)
      if (filters.contains(h.category)) h,
  ];

  WalkRoute? get bestRoute =>
      bestIndex >= 0 && bestIndex < routes.length ? routes[bestIndex] : null;

  double? distanceTo(SafeHaven h) =>
      me == null ? null : Proximity.haversineM(me!, h.point);

  /// Walking minutes to [p]: from the planned route when it goes there,
  /// else a straight-line estimate. Null without a position.
  ({int minutes, bool estimated})? etaTo(SafePlace p) {
    final route = bestRoute;
    if (route != null && destination?.id == savedPlaceRouteId(p)) {
      return (minutes: EtaEstimator.fromRouteSeconds(route.durationS), estimated: false);
    }
    final from = me;
    if (from == null) return null;
    return (minutes: EtaEstimator.walkingMinutes(from, p.point), estimated: true);
  }

  static String savedPlaceRouteId(SafePlace p) => 'saved:${p.id}';

  MapState copyWith({
    MapPhase? phase,
    GeoPoint? me,
    List<SafeHaven>? havens,
    bool? fromCache,
    Set<HavenCategory>? filters,
    SafeHaven? routeTarget,
    PlaceResult? destination,
    bool clearRoute = false,
    List<WalkRoute>? routes,
    int? bestIndex,
    bool? routeLoading,
    String? routeError,
    bool clearRouteError = false,
    int? safePlacesOnRoute,
    LocationAccess? access,
    double? accuracyM,
    bool? locating,
    List<SafePlace>? savedPlaces,
    HavenPack? pack,
  }) => MapState(
    savedPlaces: savedPlaces ?? this.savedPlaces,
    pack: pack ?? this.pack,
    phase: phase ?? this.phase,
    me: me ?? this.me,
    access: access ?? this.access,
    accuracyM: accuracyM ?? this.accuracyM,
    locating: locating ?? this.locating,
    havens: havens ?? this.havens,
    fromCache: fromCache ?? this.fromCache,
    filters: filters ?? this.filters,
    routeTarget: clearRoute ? null : (routeTarget ?? this.routeTarget),
    destination: clearRoute ? null : (destination ?? this.destination),
    routes: clearRoute ? const [] : (routes ?? this.routes),
    bestIndex: clearRoute ? -1 : (bestIndex ?? this.bestIndex),
    routeLoading: routeLoading ?? this.routeLoading,
    routeError: clearRouteError || clearRoute
        ? null
        : (routeError ?? this.routeError),
    safePlacesOnRoute: clearRoute
        ? 0
        : (safePlacesOnRoute ?? this.safePlacesOnRoute),
    locationError: locationError,
    placesError: placesError,
  );
}

/// Short status for the location pill, e.g. "Your location ±12 m".
String locationLabel(MapState s) {
  if (s.me == null) return 'Finding your location…';
  final a = s.accuracyM;
  final accuracy = a == null || a <= 0
      ? ''
      : a >= 1000
      ? ' ±${(a / 1000).toStringAsFixed(1)} km'
      : ' ±${a.round()} m';
  if (s.access == LocationAccess.approximate) return 'Approximate location$accuracy';
  return s.locating ? 'Refining location$accuracy' : 'Your location$accuracy';
}

/// Loads nearby havens (network first, offline cache as fallback) and scores
/// walking routes by how many havens they pass.
class MapController extends Notifier<MapState> {
  int _loadVersion = 0;
  int _routeVersion = 0;

  StreamSubscription<LocationFix>? _follow;
  bool _followWanted = false;

  /// A cold GPS start (indoors, first use) often needs well over the 4 s the
  /// SOS path allows; the map can wait longer because it is not an emergency.
  static const fixTimeout = Duration(seconds: 15);
  static const locateTimeout = Duration(seconds: 10);
  static const followInterval = Duration(seconds: 5);

  StreamSubscription<List<SafePlace>>? _places;

  @override
  MapState build() {
    ref.onDispose(() {
      _follow?.cancel();
      _places?.cancel();
    });
    Future.microtask(load);
    Future.microtask(_watchSavedPlaces);
    return const MapState();
  }

  void _watchSavedPlaces() {
    if (!ref.mounted) return;
    try {
      _places = ref
          .read(safePlaceRepositoryProvider)
          .watchAll()
          .listen((p) {
            if (ref.mounted) state = state.copyWith(savedPlaces: p);
          }, onError: (Object _) {});
    } catch (_) {
      // Saved places are optional on the map.
    }
  }

  /// Walking routes to one of the user's saved places.
  Future<void> walkToSaved(SafePlace p) => _walk(
    PlaceResult(id: MapState.savedPlaceRouteId(p), name: p.name, point: p.point, detail: 'Your saved place'),
  );

  static String? messageFor(LocationAccess access) => switch (access) {
    LocationAccess.granted || LocationAccess.approximate => null,
    LocationAccess.servicesOff =>
      'Device location is turned off. Turn it on to find places near you, then retry.',
    LocationAccess.deniedForever =>
      'Location permission is blocked for Shakti. Open app settings, choose Location and select '
          '"Allow only while using the app", then retry.',
    LocationAccess.denied =>
      'Location permission is needed for nearby places and walking routes. Allow it when asked, then retry.',
  };

  Future<void> load() async {
    final version = ++_loadVersion;
    ++_routeVersion;
    state = state.copyWith(phase: MapPhase.loading);
    final location = ref.read(locationServiceProvider);
    final connectivity = ref.read(connectivityServiceProvider);
    final havenService = ref.read(havenServiceProvider);
    final cache = ref.read(havenCacheRepositoryProvider);

    final access = await _try(() => location.requestAccess(), LocationAccess.denied);
    if (!ref.mounted || version != _loadVersion) return;
    final granted = access.canLocate;
    final pack = await _try(() => cache.pack(), null);
    if (!ref.mounted || version != _loadVersion) return;
    if (pack != null) state = state.copyWith(pack: pack);

    // Show what we already know at once: the last known fix and the cached
    // places. The fresh GPS fix and Overpass query below can take seconds
    // and replace this when they arrive.
    if (granted) {
      final cachedFix = switch (location) {
        final CachedLocationService cached => cached.cachedFix,
        _ => null,
      };
      final cachedMe = cachedFix?.point;
      if (cachedMe != null) {
        final saved = await _try(() => cache.cached(), const <SafeHaven>[]);
        if (!ref.mounted || version != _loadVersion) return;
        state = state.copyWith(
          phase: MapPhase.ready,
          me: cachedMe,
          havens: SafetyPackPolicy.around(cachedMe, saved, pack: pack),
          fromCache: true,
        );
      }
    }

    GeoPoint? me;
    double? accuracyM;
    var locationError = messageFor(access);
    if (granted) {
      // Show the last known position at once, then refine with a fresh fix.
      final cached = location is CachedLocationService ? (location as CachedLocationService).cachedFix : null;
      state = cached == null
          ? state.copyWith(access: access, locating: true)
          : state.copyWith(me: cached.point, accuracyM: cached.accuracyM, access: access, locating: true);
      final fix = await _try<Result<LocationFix>>(
        () => location.currentFix(timeout: fixTimeout),
        const Err('Location unavailable'),
      );
      if (!ref.mounted || version != _loadVersion) return;
      final best = fix.valueOrNull ?? cached;
      me = best?.point;
      accuracyM = best?.accuracyM;
      if (me == null) {
        locationError =
            'Could not get your location yet. Turn on device location, move near a window or outdoors, and retry.';
      }
      if (_followWanted) _startFollow();
    }
    if (!ref.mounted || version != _loadVersion) return;

    final online = await _try(() => connectivity.isOnline(), true);
    List<SafeHaven>? fresh;
    String? placesError;
    // Never query an arbitrary default city and call it "near you".
    if (online && me != null) {
      final res = await _try<Result<List<SafeHaven>>>(
        () => havenService.nearby(me!),
        const Err('Network error'),
      );
      fresh = res.valueOrNull;
      if (fresh == null) {
        placesError =
            'Nearby places could not load. Check your connection and retry.';
      }
    } else if (!online) {
      placesError = 'You are offline. Saved places are available; map tiles and new routes need internet.';
    }
    if (!ref.mounted || version != _loadVersion) return;

    List<SafeHaven> havens;
    var fromCache = false;
    if (fresh != null) {
      havens = fresh;
      // Merge, never replace: an ordinary map load must not shrink a
      // downloaded offline safety pack.
      unawaited(_try(() => cache.merge(fresh!), null));
    } else {
      havens = await _try(() => cache.cached(), const <SafeHaven>[]);
      fromCache = true;
    }
    if (!ref.mounted || version != _loadVersion) return;
    if (me != null) {
      havens = fromCache
          ? SafetyPackPolicy.around(me, havens, pack: pack)
          : SafetyPackPolicy.around(me, havens);
    }

    state = MapState(
      phase: !granted
          ? MapPhase.permissionDenied
          : me == null || (placesError != null && havens.isEmpty)
          ? MapPhase.error
          : MapPhase.ready,
      me: me,
      havens: havens,
      fromCache: fromCache,
      filters: state.filters,
      locationError: locationError,
      placesError: placesError,
      access: access,
      accuracyM: me == null ? null : accuracyM,
      savedPlaces: state.savedPlaces,
      pack: pack,
    );
  }

  /// Re-reads the offline pack metadata (after a pack download).
  Future<void> refreshPack() async {
    final pack = await _try(() => ref.read(havenCacheRepositoryProvider).pack(), null);
    if (ref.mounted && pack != null) state = state.copyWith(pack: pack);
  }

  /// Keeps the "you are here" dot live while the map is on screen.
  void startFollowing() {
    _followWanted = true;
    if (state.access?.canLocate ?? false) _startFollow();
  }

  void stopFollowing() {
    _followWanted = false;
    unawaited(_follow?.cancel());
    _follow = null;
  }

  void _startFollow() {
    if (_follow != null) return;
    try {
      _follow = ref
          .read(locationServiceProvider)
          .watch(interval: followInterval)
          .listen(_onFix, onError: (Object _) {}, cancelOnError: false);
    } catch (_) {
      _follow = null;
    }
  }

  void _onFix(LocationFix fix) {
    if (!ref.mounted) return;
    final hadNoFix = state.me == null;
    state = state.copyWith(me: fix.point, accuracyM: fix.accuracyM, locating: false);
    // The first fix after a failed load: fetch the places around it.
    if (hadNoFix && state.phase != MapPhase.loading) unawaited(load());
  }

  /// "Locate me": re-checks access and refreshes the position without
  /// reloading places. Returns the position to recenter on, if any.
  Future<GeoPoint?> locate() async {
    if (state.phase == MapPhase.loading) return state.me;
    if (state.me == null || !(state.access?.canLocate ?? false)) {
      await load();
      return ref.mounted ? state.me : null;
    }
    final location = ref.read(locationServiceProvider);
    final version = _loadVersion;
    state = state.copyWith(locating: true);
    final fix = await _try<Result<LocationFix>>(
      () => location.currentFix(timeout: locateTimeout),
      const Err('Location unavailable'),
    );
    if (!ref.mounted) return null;
    if (version != _loadVersion) return state.me;
    final value = fix.valueOrNull;
    state = value == null
        ? state.copyWith(locating: false)
        : state.copyWith(me: value.point, accuracyM: value.accuracyM, locating: false);
    return state.me;
  }

  Future<bool> openAppSettings() => _try(() => ref.read(locationServiceProvider).openAppSettings(), false);

  Future<bool> openLocationSettings() =>
      _try(() => ref.read(locationServiceProvider).openLocationSettings(), false);

  void toggleFilter(HavenCategory c) {
    final next = {...state.filters};
    if (!next.remove(c)) next.add(c);
    state = state.copyWith(filters: next);
  }

  void clearRoute() {
    ++_routeVersion;
    state = state.copyWith(clearRoute: true, routeLoading: false);
  }

  /// Fetches walking alternatives to [target] and picks the safest.
  Future<void> walkTo(SafeHaven target) => _walk(
    PlaceResult(id: target.id, name: target.name, point: target.point, detail: target.address),
    haven: target,
  );

  /// Walking routes to a searched place, scored by the havens they pass.
  Future<void> walkToPlace(PlaceResult place) => _walk(place);

  Future<void> _walk(PlaceResult dest, {SafeHaven? haven}) async {
    final version = ++_routeVersion;
    final me = state.me;
    if (me == null) {
      state = state.copyWith(clearRoute: true, routeLoading: false);
      state = state.copyWith(
        routeTarget: haven,
        destination: dest,
        routeError: 'Turn on location to plan a walking route.',
      );
      return;
    }
    state = state.copyWith(clearRoute: true);
    state = state.copyWith(routeTarget: haven, destination: dest, routeLoading: true);
    final res = await _try<Result<List<WalkRoute>>>(
      () => ref.read(routingServiceProvider).walkingRoutes(me, dest.point),
      const Err('Routing failed'),
    );
    if (!ref.mounted || version != _routeVersion) return;
    switch (res) {
      case Ok(:final value) when value.isNotEmpty:
        final best = SafeRouteScorer.bestIndex(value, state.havens);
        final idx = best < 0 ? 0 : best;
        state = state.copyWith(
          routes: value,
          bestIndex: idx,
          routeLoading: false,
          safePlacesOnRoute: countOnRoute(value[idx], state.havens),
        );
      case Ok():
        state = state.copyWith(
          routeLoading: false,
          routeError: 'No walking route found.',
        );
      case Err():
        state = state.copyWith(
          routeLoading: false,
          routeError: 'Could not load a route. Check your connection.',
        );
    }
  }

  static int countOnRoute(WalkRoute r, List<SafeHaven> havens) => havens
      .where(
        (h) => r.points.any((p) => Proximity.within(h.point, p, routeCoverM)),
      )
      .length;

  Future<T> _try<T>(Future<T> Function() f, T fallback) async {
    try {
      return await f();
    } catch (_) {
      return fallback;
    }
  }
}

final mapControllerProvider = NotifierProvider<MapController, MapState>(
  MapController.new,
);
