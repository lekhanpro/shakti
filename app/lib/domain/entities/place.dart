import 'geo_point.dart';

/// A searchable place (address, landmark, street) returned by forward
/// geocoding. Unlike [SafeHaven] it carries no safety meaning.
class PlaceResult {
  const PlaceResult({required this.id, required this.name, required this.point, this.detail});

  /// Provider-scoped id, e.g. `osm:N123`.
  final String id;
  final String name;

  /// Locality, city and state, comma separated. May be null.
  final String? detail;
  final GeoPoint point;

  @override
  bool operator ==(Object other) => other is PlaceResult && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
