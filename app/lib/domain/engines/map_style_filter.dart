/// Removes administrative boundary layers from a MapLibre style.
///
/// OpenStreetMap-derived styles draw boundaries as mapped on the ground, which
/// can differ from India's official depiction of its external boundaries, a
/// legal risk for an app published in India. Shakti only needs street-level
/// context, so every layer that draws from the OpenMapTiles `boundary` source
/// layer is dropped (country, state, disputed and maritime lines alike).
library;

abstract final class MapStyleFilter {
  /// OpenMapTiles schema source layer for administrative boundaries.
  static const boundarySourceLayer = 'boundary';

  /// Layer ids that look like boundaries even if a style renames the source.
  static final _boundaryId = RegExp(r'(^|[_\-:])(boundary|admin|disputed)', caseSensitive: false);

  /// True if [layer] (one entry of a style's `layers` array) draws boundaries.
  static bool isBoundaryLayer(Object? layer) {
    if (layer is! Map) return false;
    if (layer['source-layer'] == boundarySourceLayer) return true;
    final id = layer['id'];
    return id is String && _boundaryId.hasMatch(id);
  }

  /// A copy of [style] without boundary layers. Other keys are kept as is.
  /// Throws [FormatException] when [style] is not a MapLibre style object.
  static Map<String, Object?> stripBoundaries(Map<String, Object?> style) {
    final layers = style['layers'];
    if (layers is! List || style['sources'] is! Map) {
      throw const FormatException('Not a MapLibre style: missing layers or sources');
    }
    return {
      ...style,
      'layers': [
        for (final l in layers)
          if (!isBoundaryLayer(l)) l,
      ],
    };
  }

  /// Ids in [layerIds] that look like boundary layers, for hiding them on a
  /// live map as a second line of defence.
  static List<String> boundaryIds(Iterable<Object?> layerIds) => [
    for (final id in layerIds)
      if (id is String && _boundaryId.hasMatch(id)) id,
  ];
}
