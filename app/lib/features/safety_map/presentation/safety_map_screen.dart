import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/result.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/engines/proximity.dart';
import '../../../domain/engines/safety_pack_policy.dart';
import '../../trip/application/circle_broadcast.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/services.dart' show LocationAccess;
import '../application/map_controller.dart';
import '../application/map_style_provider.dart';
import '../application/place_search_controller.dart';
import 'haven_style.dart';
import 'map_basemap.dart';
import 'maplibre_safety_map.dart';

class SafetyMapScreen extends ConsumerStatefulWidget {
  const SafetyMapScreen({this.showTiles = true, super.key});

  /// Tests disable the native map (platform views cannot render in tests).
  final bool showTiles;

  @override
  ConsumerState<SafetyMapScreen> createState() => _SafetyMapScreenState();
}

class _SafetyMapScreenState extends ConsumerState<SafetyMapScreen> with WidgetsBindingObserver {
  SafetyMapCamera? _camera;
  String? _selectedHavenId;
  String? _lastStyleJson;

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
    super.dispose();
  }

  void _retry() {
    if (widget.showTiles) ref.invalidate(mapStyleProvider(context.shakti.isDark));
    ref.read(mapControllerProvider.notifier).load();
  }

  void _onCamera(SafetyMapCamera camera) {
    final first = _camera == null;
    _camera = camera;
    if (first) camera.moveTo(ref.read(mapControllerProvider).center, zoom: 14);
  }

  Future<void> _recenter() async {
    final s = ref.read(mapControllerProvider);
    // Jump to the known position at once; refine when the fresh fix arrives.
    if (s.me != null) await _camera?.moveTo(s.me!);
    final point = await _controller.locate();
    if (!mounted || point == null) return;
    await _camera?.moveTo(point);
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
    setState(() => _selectedHavenId = h.id);
    _camera?.moveTo(h.point);
  }

  void _fitRoute() {
    final best = ref.read(mapControllerProvider).bestRoute;
    if (best != null && best.points.length > 1) {
      _camera?.fit(best.points, const EdgeInsets.fromLTRB(48, 160, 48, 320));
    }
  }

  Future<void> _walk(SafeHaven h) async {
    setState(() => _selectedHavenId = h.id);
    await ref.read(mapControllerProvider.notifier).walkTo(h);
    if (mounted) _fitRoute();
  }

  void _pickPlace(PlaceResult p) {
    ref.read(placeSearchControllerProvider.notifier).select(p);
    FocusManager.instance.primaryFocus?.unfocus();
    _camera?.moveTo(p.point);
  }

  Future<void> _walkToPlace(PlaceResult p) async {
    await ref.read(mapControllerProvider.notifier).walkToPlace(p);
    if (mounted) _fitRoute();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(mapControllerProvider);
    final search = ref.watch(placeSearchControllerProvider);
    final ctrl = ref.read(mapControllerProvider.notifier);
    ref.listen(mapControllerProvider.select((v) => v.me), (prev, next) {
      if (prev == null && next != null) _camera?.moveTo(next, zoom: 15);
    });

    final dark = context.shakti.isDark;
    final style = widget.showTiles ? ref.watch(mapStyleProvider(dark)) : null;
    // While the other appearance's style loads, keep showing the last one so
    // the map view is not torn down and rebuilt on a theme switch.
    final fresh = style?.value?.valueOrNull;
    if (fresh != null) _lastStyleJson = fresh;
    final styleJson = fresh ?? (style != null && style.isLoading ? _lastStyleJson : null);
    final tilesUnavailable = style != null && (style.hasError || style.value is Err);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _buildMap(s, search, styleJson)),
          // Top: title, search and filters over a scrim so they read against any tile.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              state: s,
              search: search,
              onToggle: ctrl.toggleFilter,
              onRetry: _retry,
              onPickPlace: _pickPlace,
              onWalkToPlace: _walkToPlace,
              tilesUnavailable: tilesUnavailable,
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
              onWalkSaved: _walkSaved,
              onShareEta: _shareEta,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(MapState s, PlaceSearchState search, String? styleJson) {
    if (styleJson == null) {
      // Tests, a style still loading, or no boundary-free style available.
      // Never fall back to an unfiltered basemap.
      return ColoredBox(color: context.shakti.bg);
    }
    return MapLibreSafetyMap(
      styleJson: styleJson,
      initialCenter: s.center,
      me: s.me,
      accuracyM: s.accuracyM,
      havens: s.visible,
      selectedHavenId: s.routeTarget?.id ?? _selectedHavenId,
      routes: s.routes,
      bestIndex: s.bestIndex,
      pin: search.selected,
      onReady: _onCamera,
      onHavenTap: _focus,
      savedPlaces: s.savedPlaces,
      onSavedPlaceTap: _walkSaved,
    );
  }

  Future<void> _walkSaved(SafePlace p) async {
    _camera?.moveTo(p.point);
    await ref.read(mapControllerProvider.notifier).walkToSaved(p);
    if (mounted) _fitRoute();
  }

  Future<void> _shareEta(SafePlace p) async {
    final eta = ref.read(mapControllerProvider).etaTo(p);
    final messenger = ScaffoldMessenger.of(context);
    if (eta == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Turn on location so Shakti can work out your ETA.')),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Share ETA to ${p.name}?'),
        content: Text(
          '${eta.estimated ? 'Roughly' : 'About'} ${eta.minutes} min on foot'
          '${eta.estimated ? ' (straight-line estimate; plan a route for a better one)' : ''}. '
          'Your active contacts get one SMS with your location.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send SMS')),
        ],
      ),
    );
    if (ok != true) return;
    final result = await ref
        .read(circleBroadcastProvider.notifier)
        .sendEta(placeName: p.name, minutes: eta.minutes, estimated: eta.estimated);
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          BroadcastSent(:final recipients) =>
            'ETA handed to SMS for $recipients ${recipients == 1 ? 'contact' : 'contacts'}.',
          BroadcastFailed(:final reason) => 'ETA not sent. $reason',
          _ => 'ETA not sent.',
        }),
      ),
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit();

  void _show(BuildContext context) {
    Widget link(String label, String url, IconData icon) => TextButton.icon(
      onPressed: () => launchUrl(Uri.parse(url)),
      icon: Icon(icon),
      label: Text(label),
    );
    showShaktiSheet<void>(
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
              link('© OpenFreeMap', MapBasemap.openFreeMapUrl, Icons.open_in_new_rounded),
              link('© OpenMapTiles', MapBasemap.openMapTilesUrl, Icons.open_in_new_rounded),
              link('© OpenStreetMap contributors', MapBasemap.osmCopyrightUrl, Icons.open_in_new_rounded),
              link('Search: Photon by komoot', MapBasemap.photonUrl, Icons.search_rounded),
              link('Routing: OSRM · FOSSGIS', MapBasemap.osrmAboutUrl, Icons.directions_walk_rounded),
              link('Report a map issue', MapBasemap.fixTheMapUrl, Icons.edit_location_alt_outlined),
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
      MapBasemap.attribution,
      style: Theme.of(context).textTheme.labelSmall,
    ),
  );
}

