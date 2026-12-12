import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/engines/map_style_filter.dart';
import '../../../domain/engines/proximity.dart';
import '../../../domain/entities/entities.dart';
import 'haven_style.dart';

/// Camera commands the safety map screen needs, free of map-library types.
abstract interface class SafetyMapCamera {
  Future<void> moveTo(GeoPoint p, {double zoom = 16});
  Future<void> fit(List<GeoPoint> points, EdgeInsets padding);
}

/// Thin wrapper around MapLibre: draws the basemap style it is given plus
/// Shakti's own overlays (accuracy area, routes, havens, a searched place and
/// the user's position) as GeoJSON layers. All state lives in the caller.
///
/// A platform view has no semantics of its own; screen readers get a summary
/// here and the full, labelled list in the places sheet.
class MapLibreSafetyMap extends StatefulWidget {
  const MapLibreSafetyMap({
    required this.styleJson,
    required this.initialCenter,
    required this.havens,
    required this.routes,
    required this.bestIndex,
    required this.onReady,
    required this.onHavenTap,
    this.me,
    this.accuracyM,
    this.selectedHavenId,
    this.pin,
    this.savedPlaces = const [],
    this.onSavedPlaceTap,
    super.key,
  });

  /// The user's own places (Home, College, Work), drawn as hexagons.
  final List<SafePlace> savedPlaces;
  final ValueChanged<SafePlace>? onSavedPlaceTap;

  /// MapLibre style JSON with boundary layers already removed.
  final String styleJson;
  final GeoPoint initialCenter;
  final GeoPoint? me;
  final double? accuracyM;
  final List<SafeHaven> havens;
  final String? selectedHavenId;
  final List<WalkRoute> routes;
  final int bestIndex;
  final PlaceResult? pin;
  final ValueChanged<SafetyMapCamera> onReady;
  final ValueChanged<SafeHaven> onHavenTap;

  @override
  State<MapLibreSafetyMap> createState() => _MapLibreSafetyMapState();
}

const _accuracySrc = 'shakti-accuracy';
const _routesSrc = 'shakti-routes';
const _havensSrc = 'shakti-havens';
const _pinSrc = 'shakti-pin';
const _meSrc = 'shakti-me';
const _havenLayer = 'shakti-havens-symbols';
const _pinImage = 'shakti-pin';
const _savedSrc = 'shakti-saved';
const _savedLayer = 'shakti-saved-symbols';
const _savedImage = 'shakti-saved';
String _havenImage(HavenCategory c) => 'shakti-haven-${c.name}';

const _emptyCollection = <String, dynamic>{'type': 'FeatureCollection', 'features': <Object>[]};

String _css(Color c) =>
    'rgba(${(c.r * 255).round()},${(c.g * 255).round()},${(c.b * 255).round()},${c.a.toStringAsFixed(3)})';

List<double> _lngLat(GeoPoint p) => [p.lng, p.lat];

class _MapLibreSafetyMapState extends State<MapLibreSafetyMap> implements SafetyMapCamera {
  MapLibreMapController? _map;
  bool _styleReady = false;
  int _styleEpoch = 0;
  Future<void> _queue = Future.value();

  // Last data pushed to each source, to skip redundant platform calls.
  Object? _sentAccuracy;
  Object? _sentRoutes;
  Object? _sentHavens;
  Object? _sentPin;
  Object? _sentMe;
  Object? _sentSaved;

  void _enqueue(Future<void> Function() job) {
    _queue = _queue.then((_) => job()).catchError((Object _) {});
  }

  @override
  void didUpdateWidget(MapLibreSafetyMap old) {
    super.didUpdateWidget(old);
    if (old.styleJson != widget.styleJson) {
      // MapLibre drops custom sources, layers and images on a style change;
      // everything is re-added from the next style-loaded callback.
      _styleReady = false;
      _styleEpoch++;
      _forgetSent();
      return;
    }
    _pushData();
  }

  void _forgetSent() {
    _sentAccuracy = _sentRoutes = _sentHavens = _sentPin = _sentMe = _sentSaved = null;
  }

  void _onMapCreated(MapLibreMapController c) {
    _map = c;
    c.onFeatureTapped.add(_onFeatureTap);
    // Camera commands do not need a loaded style; hand them over at once so
    // locate-me works even if an overlay later fails to install.
    widget.onReady(this);
  }

  void _onFeatureTap(math.Point<double> _, LatLng _, String id, String layerId, Annotation? _) {
    if (layerId == _savedLayer) {
      for (final p in widget.savedPlaces) {
        if (p.id == id) {
          widget.onSavedPlaceTap?.call(p);
          return;
        }
      }
      return;
    }
    if (layerId != _havenLayer) return;
    for (final h in widget.havens) {
      if (h.id == id) {
        widget.onHavenTap(h);
        return;
      }
    }
  }

