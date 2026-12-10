import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/result.dart';
import '../../domain/engines/map_style_filter.dart';
import '../../domain/services/services.dart';
import 'overpass_haven_service.dart' show shaktiUserAgent;

/// OpenFreeMap vector basemap styles (no API key; OSM data under ODbL).
///
/// The style JSON is fetched here rather than handed to MapLibre as a URL so
/// that administrative boundary layers are removed before anything renders
/// ([MapStyleFilter]). There is deliberately no unfiltered fallback: if no
/// filtered style is available the map shows its "tiles unavailable" state.
/// The last good filtered style is kept in memory and, when [cacheDir] is
/// given, on disk for use offline. Never throws.
class OpenFreeMapStyleService implements MapStyleService {
  OpenFreeMapStyleService({Dio? dio, this.cacheDir})
    : _dio = dio ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 6)));

  static const base = 'https://tiles.openfreemap.org/styles';
  static const lightStyle = 'positron';
  static const darkStyle = 'dark';

  static String urlFor({required bool dark}) => '$base/${dark ? darkStyle : lightStyle}';

  final Dio _dio;
  final Future<Directory> Function()? cacheDir;
  final _memory = <bool, String>{};
  final _pending = <bool, Future<Result<String>>>{};

  @override
  Future<Result<String>> style({required bool dark}) {
    final hit = _memory[dark];
    if (hit != null) return Future.value(Ok(hit));
    // Block body: whenComplete would otherwise await the removed future, itself.
    return _pending[dark] ??= _load(dark).whenComplete(() {
      _pending.remove(dark);
    });
  }

  Future<Result<String>> _load(bool dark) async {
    try {
      final res = await _dio.get<Object?>(
        urlFor(dark: dark),
        options: Options(
          responseType: ResponseType.json,
          headers: {'User-Agent': shaktiUserAgent},
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      final filtered = filter(res.data);
      _memory[dark] = filtered;
      await _writeDisk(dark, filtered);
      return Ok(filtered);
    } catch (e) {
      final saved = await _readDisk(dark);
      if (saved != null) {
        _memory[dark] = saved;
        return Ok(saved);
      }
      return Err('Map style could not load', e);
    }
  }

  /// Decodes [data] (a style map or its JSON text), removes boundary layers
  /// and returns the style as JSON text. Throws [FormatException] on anything
  /// that is not a MapLibre style.
  static String filter(Object? data) {
    final decoded = data is String ? jsonDecode(data) : data;
    if (decoded is! Map) throw const FormatException('Style is not a JSON object');
    return jsonEncode(MapStyleFilter.stripBoundaries(decoded.cast<String, Object?>()));
  }

  Future<File?> _file(bool dark) async {
    final dir = cacheDir;
    if (dir == null) return null;
    return File('${(await dir()).path}${Platform.pathSeparator}map_style_${dark ? 'dark' : 'light'}.json');
  }

  Future<void> _writeDisk(bool dark, String json) async {
    try {
      await (await _file(dark))?.writeAsString(json, flush: true);
    } catch (_) {}
  }

  Future<String?> _readDisk(bool dark) async {
    try {
      final f = await _file(dark);
      if (f == null || !await f.exists()) return null;
      // Re-filter on read so an old cache can never bring boundaries back.
      return filter(await f.readAsString());
    } catch (_) {
      return null;
    }
  }
}
