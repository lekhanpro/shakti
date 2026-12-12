import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/engines/escort_timer.dart';
import '../../../domain/engines/proximity.dart';
import '../../../domain/engines/sms_composer.dart';
import '../../../domain/entities/entities.dart';
import '../../lock/application/pin_verifier.dart';
import '../../panic/application/panic_controller.dart';

/// Secure-store key holding the PBKDF2 PIN hash (written by onboarding).
const pinHashKey = 'pin_hash';

/// Warning fires this long before expiry.
const escortWarnBefore = Duration(minutes: 2);

class EscortState {
  const EscortState({
    this.status = EscortStatus.idle,
    this.remaining = Duration.zero,
    this.progress = 0,
    this.total = Duration.zero,
    this.destination,
    this.warned = false,
    this.arrivedAt,
    this.arrivalHandled = false,
    this.notifiedContacts = 0,
  });

  final EscortStatus status;
  final Duration remaining;
  final double progress;

  /// Planned journey length including extensions.
  final Duration total;
  final SafePlace? destination;

  /// True once the two-minute warning has fired for this run.
  final bool warned;

  /// Safe place the user entered while the escort was running.
  final SafePlace? arrivedAt;

  /// True once the arrival prompt was answered (ask once).
  final bool arrivalHandled;
  final int notifiedContacts;

  bool get running => status == EscortStatus.running;

  EscortState copyWith({
    EscortStatus? status,
    Duration? remaining,
    double? progress,
    Duration? total,
    SafePlace? destination,
    bool clearDestination = false,
    bool? warned,
    SafePlace? arrivedAt,
    bool clearArrival = false,
    bool? arrivalHandled,
    int? notifiedContacts,
  }) =>
      EscortState(
        status: status ?? this.status,
        remaining: remaining ?? this.remaining,
        progress: progress ?? this.progress,
        total: total ?? this.total,
        destination: clearDestination ? null : (destination ?? this.destination),
        warned: warned ?? this.warned,
        arrivedAt: clearArrival ? null : (arrivedAt ?? this.arrivedAt),
        arrivalHandled: arrivalHandled ?? this.arrivalHandled,
        notifiedContacts: notifiedContacts ?? this.notifiedContacts,
      );
}

/// "Walk with me" dead-man timer. Polls [EscortTimer] once a second, warns two
/// minutes before the deadline, raises an SOS on expiry, and watches location
/// for arrival at a user-defined safe place.
class EscortController extends Notifier<EscortState> {
  EscortTimer? _timer;
  Timer? _ticker;
  StreamSubscription<LocationFix>? _geo;
  List<SafePlace> _places = const [];

  // Invalidates work that was started for a previous walk.
  int _runGeneration = 0;

  /// The last successful check-in used the duress PIN.
  bool _endedUnderDuress = false;

  /// Injectable for tests: the ticker period.
  static Duration tickEvery = const Duration(seconds: 1);

  @override
  EscortState build() {
    ref.onDispose(_stopWatchers);
    return const EscortState();
  }

  EscortTimer get _t => _timer ??= EscortTimer(ref.read(clockProvider));

  Future<void> start(Duration duration, {SafePlace? destination}) async {
    if (state.running) return;
    final generation = ++_runGeneration;
    _places = const [];
    _t.start(duration);
    state = EscortState(
      status: EscortStatus.running,
      remaining: _t.remaining,
      progress: 0,
      total: duration,
      destination: destination,
    );
    _ticker?.cancel();
    _ticker = Timer.periodic(tickEvery, (_) => tick());
    unawaited(_persist());
    await _watchArrival(generation);
  }

  /// Secure-store key of the running walk, so a killed app can resume it.
  static const sessionKey = 'escort_session';

  /// A walk whose deadline passed longer ago than this while the app was not
  /// running is dropped instead of raising a late SOS.
  static const restoreGrace = Duration(minutes: 30);

