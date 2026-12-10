import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/features/safety_map/application/place_search_controller.dart';

import '../fakes/fakes.dart';

void main() {
  late Fakes f;
  late ProviderContainer c;
  setUp(() {
    f = Fakes();
    c = ProviderContainer(overrides: f.overrides());
  });
  tearDown(() => c.dispose());

  PlaceSearchController ctrl() => c.read(placeSearchControllerProvider.notifier);
  PlaceSearchState state() => c.read(placeSearchControllerProvider);

  test('typing is debounced into a single search for the last text', () {
    fakeAsync((async) {
      ctrl().onQueryChanged('cub');
      async.elapse(const Duration(milliseconds: 200));
      ctrl().onQueryChanged('cubbo');
      async.elapse(const Duration(milliseconds: 200));
      ctrl().onQueryChanged('cubbon park');
      expect(state().phase, SearchPhase.loading);
      expect(f.search.calls, isEmpty);
      async.elapse(PlaceSearchController.debounce);
      async.flushMicrotasks();
      expect(f.search.calls.map((e) => e.$1), ['cubbon park']);
      expect(state().phase, SearchPhase.results);
      expect(state().results.single.name, 'Cubbon Park');
    });
  });

  test('short text clears results without searching', () {
    fakeAsync((async) {
      ctrl().onQueryChanged('cubbon');
      async.elapse(const Duration(seconds: 1));
      ctrl().onQueryChanged('cu');
      async.elapse(const Duration(seconds: 1));
      expect(state().phase, SearchPhase.idle);
      expect(state().results, isEmpty);
      expect(f.search.calls, hasLength(1));
    });
  });

  test('offline, empty and error are distinct states', () {
    fakeAsync((async) {
      f.connectivity.online = false;
      ctrl().onQueryChanged('cubbon park');
      async.elapse(const Duration(seconds: 1));
      expect(state().phase, SearchPhase.offline);
      expect(f.search.calls, isEmpty);

      f.connectivity.online = true;
      f.search.results = const [];
      ctrl().onQueryChanged('nowhere at all');
      async.elapse(const Duration(seconds: 1));
      expect(state().phase, SearchPhase.empty);

      f.search.error = 'down';
      ctrl().onQueryChanged('cubbon park again');
      async.elapse(const Duration(seconds: 1));
      expect(state().phase, SearchPhase.error);
    });
  });

  test('selecting a result pins it; clear resets everything', () {
    fakeAsync((async) {
      ctrl().onQueryChanged('cubbon park');
      async.elapse(const Duration(seconds: 1));
      final place = state().results.single;
      ctrl().select(place);
      expect(state().selected, place);
      expect(state().phase, SearchPhase.idle);
      expect(state().query, 'Cubbon Park');
      ctrl().clear();
      expect(state().selected, isNull);
      expect(state().query, isEmpty);
    });
  });
}
