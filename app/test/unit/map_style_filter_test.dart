import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/domain/engines/map_style_filter.dart';

void main() {
  Map<String, Object?> layer(String id, [String? sourceLayer]) => {
    'id': id,
    'type': 'line',
    'source': 'openmaptiles',
    'source-layer': ?sourceLayer,
  };

  test('removes every layer drawn from the boundary source layer', () {
    final style = <String, Object?>{
      'version': 8,
      'name': 'Positron',
      'sources': {'openmaptiles': <String, Object?>{}},
      'glyphs': 'https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf',
      'layers': [
        {'id': 'background', 'type': 'background'},
        layer('water', 'water'),
        layer('highway_primary', 'transportation'),
        // Liberty, Positron and Dark name these differently.
        layer('boundary_3', 'boundary'),
        layer('boundary_country_z0-4', 'boundary'),
        layer('admin_sub', 'boundary'),
        layer('renamed-borders', 'boundary'),
        layer('boundary_disputed', 'boundary'),
        layer('place_city', 'place'),
      ],
    };
    final out = MapStyleFilter.stripBoundaries(style);
    expect(
      [for (final l in out['layers']! as List) (l as Map)['id']],
      ['background', 'water', 'highway_primary', 'place_city'],
    );
    expect(out['glyphs'], style['glyphs']);
    expect(out['sources'], style['sources']);
    expect((style['layers']! as List).length, 9, reason: 'input is not mutated');
  });

  test('boundary-looking ids are caught even without a source layer', () {
    expect(MapStyleFilter.isBoundaryLayer(layer('boundary_2')), isTrue);
    expect(MapStyleFilter.isBoundaryLayer(layer('osm-admin-line')), isTrue);
    expect(MapStyleFilter.isBoundaryLayer(layer('disputed_line')), isTrue);
    expect(MapStyleFilter.isBoundaryLayer(layer('road_label', 'transportation_name')), isFalse);
    expect(MapStyleFilter.isBoundaryLayer('not a layer'), isFalse);
    expect(
      MapStyleFilter.boundaryIds(['boundary_3', 'water', 'admin_sub', 42, 'highway']),
      ['boundary_3', 'admin_sub'],
    );
  });

  test('rejects anything that is not a style', () {
    expect(() => MapStyleFilter.stripBoundaries({'layers': <Object>[]}), throwsFormatException);
    expect(() => MapStyleFilter.stripBoundaries({'sources': <String, Object?>{}}), throwsFormatException);
  });
}