  Future<void> _persist() async {
    final deadline = _t.deadline;
    if (deadline == null || !state.running) return;
    final d = state.destination;
    await _safe(
      () => ref.read(secureStoreProvider).write(
        sessionKey,
        jsonEncode({
          'deadline': deadline.toIso8601String(),
          'totalS': state.total.inSeconds,
          if (d != null) 'dest': {'id': d.id, 'name': d.name, 'lat': d.point.lat, 'lng': d.point.lng, 'r': d.radiusM},
        }),
      ),
    );
  }

  Future<void> _clearPersisted() async => _safe(() => ref.read(secureStoreProvider).delete(sessionKey));

  /// Resumes a walk that was running when the app was killed. If its deadline
  /// passed recently, the SOS countdown starts (which she can still cancel).
  Future<void> restore() async {
    if (state.running) return;
    final raw = await _safe(() => ref.read(secureStoreProvider).read(sessionKey));
    if (raw == null || !ref.mounted) return;
    try {
      final j = jsonDecode(raw) as Map<String, Object?>;
      final deadline = DateTime.parse(j['deadline']! as String);
      final total = Duration(seconds: (j['totalS'] as num?)?.toInt() ?? 0);
      final dest = j['dest'];
      final place = dest is Map
          ? SafePlace(
              id: dest['id'] as String,
              name: dest['name'] as String,
              point: GeoPoint((dest['lat'] as num).toDouble(), (dest['lng'] as num).toDouble()),
              radiusM: (dest['r'] as num?)?.toDouble() ?? 150,
            )
          : null;
      final now = ref.read(clockProvider).now();
      final left = deadline.difference(now);
      if (left > Duration.zero) {
        await start(left, destination: place);
        if (ref.mounted && total > left) state = state.copyWith(total: total);
        return;
      }
      await _clearPersisted();
      if (-left <= restoreGrace && ref.mounted) {
        state = EscortState(status: EscortStatus.expired, progress: 1, total: total, destination: place);
        unawaited(ref.read(panicControllerProvider.notifier).trigger(TriggerSource.timerExpired));
      }
    } catch (_) {
      await _clearPersisted();
    }
  }

  /// Advances the timer. Public so tests can drive it with a fake clock.
  void tick() {
    final t = _timer;
    if (t == null || !ref.mounted) return;
    if (t.tick()) {
      _stopWatchers();
      unawaited(_clearPersisted());
      state = state.copyWith(status: EscortStatus.expired, remaining: Duration.zero, progress: 1);
      unawaited(ref.read(panicControllerProvider.notifier).trigger(TriggerSource.timerExpired));
      return;
    }
    if (t.status != EscortStatus.running) return;
    final left = t.remaining;
    var warned = state.warned;
    if (!warned && left <= escortWarnBefore) {
      warned = true;
      unawaited(_safe(() => ref.read(hapticsServiceProvider).heavy()));
    }
    state = state.copyWith(remaining: left, progress: t.progress, warned: warned);
  }

  void extend([Duration d = const Duration(minutes: 5)]) {
    if (!state.running) return;
    _t.extend(d);
    final left = _t.remaining;
    state = state.copyWith(
      total: state.total + d,
      remaining: left,
      progress: _t.progress,
      // Re-arm the warning when the extension moves us back out of the window.
      warned: left <= escortWarnBefore ? state.warned : false,
    );
    unawaited(_persist());
  }

  /// Returns false (and keeps running) when [pin] does not match the stored
  /// hash. A missing hash never unlocks: the PIN is mandatory.
  Future<bool> checkIn(String pin) async {
    if (!state.running) return false;
    final generation = _runGeneration;
    final verdict = await verifyPin(ref, pin);
    if (verdict == PinVerdict.wrong || !ref.mounted || generation != _runGeneration || !state.running) {
      return false;
    }
    // The deadline can pass while PIN verification is pending, even before the
    // periodic ticker runs. A late verification must never undo an expiry.
    if (_t.remaining <= Duration.zero) {
      tick();
      return false;
    }
    _finish();
    _endedUnderDuress = verdict == PinVerdict.duress;
    if (verdict == PinVerdict.duress) {
      // Looks like a normal check-in to anyone watching; a silent SOS leaves.
      unawaited(ref.read(panicControllerProvider.notifier).trigger(TriggerSource.decoyPin, covert: true));
    }
    return true;
  }

