import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/result.dart';
import 'package:shakti/data/remote/openfreemap_style_service.dart';
import 'package:shakti/data/remote/photon_search_service.dart';
import 'package:shakti/domain/entities/entities.dart';

import 'remote_test.dart' show FakeAdapter, dioWith, json;

const _photonFixture = {
  'type': 'FeatureCollection',
  'features': [
    {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [77.5929, 12.9763],
      },
      'properties': {
        'osm_type': 'W',
        'osm_id': 42,
        'name': 'Cubbon Park',
        'city': 'Bengaluru',
        'state': 'Karnataka',
      },
    },
    {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [77.6, 12.97],
      },
      'properties': {
        'osm_type': 'N',
        'osm_id': 7,
        'street': 'MG Road',
        'housenumber': '12',
        'city': 'Bengaluru',
      },
    },
    // Duplicate, malformed and nameless features are skipped.
    {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [77.5929, 12.9763],
      },
      'properties': {'osm_type': 'W', 'osm_id': 42, 'name': 'Cubbon Park'},
    },
    {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': ['x'],
      },
      'properties': {'name': 'Broken'},
    },
    {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [77.6, 12.9],
      },
      'properties': {'osm_type': 'N', 'osm_id': 8},
    },
  ],
};

const _style = {
  'version': 8,
  'sources': {
    'openmaptiles': {'type': 'vector', 'url': 'https://tiles.openfreemap.org/planet'},
  },
  'layers': [
    {'id': 'background', 'type': 'background'},
    {'id': 'road', 'type': 'line', 'source': 'openmaptiles', 'source-layer': 'transportation'},
    {'id': 'boundary_2', 'type': 'line', 'source': 'openmaptiles', 'source-layer': 'boundary'},
    {'id': 'boundary_disputed', 'type': 'line', 'source': 'openmaptiles', 'source-layer': 'boundary'},
  ],
};

void main() {
  group('PhotonSearchService', () {
    test('sends query, location bias and User-Agent; parses places', () async {
      final a = FakeAdapter((o, _) => json(_photonFixture));
      final res = await PhotonSearchService(
        dio: dioWith(a),
      ).search('  cubbon   park ', near: const GeoPoint(12.97161, 77.59461));
      final places = res.valueOrNull!;
      expect(places, hasLength(2));
      expect(places.first.name, 'Cubbon Park');
      expect(places.first.detail, 'Bengaluru, Karnataka');
      expect(places.first.point, const GeoPoint(12.9763, 77.5929));
      expect(places.first.id, 'osm:W42');
      expect(places[1].name, 'MG Road 12');
      expect(places[1].detail, 'Bengaluru');
      final req = a.requests.single;
      expect(req.uri.host, 'photon.komoot.io');
      expect(req.uri.queryParameters['q'], 'cubbon park');
      expect(req.uri.queryParameters['lat'], '12.9716');
      expect(req.uri.queryParameters['lon'], '77.5946');
      expect(req.uri.queryParameters['limit'], '8');
      expect(req.headers['User-Agent'], contains('Shakti'));
    });

    test('short queries never hit the network', () async {
      final a = FakeAdapter((o, _) => json(_photonFixture));
      final res = await PhotonSearchService(dio: dioWith(a)).search(' ab ');
      expect(res.valueOrNull, isEmpty);
      expect(a.requests, isEmpty);
    });

    test('repeated queries are served from the cache', () async {
      final a = FakeAdapter((o, _) => json(_photonFixture));
      final service = PhotonSearchService(dio: dioWith(a));
      await service.search('Cubbon Park');
      final again = await service.search('cubbon park');
      expect(again.valueOrNull, hasLength(2));
      expect(a.requests, hasLength(1));
    });

    test('empty answer is Ok and empty; HTTP failure is Err', () async {
      final empty = await PhotonSearchService(
        dio: dioWith(FakeAdapter((o, _) => json({'type': 'FeatureCollection', 'features': <Object>[]}))),
      ).search('nowhere at all');
      expect(empty.valueOrNull, isEmpty);
      final failed = await PhotonSearchService(
        dio: dioWith(FakeAdapter((o, _) => ResponseBody.fromString('busy', 503))),
      ).search('cubbon park');
      expect(failed, isA<Err<List<PlaceResult>>>());
      expect(PhotonSearchService.parse(['not', 'a', 'map']), isEmpty);
    });

    test('a newer query supersedes older ones still waiting for their slot', () async {
      final a = FakeAdapter((o, _) => json(_photonFixture));
      final service = PhotonSearchService(dio: dioWith(a));
      final first = service.search('cubbon park');
      final second = service.search('cubbon park road');
      final third = service.search('cubbon park road east');
      expect(await first, isA<Err<List<PlaceResult>>>());
      expect(await second, isA<Err<List<PlaceResult>>>());
      expect((await third).isOk, isTrue);
      expect(a.requests.map((r) => r.uri.queryParameters['q']), ['cubbon park road east']);
    });
  });

  group('OpenFreeMapStyleService', () {
    test('fetches with a User-Agent and returns style JSON without boundaries', () async {
      final a = FakeAdapter((o, _) => json(_style));
      final service = OpenFreeMapStyleService(dio: dioWith(a));
      final res = await service.style(dark: false);
      final decoded = jsonDecode(res.valueOrNull!) as Map<String, dynamic>;
      expect([for (final l in decoded['layers'] as List) (l as Map)['id']], ['background', 'road']);
      expect(decoded['sources'], _style['sources']);
      expect(a.requests.single.uri.toString(), OpenFreeMapStyleService.urlFor(dark: false));
      expect(a.requests.single.headers['User-Agent'], contains('Shakti'));
      await service.style(dark: false);
      expect(a.requests, hasLength(1), reason: 'cached in memory');
      await service.style(dark: true);
      expect(a.requests.last.uri.toString(), OpenFreeMapStyleService.urlFor(dark: true));
    });

    test('never falls back to an unfiltered style', () async {
      final failing = OpenFreeMapStyleService(
        dio: dioWith(FakeAdapter((o, _) => ResponseBody.fromString('down', 502))),
      );
      expect(await failing.style(dark: false), isA<Err<String>>());
      final notStyle = OpenFreeMapStyleService(dio: dioWith(FakeAdapter((o, _) => json({'hello': 'world'}))));
      expect(await notStyle.style(dark: true), isA<Err<String>>());
    });

    test('uses the last good filtered style from disk when offline', () async {
      final dir = await Directory.systemTemp.createTemp('shakti_style');
      addTearDown(() => dir.delete(recursive: true));
      final online = OpenFreeMapStyleService(
        dio: dioWith(FakeAdapter((o, _) => json(_style))),
        cacheDir: () async => dir,
      );
      expect((await online.style(dark: true)).isOk, isTrue);
      final offline = OpenFreeMapStyleService(
        dio: dioWith(FakeAdapter((o, _) => ResponseBody.fromString('', 503))),
        cacheDir: () async => dir,
      );
      final res = await offline.style(dark: true);
      expect(res.valueOrNull, isNot(contains('"boundary"')));
      expect(res.valueOrNull, contains('transportation'));
    });
  });
}
