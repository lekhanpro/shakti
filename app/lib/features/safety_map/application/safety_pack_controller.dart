import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/result.dart';
import '../../../domain/engines/safety_pack_policy.dart';
import '../../../domain/entities/entities.dart';
import 'map_controller.dart';

class SafetyPackState {
  const SafetyPackState({
    this.pack,
    this.havens = const [],
    this.loading = true,
    this.downloading = false,
    this.radiusM = SafetyPackPolicy.defaultRadiusM,
    this.error,
    this.message,
  });

  final HavenPack? pack;

  /// Every place saved on the device (pack plus places seen on the map).
  final List<SafeHaven> havens;
  final bool loading;
  final bool downloading;
  final double radiusM;
  final String? error;
  final String? message;

  SafetyPackState copyWith({
    HavenPack? pack,
    List<SafeHaven>? havens,
    bool? loading,
    bool? downloading,
    double? radiusM,
    String? error,
    String? message,
  }) => SafetyPackState(
    pack: pack ?? this.pack,
    havens: havens ?? this.havens,
    loading: loading ?? this.loading,
    downloading: downloading ?? this.downloading,
    radiusM: radiusM ?? this.radiusM,
    error: error,
    message: message,
  );
}

/// Offline safety pack: saves police stations, hospitals, 24/7 pharmacies
/// and shelters around the user for a chosen radius, so the map's places
/// list works without data. Map tiles are not saved (see the screen).
class SafetyPackController extends Notifier<SafetyPackState> {
  @override
  SafetyPackState build() {
    Future.microtask(load);
    return const SafetyPackState();
  }

  Future<void> load() async {
    final cache = ref.read(havenCacheRepositoryProvider);
    HavenPack? pack;
    var havens = const <SafeHaven>[];
    try {
      pack = await cache.pack();
      havens = await cache.cached();
    } catch (_) {}
    if (!ref.mounted) return;
    state = state.copyWith(
      pack: pack,
      havens: havens,
      loading: false,
      radiusM: pack?.radiusM ?? state.radiusM,
    );
  }

  void setRadius(double m) {
    if (state.downloading) return;
    state = state.copyWith(radiusM: m);
  }

  /// Downloads (or refreshes) the pack around the current position. The
  /// saved area is replaced only after a successful download.
  Future<void> download() async {
    if (state.downloading) return;
    state = state.copyWith(downloading: true);
    final online = await _try(() => ref.read(connectivityServiceProvider).isOnline(), true);
    if (!online) {
      _fail('You are offline. Connect to the internet to download the pack.');
      return;
    }
    final fix = await _try<Result<LocationFix>>(
      () => ref.read(locationServiceProvider).currentFix(timeout: const Duration(seconds: 10)),
      const Err('Location unavailable'),
    );
    if (!ref.mounted) return;
    final center = fix.valueOrNull?.point ?? state.pack?.center;
    if (center == null) {
      _fail('Turn on location so Shakti knows which area to save.');
      return;
    }
    final radius = state.radiusM;
    final res = await _try<Result<List<SafeHaven>>>(
      () => ref.read(havenServiceProvider).nearby(center, radiusM: radius),
      const Err('Network error'),
    );
    if (!ref.mounted) return;
    final havens = res.valueOrNull;
    if (havens == null) {
      _fail('The places could not be downloaded. Your saved pack is unchanged. Try again later.');
      return;
    }
    final label = await _try<String?>(
      () => ref.read(geocodingServiceProvider).reverse(center).timeout(const Duration(seconds: 5)),
      null,
    );
    final pack = HavenPack(
      center: center,
      radiusM: radius,
      updatedAt: ref.read(clockProvider).now(),
      count: havens.length,
      label: label ?? '',
    );
    final cache = ref.read(havenCacheRepositoryProvider);
    final saved = await _try(() async {
      await cache.replaceAll(havens);
      await cache.savePack(pack);
      return true;
    }, false);
    if (!ref.mounted) return;
    if (!saved) {
      _fail('The places could not be saved on this phone.');
      return;
    }
    state = state.copyWith(
      pack: pack,
      havens: havens,
      downloading: false,
      message: 'Saved ${havens.length} places within ${SafetyPackPolicy.radiusLabel(radius)}.',
    );
    if (ref.exists(mapControllerProvider)) {
      await ref.read(mapControllerProvider.notifier).refreshPack();
    }
  }

  void _fail(String error) {
    if (ref.mounted) state = state.copyWith(downloading: false, error: error);
  }

  Future<T> _try<T>(Future<T> Function() f, T fallback) async {
    try {
      return await f();
    } catch (_) {
      return fallback;
    }
  }
}

final safetyPackProvider = NotifierProvider<SafetyPackController, SafetyPackState>(SafetyPackController.new);