  /// Ends the walk without a PIN from the running screen only after the user
  /// verified; the UI routes "End" through [checkIn].
  void reset() {
    unawaited(_clearPersisted());
    _runGeneration++;
    _stopWatchers();
    _timer?.cancel();
    state = const EscortState();
  }

  /// Answer to the arrival prompt. When [checkIn] is true the walk ends and
  /// contacts are told by SMS. Either way the prompt is not shown again.
  Future<bool> answerArrival({required bool checkIn, String? pin}) async {
    if (!state.running) return false;
    final generation = _runGeneration;
    final place = state.arrivedAt;
    if (!checkIn) {
      state = state.copyWith(arrivalHandled: true);
      return true;
    }
    if (place == null || pin == null || !await this.checkIn(pin)) return false;
    // Under duress the walk ends as if normal, but no "I reached safely" SMS
    // may contradict the silent SOS that just left.
    if (_endedUnderDuress) {
      state = state.copyWith(arrivalHandled: true);
      return true;
    }
    state = state.copyWith(arrivalHandled: true);
    final contacts = await _safe(() => ref.read(contactRepositoryProvider).active()) ?? const [];
    if (!ref.mounted || generation != _runGeneration || contacts.isEmpty) return true;
    final settings = await _safe(() => ref.read(settingsRepositoryProvider).load());
    if (!ref.mounted || generation != _runGeneration) return true;
    final res = await _safe(
      () => ref.read(smsServiceProvider).sendToAll(
            [for (final c in contacts) c.phone],
            SmsComposer.arrival(placeName: place.name, neutralText: settings?.neutralTemplate),
          ),
    );
    if (!ref.mounted || generation != _runGeneration) return true;
    state = state.copyWith(notifiedContacts: res?.valueOrNull ?? 0);
    return true;
  }

  /// Location update handler. Public for tests.
  void onFix(LocationFix fix) {
    if (!state.running || state.arrivedAt != null || state.arrivalHandled) return;
    final candidates = [
      ?state.destination,
      ..._places.where((p) => p.id != state.destination?.id),
    ];
    for (final p in candidates) {
      if (Proximity.within(fix.point, p.point, p.radiusM)) {
        state = state.copyWith(arrivedAt: p);
        unawaited(_safe(() => ref.read(hapticsServiceProvider).tick()));
        return;
      }
    }
  }

  void _finish() {
    unawaited(_clearPersisted());
    _t.checkIn();
    _stopWatchers();
    state = state.copyWith(status: EscortStatus.checkedIn, progress: _t.progress);
  }

  Future<void> _watchArrival(int generation) async {
    final places = await _safe(() => ref.read(safePlaceRepositoryProvider).all()) ?? const [];
    if (!ref.mounted || generation != _runGeneration || !state.running) return;
    _places = places;
    await _geo?.cancel();
    if (!ref.mounted || generation != _runGeneration || !state.running) return;
    try {
      _geo = ref.read(locationServiceProvider).watch().listen(onFix, onError: (_) {});
    } catch (_) {
      // Location unavailable: the timer still protects the walk.
    }
  }

  void _stopWatchers() {
    _ticker?.cancel();
    _ticker = null;
    unawaited(_geo?.cancel());
    _geo = null;
  }

  Future<T?> _safe<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (_) {
      return null;
    }
  }
}

final escortControllerProvider = NotifierProvider<EscortController, EscortState>(EscortController.new);
