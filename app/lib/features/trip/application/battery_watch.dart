import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/engines/safety_pack_policy.dart';
import '../../check_in/application/check_in_controller.dart';
import '../../escort/application/escort_controller.dart';

class BatteryWatchState {
  const BatteryWatchState({this.level, this.offer = false, this.warned = false, this.active = false});

  final int? level;

  /// Show the "battery is low, tell your circle?" offer now.
  final bool offer;

  /// The offer was shown in this session (hysteresis, see [BatteryAdvisor]).
  final bool warned;

  /// A walk or check-in is running, so the battery is being watched.
  final bool active;

  BatteryWatchState copyWith({int? level, bool? offer, bool? warned, bool? active}) => BatteryWatchState(
    level: level ?? this.level,
    offer: offer ?? this.offer,
    warned: warned ?? this.warned,
    active: active ?? this.active,
  );
}

/// Battery-aware mode: while Walk With Me or a check-in is active, reads the
/// battery once a minute (no background service). At 15% or below it offers,
/// once per session, to text a low-battery notice to the circle. Sending is
/// always the user's choice.
class BatteryWatchController extends Notifier<BatteryWatchState> {
  Timer? _poll;

  /// Injectable for tests.
  static Duration pollEvery = const Duration(minutes: 1);

  @override
  BatteryWatchState build() {
    ref.onDispose(() => _poll?.cancel());
    ref.listen(escortControllerProvider.select((s) => s.running), (_, _) => _sync());
    ref.listen(checkInControllerProvider, (_, _) => _sync());
    Future.microtask(_sync);
    return const BatteryWatchState();
  }

  bool get _sessionActive {
    final escort = ref.read(escortControllerProvider).running;
    final checkIn = ref.read(checkInControllerProvider).activeAt(ref.read(clockProvider).now());
    return escort || checkIn;
  }

  void _sync() {
    if (!ref.mounted) return;
    final active = _sessionActive;
    if (active == state.active) return;
    if (active) {
      state = state.copyWith(active: true);
      _poll?.cancel();
      _poll = Timer.periodic(pollEvery, (_) => unawaited(check()));
      unawaited(check());
    } else {
      _poll?.cancel();
      _poll = null;
      state = const BatteryWatchState();
    }
  }

  /// Reads the battery once. Public for tests.
  Future<void> check() async {
    int? level;
    try {
      level = await ref.read(batteryServiceProvider).level();
    } catch (_) {
      level = null;
    }
    if (!ref.mounted) return;
    final active = _sessionActive;
    var warned = BatteryAdvisor.nextWarned(level: level, warned: state.warned, sessionActive: active);
    var offer = state.offer && active;
    if (BatteryAdvisor.shouldWarn(level: level, sessionActive: active, warned: warned)) {
      warned = true;
      offer = true;
    }
    state = state.copyWith(level: level, offer: offer, warned: warned, active: active);
  }

  /// The user closed the offer (sent or not).
  void dismiss() => state = state.copyWith(offer: false);
}

final batteryWatchProvider = NotifierProvider<BatteryWatchController, BatteryWatchState>(BatteryWatchController.new);
