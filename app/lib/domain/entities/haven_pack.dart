import 'geo_point.dart';

/// Metadata for the offline safety pack: the area whose police stations,
/// hospitals, 24/7 pharmacies and shelters were saved for use without data.
class HavenPack {
  const HavenPack({
    required this.center,
    required this.radiusM,
    required this.updatedAt,
    required this.count,
    this.label = '',
  });

  final GeoPoint center;
  final double radiusM;
  final DateTime updatedAt;

  /// Places saved in the last refresh.
  final int count;

  /// Area name when known (reverse geocoded), else empty.
  final String label;

  Map<String, Object?> toJson() => {
    'lat': center.lat,
    'lng': center.lng,
    'radiusM': radiusM,
    'updatedAt': updatedAt.toIso8601String(),
    'count': count,
    'label': label,
  };

  /// Tolerant decoder; null when the record is unusable.
  static HavenPack? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final lat = raw['lat'];
    final lng = raw['lng'];
    final radius = raw['radiusM'];
    final at = DateTime.tryParse('${raw['updatedAt']}');
    if (lat is! num || lng is! num || radius is! num || at == null) return null;
    final center = GeoPoint(lat.toDouble(), lng.toDouble());
    if (!center.isValid || radius <= 0) return null;
    final count = raw['count'];
    return HavenPack(
      center: center,
      radiusM: radius.toDouble(),
      updatedAt: at,
      count: count is int ? count : 0,
      label: raw['label'] is String ? raw['label'] as String : '',
    );
  }
}