  void _onStyleLoaded() {
    if (!mounted) return;
    final epoch = _styleEpoch;
    _styleReady = false;
    _forgetSent();
    final colors = context.shakti;
    final categoryColors = {for (final c in HavenCategory.values) c: c.color(context)};
    final ratio = MediaQuery.devicePixelRatioOf(context);
    _enqueue(() async {
      final map = _map;
      if (map == null || !mounted || epoch != _styleEpoch) return;
      await _hideBoundaries(map);
      await _addImages(map, colors, categoryColors, ratio);
      await _addLayers(map, colors);
      if (!mounted || epoch != _styleEpoch) return;
      _styleReady = true;
      _pushData();
    });
  }

  /// Second line of defence: the style was already filtered, but hide any
  /// boundary-looking layer that still exists.
  Future<void> _hideBoundaries(MapLibreMapController map) async {
    try {
      for (final id in MapStyleFilter.boundaryIds(await map.getLayerIds())) {
        await map.setLayerVisibility(id, false);
      }
    } catch (_) {}
  }

  Future<void> _addImages(
    MapLibreMapController map,
    ShaktiPalette colors,
    Map<HavenCategory, Color> categoryColors,
    double ratio,
  ) async {
    for (final c in HavenCategory.values) {
      final png = await _renderMarker(
        size: 40,
        ratio: ratio,
        shape: c,
        fill: colors.surface,
        stroke: categoryColors[c]!,
        icon: c.icon,
      );
      if (png != null) await _step(map.addImage(_havenImage(c), png, false, ratio));
    }
    final pin = await _renderMarker(
      size: 40,
      ratio: ratio,
      fill: colors.accent,
      stroke: colors.surface,
      icon: Icons.place_rounded,
      iconColor: colors.onAccent,
    );
    if (pin != null) await _step(map.addImage(_pinImage, pin, false, ratio));
    final saved = await _renderMarker(
      size: 40,
      ratio: ratio,
      fill: colors.accent,
      stroke: colors.surface,
      icon: Icons.bookmark_rounded,
      iconColor: colors.onAccent,
      hexagon: true,
    );
    if (saved != null) await _step(map.addImage(_savedImage, saved, false, ratio));
  }

  /// One overlay step; a failure (or an already-present source) must not
  /// stop the remaining overlays from being installed.
  static Future<void> _step(Future<void> call) async {
    try {
      await call;
    } catch (_) {}
  }

