import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/proximity.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/services.dart' show LocationAccess;
import '../application/map_controller.dart' hide MapController;
import 'haven_style.dart';
import 'map_basemap.dart';

LatLng _ll(GeoPoint p) => LatLng(p.lat, p.lng);

class SafetyMapScreen extends ConsumerStatefulWidget {
  const SafetyMapScreen({this.showTiles = true, super.key});

  /// Tests disable network tiles.
  final bool showTiles;

  @override
  ConsumerState<SafetyMapScreen> createState() => _SafetyMapScreenState();
}

class _SafetyMapScreenState extends ConsumerState<SafetyMapScreen> with WidgetsBindingObserver {
  final _map = MapController();
  bool _mapReady = false;
  bool _tilesUnavailable = false;
  int _tileEpoch = 0;

  late final _controller = ref.read(mapControllerProvider.notifier);
  bool _tabActive = false;
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final life = WidgetsBinding.instance.lifecycleState;
    _appActive = life == null || life == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The tab shell keeps this screen mounted (offstage, tickers disabled)
    // while another tab is shown; GPS must not keep running then.
    _tabActive = TickerMode.valuesOf(context).enabled;
    _syncFollowing();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _syncFollowing();
  }

  /// Live GPS only while the map is visible and the app is in the foreground.
  void _syncFollowing() {
    if (_tabActive && _appActive) {
      _controller.startFollowing();
    } else {
      _controller.stopFollowing();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.stopFollowing();
    _map.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() {
      _tilesUnavailable = false;
      _tileEpoch++;
    });
    ref.read(mapControllerProvider.notifier).load();
  }

  void _tileError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_tilesUnavailable) {
        setState(() => _tilesUnavailable = true);
      }
    });
  }

  Future<void> _recenter() async {
    final s = ref.read(mapControllerProvider);
    // Jump to the known position at once; refine when the fresh fix arrives.
    if (s.me != null && _mapReady) _map.move(_ll(s.me!), 16);
    final point = await _controller.locate();
    if (!mounted || point == null || !_mapReady) return;
    _map.move(_ll(point), 16);
  }

  void _openSettings() {
    final s = ref.read(mapControllerProvider);
    if (s.needsLocationServices) {
      _controller.openLocationSettings();
    } else {
      _controller.openAppSettings();
    }
  }

  void _focus(SafeHaven h) {
    if (_mapReady) _map.move(_ll(h.point), 16);
  }

  Future<void> _walk(SafeHaven h) async {
    await ref.read(mapControllerProvider.notifier).walkTo(h);
    if (!mounted) return;
    final s = ref.read(mapControllerProvider);
    final best = s.bestRoute;
    if (best != null && best.points.length > 1 && _mapReady) {
      _map.fitCamera(
        CameraFit.coordinates(
          coordinates: [for (final p in best.points) _ll(p)],
          padding: const EdgeInsets.fromLTRB(48, 160, 48, 320),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(mapControllerProvider);
    final ctrl = ref.read(mapControllerProvider.notifier);
    ref.listen(mapControllerProvider.select((v) => v.me), (prev, next) {
      if (prev == null && next != null && _mapReady) _map.move(_ll(next), 15);
    });

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _buildMap(s)),
          // Top: title + filters over a scrim so they read against any tile.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              state: s,
              onToggle: ctrl.toggleFilter,
              onRetry: _retry,
              tilesUnavailable: _tilesUnavailable,
            ),
          ),
          Positioned.fill(
            bottom: ShaktiSpace.dockClearance,
            child: _HavenSheet(
              state: s,
              onFocus: _focus,
              onWalk: _walk,
              onRecenter: _recenter,
              onClearRoute: ctrl.clearRoute,
              onRetry: _retry,
              onOpenSettings: _openSettings,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(MapState s) {
    final routes = s.routes;
    final dark = context.shakti.isDark;
    Widget? tiles;
    if (widget.showTiles) {
      tiles = TileLayer(
        key: ValueKey('tiles-$dark-$_tileEpoch'),
        urlTemplate: MapBasemap.url(dark: dark),
        subdomains: MapBasemap.usesCarto ? const ['a', 'b', 'c', 'd'] : const [],
        retinaMode: MapBasemap.usesCarto && RetinaMode.isHighDensity(context),
        maxNativeZoom: MapBasemap.usesCarto ? 20 : 19,
        userAgentPackageName: 'in.shakti.shakti',
        errorTileCallback: (_, _, _) => _tileError(),
      );
      if (dark && !MapBasemap.usesCarto) {
        tiles = ColorFiltered(
          colorFilter: MapBasemap.nightFilter,
          child: tiles,
        );
      }
    }
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: _ll(s.center),
        initialZoom: 14,
        backgroundColor: context.shakti.bg,
        onMapReady: () {
          _mapReady = true;
          _map.move(_ll(ref.read(mapControllerProvider).center), 14);
        },
      ),
      children: [
        ?tiles,
        if (s.me != null && (s.accuracyM ?? 0) > 0)
          CircleLayer(
            circles: [
              CircleMarker(
                point: _ll(s.me!),
                radius: s.accuracyM!.clamp(5.0, 5000.0),
                useRadiusInMeter: true,
                color: context.shakti.info.withValues(alpha: 0.12),
                borderColor: context.shakti.info.withValues(alpha: 0.5),
                borderStrokeWidth: 1,
              ),
            ],
          ),
        if (routes.isNotEmpty)
          PolylineLayer(
            polylines: [
              for (var i = 0; i < routes.length; i++)
                if (i != s.bestIndex)
                  Polyline(
                    points: [for (final p in routes[i].points) _ll(p)],
                    strokeWidth: 4,
                    color: context.shakti.textLo.withValues(alpha: 0.45),
                  ),
              if (s.bestRoute != null)
                Polyline(
                  points: [for (final p in s.bestRoute!.points) _ll(p)],
                  strokeWidth: 7,
                  color: context.shakti.safe,
                  borderStrokeWidth: 2,
                  borderColor: context.shakti.bg,
                ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final h in s.visible)
              Marker(
                point: _ll(h.point),
                width: 48,
                height: 48,
                child: _HavenPin(
                  haven: h,
                  selected: s.routeTarget == h,
                  onTap: () => _focus(h),
                ),
              ),
            if (s.me != null)
              Marker(
                point: _ll(s.me!),
                width: 48,
                height: 48,
                child: const _MePin(),
              ),
          ],
        ),
      ],
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit();

  void _show(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(ShaktiSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Map attributions',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: ShaktiSpace.md),
              TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse('https://www.openstreetmap.org/copyright'),
                ),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('© OpenStreetMap contributors'),
              ),
              if (MapBasemap.usesCarto)
                TextButton.icon(
                  onPressed: () =>
                      launchUrl(Uri.parse('https://carto.com/attributions')),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('© CARTO'),
                ),
              TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse('https://routing.openstreetmap.de/about.html'),
                ),
                icon: const Icon(Icons.directions_walk_rounded),
                label: const Text('Routing: OSRM · FOSSGIS'),
              ),
              TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse('https://www.openstreetmap.org/fixthemap'),
                ),
                icon: const Icon(Icons.edit_location_alt_outlined),
                label: const Text('Report a map issue'),
              ),
              const SizedBox(height: ShaktiSpace.sm),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => _show(context),
    style: TextButton.styleFrom(
      foregroundColor: context.shakti.textMid,
      backgroundColor: context.shakti.bg.withValues(alpha: 0.7),
      minimumSize: const Size(ShaktiSize.minTap, ShaktiSize.minTap),
      padding: const EdgeInsets.symmetric(horizontal: ShaktiSpace.xs),
    ),
    child: Text(
      MapBasemap.usesCarto
          ? '© OpenStreetMap, © CARTO'
          : '© OpenStreetMap contributors',
      style: Theme.of(context).textTheme.labelSmall,
    ),
  );
}

