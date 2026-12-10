import 'package:dio/dio.dart';

import '../../core/result.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/services.dart';
import 'overpass_haven_service.dart' show shaktiUserAgent;
import 'public_request_gate.dart';

/// Forward geocoding via komoot's public Photon instance (OSM data, ODbL).
///
/// The public instance is for light use only, so requests are serialized at
/// most one per second, a newer query cancels an older one still waiting or
/// in flight, and answers are cached in memory. Callers debounce typing.
/// Never throws.
class PhotonSearchService implements SearchService {
  PhotonSearchService({Dio? dio, this.endpoint = defaultEndpoint})
    : _dio = dio ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 5)));

  static const defaultEndpoint = 'https://photon.komoot.io/api/';
  static const minQueryLength = 3;
  static const limit = 8;

  final Dio _dio;
  final String endpoint;
  final _gate = PublicRequestGate();
  final _cache = <String, List<PlaceResult>>{};
  int _generation = 0;
  CancelToken? _inFlight;

  static String _key(String q, GeoPoint? near) =>
      '${q.toLowerCase()}|${near == null ? '' : '${near.lat.toStringAsFixed(2)},${near.lng.toStringAsFixed(2)}'}';

  @override
  Future<Result<List<PlaceResult>>> search(String query, {GeoPoint? near}) async {
    final q = query.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (q.length < minQueryLength) return const Ok([]);
    final key = _key(q, near);
    final hit = _cache[key];
    if (hit != null) return Ok(hit);

    final generation = ++_generation;
    _inFlight?.cancel('superseded');
    final token = _inFlight = CancelToken();
    try {
      return await _gate.run(() async {
        // A newer query arrived while this one waited for its slot.
        if (generation != _generation) return const Err<List<PlaceResult>>('Superseded');
        final res = await _dio.get<Object?>(
          endpoint,
          cancelToken: token,
          queryParameters: {
            'q': q,
            'limit': limit,
            'lang': 'en',
            if (near != null && near.isValid) ...{
              'lat': near.lat.toStringAsFixed(4),
              'lon': near.lng.toStringAsFixed(4),
            },
          },
          options: Options(
            responseType: ResponseType.json,
            headers: {'User-Agent': shaktiUserAgent},
            receiveTimeout: const Duration(seconds: 8),
            sendTimeout: const Duration(seconds: 8),
          ),
        );
        final places = parse(res.data);
        if (_cache.length >= 64) _cache.remove(_cache.keys.first);
        _cache[key] = places;
        return Ok(places);
      });
    } catch (e) {
      return Err('Search is unavailable right now', e);
    } finally {
      if (identical(_inFlight, token)) _inFlight = null;
    }
  }

  /// Parses a Photon GeoJSON FeatureCollection. Skips malformed features and
  /// duplicates.
  static List<PlaceResult> parse(Object? data) {
    if (data is! Map) return const [];
    final features = data['features'];
    if (features is! List) return const [];
    final out = <PlaceResult>[];
    final seen = <String>{};
    for (final f in features) {
      if (f is! Map) continue;
      final geometry = f['geometry'];
      final props = f['properties'];
      if (geometry is! Map || props is! Map) continue;
      final coords = geometry['coordinates'];
      if (coords is! List || coords.length < 2) continue;
      final lng = coords[0];
      final lat = coords[1];
      if (lat is! num || lng is! num) continue;
      final point = GeoPoint(lat.toDouble(), lng.toDouble());
      if (!point.isValid) continue;

      String? s(String k) {
        final v = props[k];
        return v is String && v.trim().isNotEmpty ? v.trim() : null;
      }

      final street = [s('street'), s('housenumber')].whereType<String>().join(' ');
      final name = s('name') ?? (street.isEmpty ? null : street);
      if (name == null) continue;
      final id = 'osm:${s('osm_type') ?? '?'}${props['osm_id'] ?? '${lat}_$lng'}';
      if (!seen.add(id)) continue;
      final parts = <String>[];
      for (final p in [
        if (s('name') != null && street.isNotEmpty) street,
        s('locality'),
        s('district'),
        s('city'),
        s('state'),
      ]) {
        if (p != null && p != name && !parts.contains(p)) parts.add(p);
      }
      out.add(
        PlaceResult(
          id: id,
          name: name.length > 120 ? name.substring(0, 120) : name,
          detail: parts.isEmpty ? null : parts.join(', '),
          point: point,
        ),
      );
    }
    return out;
  }
}
