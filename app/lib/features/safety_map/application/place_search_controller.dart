import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/result.dart';
import '../../../domain/entities/entities.dart';
import 'map_controller.dart';

enum SearchPhase { idle, loading, results, empty, offline, error }

class PlaceSearchState {
  const PlaceSearchState({
    this.query = '',
    this.phase = SearchPhase.idle,
    this.results = const [],
    this.selected,
  });

  final String query;
  final SearchPhase phase;
  final List<PlaceResult> results;

  /// The result the user picked; shown as a pin on the map.
  final PlaceResult? selected;

  PlaceSearchState copyWith({
    String? query,
    SearchPhase? phase,
    List<PlaceResult>? results,
    PlaceResult? selected,
    bool clearSelected = false,
  }) => PlaceSearchState(
    query: query ?? this.query,
    phase: phase ?? this.phase,
    results: results ?? this.results,
    selected: clearSelected ? null : (selected ?? this.selected),
  );
}

/// Search-as-you-type for places. Input is debounced so the shared public
/// geocoder sees at most one request per pause in typing; answers to older
/// queries are dropped.
class PlaceSearchController extends Notifier<PlaceSearchState> {
  static const debounce = Duration(milliseconds: 450);
  static const minLength = 3;

  Timer? _timer;
  int _version = 0;

  @override
  PlaceSearchState build() {
    ref.onDispose(() => _timer?.cancel());
    return const PlaceSearchState();
  }

  void onQueryChanged(String text) {
    _timer?.cancel();
    final q = text.trim();
    final version = ++_version;
    if (q.length < minLength) {
      state = state.copyWith(query: text, phase: SearchPhase.idle, results: const []);
      return;
    }
    state = state.copyWith(query: text, phase: SearchPhase.loading);
    _timer = Timer(debounce, () => unawaited(_run(q, version)));
  }

  /// Runs the current query now (keyboard "search" action).
  void submit() {
    final q = state.query.trim();
    if (q.length < minLength) return;
    _timer?.cancel();
    unawaited(_run(q, ++_version));
  }

  Future<void> _run(String q, int version) async {
    state = state.copyWith(phase: SearchPhase.loading);
    bool online;
    try {
      online = await ref.read(connectivityServiceProvider).isOnline();
    } catch (_) {
      online = true;
    }
    if (!ref.mounted || version != _version) return;
    if (!online) {
      state = state.copyWith(phase: SearchPhase.offline, results: const []);
      return;
    }
    Result<List<PlaceResult>> res;
    try {
      res = await ref.read(searchServiceProvider).search(q, near: ref.read(mapControllerProvider).me);
    } catch (e) {
      res = Err('Search failed', e);
    }
    if (!ref.mounted || version != _version) return;
    state = switch (res) {
      Ok(:final value) when value.isEmpty => state.copyWith(phase: SearchPhase.empty, results: const []),
      Ok(:final value) => state.copyWith(phase: SearchPhase.results, results: value),
      Err() => state.copyWith(phase: SearchPhase.error, results: const []),
    };
  }

  void select(PlaceResult place) {
    _timer?.cancel();
    ++_version;
    state = PlaceSearchState(query: place.name, selected: place);
  }

  void clear() {
    _timer?.cancel();
    ++_version;
    state = const PlaceSearchState();
  }
}

final placeSearchControllerProvider = NotifierProvider<PlaceSearchController, PlaceSearchState>(
  PlaceSearchController.new,
);