class _MePin extends StatelessWidget {
  const _MePin();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Your location',
    child: Center(
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: context.shakti.info,
          shape: BoxShape.circle,
          border: Border.all(color: context.shakti.surface, width: 3),
        ),
      ),
    ),
  );
}

class _HavenPin extends StatelessWidget {
  const _HavenPin({
    required this.haven,
    required this.selected,
    required this.onTap,
  });

  final SafeHaven haven;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = haven.category.color(context);
    return Semantics(
      button: true,
      label: '${haven.category.label}: ${haven.name}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: ShaktiMotion.reduced(context)
                ? Duration.zero
                : ShaktiMotion.press,
            width: selected ? 40 : 32,
            height: selected ? 40 : 32,
            decoration: BoxDecoration(
              color: context.shakti.surface,
              shape: BoxShape.circle,
              border: Border.all(color: c, width: selected ? 3 : 2),
            ),
            child: Icon(
              haven.category.icon,
              size: selected ? 22 : 18,
              color: c,
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.state,
    required this.onToggle,
    required this.onRetry,
    required this.tilesUnavailable,
  });

  final MapState state;
  final ValueChanged<HavenCategory> onToggle;
  final VoidCallback onRetry;
  final bool tilesUnavailable;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            context.shakti.bg,
            context.shakti.bg.withValues(alpha: 0.85),
            context.shakti.bg.withValues(alpha: 0),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            ShaktiSpace.md,
            ShaktiSpace.sm,
            ShaktiSpace.md,
            ShaktiSpace.lg,
          ),
          child: GlassSurface(
            blur: true,
            radius: ShaktiRadius.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        label: largeText ? 'Safety map' : null,
                        child: Text(
                          largeText ? 'Safety map' : 'Find a place nearby',
                          style: largeText ? t.titleLarge : t.headlineSmall,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh map and nearby places',
                      onPressed: state.phase == MapPhase.loading
                          ? null
                          : onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                if (!largeText) ...[
                  const SizedBox(height: ShaktiSpace.xxs),
                  Text(
                    state.me == null
                        ? 'Allow location to find places near you.'
                        : 'Police, care and a place to pause.',
                    style: t.bodyMedium,
                  ),
                ],
                if (state.me != null || state.locating) ...[
                  const SizedBox(height: ShaktiSpace.xs),
                  StatusPill(
                    label: locationLabel(state),
                    icon: state.locating
                        ? Icons.location_searching_rounded
                        : Icons.my_location_rounded,
                    color: state.access == LocationAccess.approximate ||
                            (state.accuracyM ?? 0) > 100
                        ? context.shakti.warn
                        : context.shakti.safe,
                    wrap: true,
                  ),
                ],
                if (state.fromCache && state.phase != MapPhase.loading) ...[
                  const SizedBox(height: ShaktiSpace.xs),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: ShaktiSpace.xs,
                    children: [
                      StatusPill(
                        label: state.havens.isEmpty
                            ? 'No saved places available'
                            : 'Showing saved places',
                        icon: Icons.cloud_off_rounded,
                        color: context.shakti.warn,
                      ),
                      TextButton(
                        onPressed: onRetry,
                        child: const Text('Refresh'),
                      ),
                    ],
                  ),
                ],
                if (tilesUnavailable) ...[
                  const SizedBox(height: ShaktiSpace.xs),
                  Text(
                    'Map tiles could not load. Check your connection and refresh.',
                    style: t.bodySmall?.copyWith(color: context.shakti.warn),
                  ),
                ],
                const SizedBox(height: ShaktiSpace.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final c in HavenCategory.values)
                        Padding(
                          padding: const EdgeInsets.only(right: ShaktiSpace.xs),
                          child: FilterChip(
                            selected: state.filters.contains(c),
                            onSelected: (_) => onToggle(c),
                            showCheckmark: false,
                            avatar: Icon(
                              c.icon,
                              size: 18,
                              color: c.color(context),
                            ),
                            label: Text(c.filterLabel),
                            selectedColor: c
                                .color(context)
                                .withValues(alpha: 0.12),
                            labelStyle: t.labelMedium?.copyWith(
                              color: context.shakti.textHi,
                            ),
                            side: BorderSide(
                              color: state.filters.contains(c)
                                  ? c.color(context).withValues(alpha: 0.7)
                                  : context.shakti.outline,
                            ),
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: ShaktiSpace.xs),
                const Align(alignment: Alignment.centerRight, child: _Credit()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HavenSheet extends StatelessWidget {
  const _HavenSheet({
    required this.state,
    required this.onFocus,
    required this.onWalk,
    required this.onRecenter,
    required this.onClearRoute,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final MapState state;
  final ValueChanged<SafeHaven> onFocus;
  final ValueChanged<SafeHaven> onWalk;
  final VoidCallback onRecenter;
  final VoidCallback onClearRoute;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.34,
      minChildSize: 0.14,
      maxChildSize: 0.85,
      snap: true,
      snapSizes: const [0.14, 0.34, 0.85],
      builder: (context, scroll) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            GlassSurface(
              radius: ShaktiRadius.lg,
              padding: EdgeInsets.zero,
              child: CustomScrollView(
                controller: scroll,
                slivers: [
                  const SliverToBoxAdapter(child: _Grabber()),
                  if (state.routeTarget != null)
                    SliverToBoxAdapter(
                      child: _RouteCard(state: state, onClear: onClearRoute),
                    ),
                  ..._body(context),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: ShaktiSpace.xl),
                  ),
                ],
              ),
            ),
            Positioned(
              right: ShaktiSpace.md,
              top: -64,
              child: Semantics(
                button: true,
                label: state.locating
                    ? 'Finding your location'
                    : 'Find my location and recenter the map',
                child: Tooltip(
                  message: 'Locate me',
                  child: GlassSurface(
                    onTap: onRecenter,
                    blur: true,
                    radius: ShaktiRadius.md,
                    padding: const EdgeInsets.all(ShaktiSpace.sm),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: Center(
                        child: state.locating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                state.me == null
                                    ? Icons.location_searching_rounded
                                    : Icons.my_location_rounded,
                                color: context.shakti.lilac,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _body(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (state.phase == MapPhase.loading) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(ShaktiSpace.xl),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: state.locating && state.me == null
                        ? 'Finding your location'
                        : 'Finding safe places',
                    child: const CircularProgressIndicator(),
                  ),
                  if (state.locating && state.me == null) ...[
                    const SizedBox(height: ShaktiSpace.sm),
                    ExcludeSemantics(
                      child: Text(
                        'Finding your location. This can take a few seconds indoors.',
                        style: t.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ];
    }
    final visible = state.visible;
    return [
      if (state.locationError != null || state.placesError != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: ShaktiSpace.screen,
            child: ShaktiCard(
              borderColor: context.shakti.warn.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_off_rounded,
                        color: context.shakti.warn,
                      ),
                      const SizedBox(width: ShaktiSpace.sm),
                      Expanded(
                        child: Text(
                          state.locationError != null
                              ? 'Location unavailable'
                              : 'Places unavailable',
                          style: t.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ShaktiSpace.xs),
                  Text(
                    [
                      state.locationError,
                      state.placesError,
                    ].whereType<String>().join(' '),
                    style: t.bodyMedium,
                  ),
                  const SizedBox(height: ShaktiSpace.sm),
                  Wrap(
                    spacing: ShaktiSpace.xs,
                    runSpacing: ShaktiSpace.xs,
                    children: [
                      if (state.locationError != null &&
                          (state.needsAppSettings || state.needsLocationServices))
                        FilledButton.icon(
                          onPressed: onOpenSettings,
                          icon: const Icon(Icons.settings_rounded),
                          label: Text(
                            state.needsLocationServices
                                ? 'Turn on location'
                                : 'Open app settings',
                          ),
                        ),
                      FilledButton.tonalIcon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.my_location_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      if (state.access == LocationAccess.approximate)
        SliverToBoxAdapter(
          child: Padding(
            padding: ShaktiSpace.screen,
            child: ShaktiCard(
              borderColor: context.shakti.warn.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Approximate location only', style: t.titleMedium),
                  const SizedBox(height: ShaktiSpace.xs),
                  Text(MapState.approximateWarning, style: t.bodyMedium),
                  const SizedBox(height: ShaktiSpace.sm),
                  OutlinedButton.icon(
                    onPressed: onOpenSettings,
                    icon: const Icon(Icons.settings_rounded),
                    label: const Text('Open app settings'),
                  ),
                ],
              ),
            ),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          ShaktiSpace.lg,
          ShaktiSpace.sm,
          ShaktiSpace.lg,
          ShaktiSpace.xs,
        ),
        sliver: SliverToBoxAdapter(
          child: Semantics(
            header: true,
            child: Text(
              visible.isEmpty
                  ? 'Nearby places'
                  : '${visible.length} ${state.me == null ? 'saved' : 'nearby'} places',
              style: t.titleMedium,
            ),
          ),
        ),
      ),
      if (visible.isEmpty)
        SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.travel_explore_rounded,
            title: state.havens.isEmpty
                ? 'No safe places found yet'
                : 'Nothing matches these filters',
            message: state.havens.isEmpty
                ? state.me == null
                      ? 'Allow location, then connect to load places around you.'
                      : state.placesError != null
                      ? 'Try again when your connection is available.'
                      : 'No matching places are mapped within 5 km. Try another area or call for help if needed.'
                : 'Turn a filter back on to see more places.',
            action: state.havens.isEmpty
                ? OutlinedButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  )
                : null,
          ),
        )
      else
        SliverList.separated(
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(height: ShaktiSpace.xs),
          itemBuilder: (context, i) => Padding(
            padding: ShaktiSpace.screen,
            child: _HavenTile(
              haven: visible[i],
              distanceM: state.distanceTo(visible[i]),
              onFocus: () => onFocus(visible[i]),
              onWalk: () => onWalk(visible[i]),
            ),
          ),
        ),
    ];
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: ShaktiSpace.sm),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: context.shakti.outline,
        borderRadius: BorderRadius.circular(ShaktiRadius.pill),
      ),
    ),
  );
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.state, required this.onClear});

  final MapState state;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final target = state.routeTarget!;
    final best = state.bestRoute;
    Widget body;
    if (state.routeLoading) {
      body = Row(
        children: [
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: ShaktiSpace.sm),
          Expanded(
            child: Text('Comparing walking routes…', style: t.bodyMedium),
          ),
        ],
      );
    } else if (state.routeError != null) {
      body = Text(
        state.routeError!,
        style: t.bodyMedium?.copyWith(color: context.shakti.warn),
      );
    } else if (best != null) {
      final mins = (best.durationS / 60).ceil();
      final n = state.safePlacesOnRoute;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Suggested route · $n nearby ${n == 1 ? 'place' : 'places'}',
            style: t.titleMedium?.copyWith(color: context.shakti.safe),
          ),
          const SizedBox(height: ShaktiSpace.xxs),
          Text(
            '${Proximity.formatDistance(best.distanceM)}, about $mins min on foot'
            '${state.routes.length > 1 ? '. ${state.routes.length - 1} other route${state.routes.length > 2 ? 's' : ''} shown faint.' : '.'}',
            style: t.bodyMedium,
          ),
          const SizedBox(height: ShaktiSpace.xs),
          Text(
            'Based on mapped places, not live safety conditions. Choose well-lit, familiar streets.',
            style: t.bodySmall,
          ),
        ],
      );
    } else {
      body = const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ShaktiSpace.lg,
        0,
        ShaktiSpace.lg,
        ShaktiSpace.sm,
      ),
      child: ShaktiCard(
        borderColor: context.shakti.safe.withValues(alpha: 0.5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.directions_walk_rounded,
                color: context.shakti.safe,
              ),
            ),
            const SizedBox(width: ShaktiSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('To ${target.name}', style: t.labelMedium),
                  const SizedBox(height: ShaktiSpace.xxs),
                  body,
                ],
              ),
            ),
            IconButton(
              onPressed: onClear,
              tooltip: 'Clear route',
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _HavenTile extends StatelessWidget {
  const _HavenTile({
    required this.haven,
    required this.distanceM,
    required this.onFocus,
    required this.onWalk,
  });

  final SafeHaven haven;
  final double? distanceM;
  final VoidCallback onFocus;
  final VoidCallback onWalk;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = haven.category.color(context);
    final meta = [
      if (distanceM != null) Proximity.formatDistance(distanceM!),
      haven.category.label,
      if (haven.open24h) 'Open 24 hours',
    ].join(', ');
    return ShaktiCard(
      onTap: onFocus,
      semanticLabel: 'Show ${haven.name} on the map',
      padding: const EdgeInsets.fromLTRB(
        ShaktiSpace.md,
        ShaktiSpace.sm,
        ShaktiSpace.sm,
        ShaktiSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(ShaktiRadius.sm),
                ),
                child: Icon(haven.category.icon, color: c, size: 22),
              ),
              const SizedBox(width: ShaktiSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(haven.name, style: t.titleSmall),
                    const SizedBox(height: 2),
                    Text(meta, style: t.bodySmall),
                    if (haven.address != null && haven.address!.isNotEmpty)
                      Text(
                        haven.address!,
                        style: t.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: ShaktiSpace.xs),
          Wrap(
            spacing: ShaktiSpace.xs,
            runSpacing: ShaktiSpace.xxs,
            children: [
              if (haven.phone != null && haven.phone!.isNotEmpty)
                TextButton.icon(
                  onPressed: () => launchUrl(
                    Uri(scheme: 'tel', path: haven.phone!.replaceAll(' ', '')),
                  ),
                  icon: const Icon(Icons.call_rounded, size: 20),
                  label: const Text('Call'),
                ),
              TextButton.icon(
                onPressed: onWalk,
                icon: const Icon(Icons.directions_walk_rounded, size: 20),
                label: const Text('Walk here'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