/// Place search: debounced input, then results, empty, offline or error.
class _SearchBox extends StatefulWidget {
  const _SearchBox({required this.state, required this.onPick, required this.onWalk});

  final PlaceSearchState state;
  final ValueChanged<PlaceResult> onPick;
  final ValueChanged<PlaceResult> onWalk;

  @override
  State<_SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<_SearchBox> {
  late final _text = TextEditingController(text: widget.state.query);

  @override
  void didUpdateWidget(_SearchBox old) {
    super.didUpdateWidget(old);
    if (widget.state.query != _text.text) {
      _text.value = TextEditingValue(
        text: widget.state.query,
        selection: TextSelection.collapsed(offset: widget.state.query.length),
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = widget.state;
    return Consumer(
      builder: (context, ref, _) {
        final ctrl = ref.read(placeSearchControllerProvider.notifier);
        Widget? panel;
        switch (s.phase) {
          case SearchPhase.idle:
            panel = null;
          case SearchPhase.loading:
            panel = Semantics(
              liveRegion: true,
              label: 'Searching',
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: ShaktiSpace.xs),
                child: LinearProgressIndicator(),
              ),
            );
          case SearchPhase.empty:
            panel = _SearchMessage(
              icon: Icons.search_off_rounded,
              text: 'No places found. Try a landmark, area or street name.',
            );
          case SearchPhase.offline:
            panel = _SearchMessage(
              icon: Icons.cloud_off_rounded,
              text: 'You are offline. Search needs internet; saved places below still work.',
            );
          case SearchPhase.error:
            panel = _SearchMessage(
              icon: Icons.error_outline_rounded,
              text: 'Search is unavailable right now.',
              action: TextButton(onPressed: ctrl.submit, child: const Text('Try again')),
            );
          case SearchPhase.results:
            panel = ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final p in s.results)
                    ListTile(
                      minTileHeight: ShaktiSize.minTap,
                      contentPadding: const EdgeInsets.symmetric(horizontal: ShaktiSpace.xs),
                      leading: const Icon(Icons.place_outlined),
                      title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: p.detail == null
                          ? null
                          : Text(p.detail!, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () => widget.onPick(p),
                    ),
                ],
              ),
            );
        }
        final selected = s.selected;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _text,
              onChanged: ctrl.onQueryChanged,
              onSubmitted: (_) => ctrl.submit(),
              textInputAction: TextInputAction.search,
              style: t.bodyLarge,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search a place or address',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: s.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: ctrl.clear,
                        icon: const Icon(Icons.close_rounded),
                      ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(ShaktiRadius.md)),
              ),
            ),
            ?panel,
            if (selected != null) ...[
              const SizedBox(height: ShaktiSpace.xxs),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: ShaktiSpace.xs,
                children: [
                  TextButton.icon(
                    onPressed: () => widget.onWalk(selected),
                    icon: const Icon(Icons.directions_walk_rounded, size: 20),
                    label: Text('Walk to ${selected.name}', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _SearchMessage extends StatelessWidget {
  const _SearchMessage({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: ShaktiSpace.xs),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.shakti.textMid),
          const SizedBox(width: ShaktiSpace.xs),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
          ?action,
        ],
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.state,
    required this.search,
    required this.onToggle,
    required this.onRetry,
    required this.onPickPlace,
    required this.onWalkToPlace,
    required this.tilesUnavailable,
  });

  final MapState state;
  final PlaceSearchState search;
  final ValueChanged<HavenCategory> onToggle;
  final VoidCallback onRetry;
  final ValueChanged<PlaceResult> onPickPlace;
  final ValueChanged<PlaceResult> onWalkToPlace;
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
                const SizedBox(height: ShaktiSpace.xs),
                _SearchBox(
                  state: search,
                  onPick: onPickPlace,
                  onWalk: onWalkToPlace,
                ),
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
                            : state.pack != null
                            ? 'Offline pack, updated ${SafetyPackPolicy.ageLabel(state.pack!.updatedAt, DateTime.now())}'
                            : 'Showing saved places',
                        wrap: true,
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
    required this.onWalkSaved,
    required this.onShareEta,
  });

  final ValueChanged<SafePlace> onWalkSaved;
  final ValueChanged<SafePlace> onShareEta;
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
            // Sheet glass without a backdrop filter: the pane is large and
            // moves with the map, so it keeps the veil, rim and shadow only.
            ShaktiGlass(
              style: GlassStyle.sheet.copyWith(backdrop: false),
              padding: EdgeInsets.zero,
              child: CustomScrollView(
                controller: scroll,
                slivers: [
                  const SliverToBoxAdapter(child: _Grabber()),
                  if (state.destination != null)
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
                  child: ShaktiGlass(
                    onTap: onRecenter,
                    style: GlassStyle.control,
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
      if (state.savedPlaces.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(ShaktiSpace.lg, ShaktiSpace.sm, ShaktiSpace.lg, ShaktiSpace.xs),
          sliver: SliverToBoxAdapter(
            child: Semantics(header: true, child: Text('Your places', style: t.titleMedium)),
          ),
        ),
        SliverList.separated(
          itemCount: state.savedPlaces.length,
          separatorBuilder: (_, _) => const SizedBox(height: ShaktiSpace.xs),
          itemBuilder: (context, i) {
            final p = state.savedPlaces[i];
            final eta = state.etaTo(p);
            return Padding(
              padding: ShaktiSpace.screen,
              child: ShaktiCard(
                key: ValueKey('saved-place-${p.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const GlassIcon(Icons.bookmark_rounded, size: 40),
                        const SizedBox(width: ShaktiSpace.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name, style: t.titleSmall),
                              if (eta != null)
                                Text(
                                  '${eta.estimated ? 'Roughly' : 'About'} ${eta.minutes} min walk',
                                  style: t.bodySmall,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: ShaktiSpace.xs),
                    Wrap(
                      spacing: ShaktiSpace.xs,
                      runSpacing: ShaktiSpace.xs,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => onWalkSaved(p),
                          icon: const Icon(Icons.directions_walk_rounded),
                          label: Text('Route to ${p.name}'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => onShareEta(p),
                          icon: const Icon(Icons.share_location_rounded),
                          label: const Text('Share ETA'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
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
    final target = state.destination!;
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