  Future<void> _addLayers(MapLibreMapController map, ShaktiPalette colors) async {
    for (final src in [_accuracySrc, _routesSrc, _pinSrc, _meSrc]) {
      await _step(map.addGeoJsonSource(src, _emptyCollection));
    }
    await _step(map.addGeoJsonSource(_havensSrc, _emptyCollection, promoteId: 'id'));
    await _step(map.addGeoJsonSource(_savedSrc, _emptyCollection, promoteId: 'id'));
    await _step(map.addFillLayer(
      _accuracySrc,
      'shakti-accuracy-fill',
      FillLayerProperties(fillColor: _css(colors.info), fillOpacity: 0.12),
      enableInteraction: false,
    ));
    await _step(map.addLineLayer(
      _accuracySrc,
      'shakti-accuracy-line',
      LineLayerProperties(lineColor: _css(colors.info), lineOpacity: 0.5, lineWidth: 1),
      enableInteraction: false,
    ));
    await _step(map.addLineLayer(
      _routesSrc,
      'shakti-route-alt',
      LineLayerProperties(
        lineColor: _css(colors.textLo),
        lineOpacity: 0.45,
        lineWidth: 4,
        lineJoin: 'round',
        lineCap: 'round',
      ),
      filter: ['==', ['get', 'best'], false],
      enableInteraction: false,
    ));
    await _step(map.addLineLayer(
      _routesSrc,
      'shakti-route-casing',
      LineLayerProperties(lineColor: _css(colors.bg), lineWidth: 11, lineJoin: 'round', lineCap: 'round'),
      filter: ['==', ['get', 'best'], true],
      enableInteraction: false,
    ));
    await _step(map.addLineLayer(
      _routesSrc,
      'shakti-route-best',
      LineLayerProperties(lineColor: _css(colors.safe), lineWidth: 7, lineJoin: 'round', lineCap: 'round'),
      filter: ['==', ['get', 'best'], true],
      enableInteraction: false,
    ));
    await _step(map.addSymbolLayer(
      _havensSrc,
      _havenLayer,
      const SymbolLayerProperties(
        iconImage: ['get', 'img'],
        iconSize: [
          'case',
          ['==', ['get', 'sel'], true],
          1.3,
          1.0,
        ],
        symbolSortKey: [
          'case',
          ['==', ['get', 'sel'], true],
          1,
          0,
        ],
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
    ));
    await _step(map.addSymbolLayer(
      _savedSrc,
      _savedLayer,
      const SymbolLayerProperties(
        iconImage: _savedImage,
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
    ));
    await _step(map.addSymbolLayer(
      _pinSrc,
      'shakti-pin-symbol',
      const SymbolLayerProperties(
        iconImage: _pinImage,
        iconAnchor: 'bottom',
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
      enableInteraction: false,
    ));
    await _step(map.addCircleLayer(
      _meSrc,
      'shakti-me-dot',
      CircleLayerProperties(
        circleRadius: 8,
        circleColor: _css(colors.info),
        circleStrokeWidth: 3,
        circleStrokeColor: _css(colors.surface),
      ),
      enableInteraction: false,
    ));
  }

  Map<String, dynamic> _collection(List<Map<String, dynamic>> features) => {
    'type': 'FeatureCollection',
    'features': features,
  };

  void _pushData() {
    if (!_styleReady) return;
    final w = widget;
    final accuracyKey = (w.me, w.accuracyM);
    final routesKey = (w.routes, w.bestIndex);
    final havensKey = (w.havens, w.selectedHavenId);
    final pinKey = w.pin;
    final meKey = w.me;
    final epoch = _styleEpoch;

    void push(String src, Map<String, dynamic> Function() data) => _enqueue(() async {
      final map = _map;
      if (map == null || !_styleReady || epoch != _styleEpoch) return;
      await map.setGeoJsonSource(src, data());
    });

    if (accuracyKey != _sentAccuracy) {
      _sentAccuracy = accuracyKey;
      push(_accuracySrc, () {
        final me = w.me;
        final a = w.accuracyM ?? 0;
        if (me == null || a <= 0) return _emptyCollection;
        return _collection([
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {
              'type': 'Polygon',
              'coordinates': [
                [for (final p in Proximity.circle(me, a.clamp(5.0, 5000.0))) _lngLat(p)],
              ],
            },
          },
        ]);
      });
    }
    if (!_sameRoutes(routesKey, _sentRoutes)) {
      _sentRoutes = routesKey;
      push(
        _routesSrc,
        () => _collection([
          // Alternatives first so the best route is drawn on top.
          for (var i = 0; i < w.routes.length; i++)
            if (i != w.bestIndex) _line(w.routes[i], best: false),
          if (w.bestIndex >= 0 && w.bestIndex < w.routes.length) _line(w.routes[w.bestIndex], best: true),
        ]),
      );
    }
    if (!_sameHavens(havensKey, _sentHavens)) {
      _sentHavens = havensKey;
      push(
        _havensSrc,
        () => _collection([
          for (final h in w.havens)
            {
              'type': 'Feature',
              'id': h.id,
              'properties': {
                'id': h.id,
                'img': _havenImage(h.category),
                'sel': h.id == w.selectedHavenId,
              },
              'geometry': {'type': 'Point', 'coordinates': _lngLat(h.point)},
            },
        ]),
      );
    }
    final savedKey = w.savedPlaces;
    if (!identical(savedKey, _sentSaved)) {
      _sentSaved = savedKey;
      push(
        _savedSrc,
        () => _collection([
          for (final p in w.savedPlaces)
            {
              'type': 'Feature',
              'id': p.id,
              'properties': {'id': p.id},
              'geometry': {'type': 'Point', 'coordinates': _lngLat(p.point)},
            },
        ]),
      );
    }
    if (pinKey != _sentPin) {
      _sentPin = pinKey;
      push(_pinSrc, () => _point(w.pin?.point));
    }
    if (meKey != _sentMe) {
      _sentMe = meKey;
      push(_meSrc, () => _point(w.me));
    }
  }

  static bool _sameRoutes(Object? a, Object? b) {
    if (a is! (List<WalkRoute>, int) || b is! (List<WalkRoute>, int)) return false;
    return identical(a.$1, b.$1) && a.$2 == b.$2;
  }

  static bool _sameHavens(Object? a, Object? b) {
    if (a is! (List<SafeHaven>, String?) || b is! (List<SafeHaven>, String?)) return false;
    return a.$2 == b.$2 && a.$1.length == b.$1.length && Iterable.generate(a.$1.length).every((i) => a.$1[i] == b.$1[i]);
  }

  Map<String, dynamic> _point(GeoPoint? p) => p == null
      ? _emptyCollection
      : _collection([
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {'type': 'Point', 'coordinates': _lngLat(p)},
          },
        ]);

  Map<String, dynamic> _line(WalkRoute r, {required bool best}) => {
    'type': 'Feature',
    'properties': {'best': best},
    'geometry': {
      'type': 'LineString',
      'coordinates': [for (final p in r.points) _lngLat(p)],
    },
  };

  bool get _reduced => mounted && ShaktiMotion.reduced(context);

  @override
  Future<void> moveTo(GeoPoint p, {double zoom = 16}) async {
    final map = _map;
    if (map == null) return;
    final update = CameraUpdate.newLatLngZoom(LatLng(p.lat, p.lng), zoom);
    try {
      if (_reduced) {
        await map.moveCamera(update);
      } else {
        await map.animateCamera(update, duration: ShaktiMotion.slow);
      }
    } catch (_) {}
  }

  @override
  Future<void> fit(List<GeoPoint> points, EdgeInsets padding) async {
    final map = _map;
    if (map == null || points.isEmpty) return;
    var s = points.first.lat, n = s, w = points.first.lng, e = w;
    for (final p in points) {
      s = math.min(s, p.lat);
      n = math.max(n, p.lat);
      w = math.min(w, p.lng);
      e = math.max(e, p.lng);
    }
    final update = CameraUpdate.newLatLngBounds(
      LatLngBounds(southwest: LatLng(s, w), northeast: LatLng(n, e)),
      left: padding.left,
      top: padding.top,
      right: padding.right,
      bottom: padding.bottom,
    );
    try {
      if (_reduced) {
        await map.moveCamera(update);
      } else {
        await map.animateCamera(update, duration: ShaktiMotion.slow);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _map?.onFeatureTapped.remove(_onFeatureTap);
    _map = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Map of nearby safe places. The list of places below has the same places with directions.',
      child: MapLibreMap(
        styleString: widget.styleJson,
        initialCameraPosition: CameraPosition(
          target: LatLng(widget.initialCenter.lat, widget.initialCenter.lng),
          zoom: 14,
        ),
        onMapCreated: _onMapCreated,
        onStyleLoadedCallback: _onStyleLoaded,
        // The credit is drawn by the screen as always-visible text; the native
        // button would sit under the places sheet.
        attributionEnabled: false,
        logoEnabled: false,
        compassEnabled: false,
        rotateGesturesEnabled: false,
        tiltGesturesEnabled: false,
        minMaxZoomPreference: const MinMaxZoomPreference(3, 19),
        foregroundLoadColor: context.shakti.bg,
      ),
    );
  }
}

/// Draws a marker: a category-specific outline shape (police square, hospital
/// circle, pharmacy diamond, shelter house) with the category icon inside, so
/// a place type is never told by colour alone. With no [shape], a round pin.
Future<Uint8List?> _renderMarker({
  required double size,
  required double ratio,
  required Color fill,
  required Color stroke,
  required IconData icon,
  HavenCategory? shape,
  Color? iconColor,
  bool hexagon = false,
}) async {
  try {
    final px = size * ratio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);
    final fillPaint = Paint()..color = fill;
    final strokePaint = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;
    const inset = 3.0;
    final r = Rect.fromLTWH(inset, inset, size - 2 * inset, size - 2 * inset);
    Path path;
    switch (shape) {
      case HavenCategory.police:
        path = Path()..addRRect(RRect.fromRectAndRadius(r.deflate(2), const Radius.circular(7)));
      case HavenCategory.hospital || null:
        path = Path()..addOval(r);
      case HavenCategory.pharmacy:
        path = Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.center.dy)
          ..lineTo(r.center.dx, r.bottom)
          ..lineTo(r.left, r.center.dy)
          ..close();
      case HavenCategory.shelter:
        final roof = r.top + r.height * 0.38;
        path = Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, roof)
          ..lineTo(r.right - 2, r.bottom)
          ..lineTo(r.left + 2, r.bottom)
          ..lineTo(r.left, roof)
          ..close();
    }
    if (hexagon) {
      // The user's own places: a solid hexagon, unlike any haven shape.
      path = Path();
      for (var i = 0; i < 6; i++) {
        final a = math.pi / 6 + i * math.pi / 3;
        final pt = Offset(r.center.dx + r.width / 2 * math.cos(a), r.center.dy + r.height / 2 * math.sin(a));
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
    }
    canvas
      ..drawPath(path, fillPaint)
      ..drawPath(path, strokePaint);
    final glyph = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: shape == HavenCategory.pharmacy ? 16 : 20,
          color: iconColor ?? stroke,
        ),
      ),
    )..layout();
    final dy = shape == HavenCategory.shelter ? 3.0 : 0.0;
    glyph.paint(canvas, Offset((size - glyph.width) / 2, (size - glyph.height) / 2 + dy));
    final image = await recorder.endRecording().toImage(px.ceil(), px.ceil());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}
