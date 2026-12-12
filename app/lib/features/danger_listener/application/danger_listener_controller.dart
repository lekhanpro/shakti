import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/engines/detection_policy.dart';
import '../../../domain/entities/danger_listener.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/danger_detector.dart';
import '../../escort/application/escort_controller.dart';
import '../../panic/application/panic_controller.dart';
import '../../panic/application/panic_view_state.dart';

enum DangerListenerStatus {
  /// Switched off, or no consent yet.
  off,

  /// The microphone is open and the models are running.
  listening,

  /// Enabled, but not listening right now (see [DangerListenerState.pausedBecause]).
  paused,

  /// The detector failed to start (permission, models).
  error,
}

/// Why an enabled listener is not listening.
enum DangerPause { background, sosActive, quietHours, lowBattery }

class DangerListenerState {
  const DangerListenerState({
    this.settings = const DangerListenerSettings(),
    this.loaded = false,
    this.status = DangerListenerStatus.off,
    this.pausedBecause,
    this.error,
    this.testMode = false,
    this.level = 0,
    this.lastSignal,
    this.lastOutcome,
    this.hits = 0,
    this.hitsRequired = 2,
    this.testConfirmations = 0,
  });

  final DangerListenerSettings settings;
  final bool loaded;
  final DangerListenerStatus status;
  final DangerPause? pausedBecause;
  final String? error;

  /// Test mode: detections are shown on screen and never start an SOS.
  final bool testMode;

  /// Microphone loudness 0..1 (test meter).
  final double level;
  final DangerSignal? lastSignal;
  final DetectionOutcome? lastOutcome;

  /// Evidence so far inside the policy window.
  final int hits;
  final int hitsRequired;

  /// Confirmations seen in test mode (each would have started an SOS).
  final int testConfirmations;

  bool get listening => status == DangerListenerStatus.listening;

  DangerListenerState copyWith({
    DangerListenerSettings? settings,
    bool? loaded,
    DangerListenerStatus? status,
    DangerPause? pausedBecause,
    bool clearPause = false,
    String? error,
    bool clearError = false,
    bool? testMode,
    double? level,
    DangerSignal? lastSignal,
    DetectionOutcome? lastOutcome,
    int? hits,
    int? hitsRequired,
    int? testConfirmations,
  }) =>
      DangerListenerState(
        settings: settings ?? this.settings,
        loaded: loaded ?? this.loaded,
        status: status ?? this.status,
        pausedBecause: clearPause ? null : pausedBecause ?? this.pausedBecause,
        error: clearError ? null : error ?? this.error,
        testMode: testMode ?? this.testMode,
        level: level ?? this.level,
        lastSignal: lastSignal ?? this.lastSignal,
        lastOutcome: lastOutcome ?? this.lastOutcome,
        hits: hits ?? this.hits,
        hitsRequired: hitsRequired ?? this.hitsRequired,
        testConfirmations: testConfirmations ?? this.testConfirmations,
      );
}

/// Runs the opt-in danger listener.
///
/// It listens only while ALL of these hold:
/// - the user enabled it and accepted the explanation (or test mode is on),
/// - the app is in the foreground, or a Walk with me escort is running,
/// - no SOS countdown or incident is in progress (the evidence recorder needs
///   the microphone),
/// - it is not quiet hours and the battery is above the user's floor.
///
/// A confirmed detection only calls [PanicController.trigger] with
/// [TriggerSource.dangerListener]: the normal, cancellable countdown starts
/// (silent in stealth mode). Emergency services are never called by this
/// code.
///
/// Why there is no always-on background service in this version:
/// - Android 11+ silences background microphone capture unless a foreground
///   service of type `microphone` is running, and Android 14 lets that
///   service start only while the app is visible. The only service Shakti has
///   (`GuardService`) is of type `location`. While the app is backgrounded
///   during an escort, capture may therefore deliver silence on some phones.
///   This must be checked on a device.
/// - Always-on listening costs battery and shows the system microphone
///   indicator all the time, and app-store reviewers treat it as a sensitive
///   capability. False-alarm rates have not yet been measured on real
///   Indian street audio (research §5.5 gate).
class DangerListenerController extends Notifier<DangerListenerState> {
  DetectionPolicy? _policy;
  StreamSubscription<DangerListenerSettings>? _settingsSub;
  StreamSubscription<DangerSignal>? _signalSub;
  StreamSubscription<double>? _levelSub;
  Timer? _conditions;
  AppLifecycleListener? _lifecycle;
  DangerDetector? _detector;
  DangerDetectorOptions? _runningWith;
  bool _foreground = true;
  int? _battery;
  bool _requestPermissionOnce = false;
  Future<void> _chain = Future.value();

  /// How often quiet hours and the battery are re-checked.
  static const conditionsInterval = Duration(minutes: 1);

  @override
  DangerListenerState build() {
    ref.onDispose(_dispose);
    final detector = ref.read(dangerDetectorProvider);
    _detector = detector;
    _signalSub = detector.signals.listen(_onSignal, onError: (Object _) {});
    _levelSub = detector.levels.listen((l) {
      if (ref.mounted && state.listening && state.testMode) state = state.copyWith(level: l);
    }, onError: (Object _) {});

    final repo = ref.read(dangerListenerSettingsRepositoryProvider);
    _settingsSub = repo.watch().listen(_onSettings, onError: (Object _) {});
    unawaited(repo.load().then(_onSettings).catchError((Object _) {}));

    ref.listen<PanicViewState>(panicControllerProvider, (prev, next) {
      if (prev?.phase == next.phase) return;
      // A finished or cancelled SOS starts a fresh evidence count; the
      // cooldown stays so a cancelled false alarm cannot loop.
      if (next.phase == PanicPhase.idle) _policy?.clearEvidence();
      _schedule();
    });
    ref.listen<EscortState>(escortControllerProvider, (prev, next) {
      if (prev?.running != next.running) _schedule();
    });
    return const DangerListenerState();
  }

  /// Completes once every pending start/stop has been applied (tests).
  Future<void> get settled => _chain;

  /// Follows app visibility. Called once from startup; harmless to repeat.
  void attachLifecycle() {
    if (_lifecycle == null) {
      final now = WidgetsBinding.instance.lifecycleState;
      setForeground(now == null || now == AppLifecycleState.resumed);
    }
    _lifecycle ??= AppLifecycleListener(
      onHide: () => setForeground(false),
      onShow: () => setForeground(true),
    );
  }

  void setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    _schedule();
  }

  /// Persists new settings. Enabling from the UI may show the microphone
  /// permission prompt.
  Future<void> updateSettings(DangerListenerSettings s) async {
    if (s.active && !state.settings.active) _requestPermissionOnce = true;
    _onSettings(s);
    await ref.read(dangerListenerSettingsRepositoryProvider).save(s);
  }

  /// Turns test mode on or off. Test mode listens (with consent implied by
  /// the explicit tap) but never starts an SOS.
  void setTestMode(bool on) {
    if (!ref.mounted || state.testMode == on) return;
    if (on) _requestPermissionOnce = true;
    state = state.copyWith(testMode: on, testConfirmations: 0, level: 0, hits: 0);
    _policy?.reset();
    _schedule();
  }

  void _onSettings(DangerListenerSettings s) {
    if (!ref.mounted) return;
    final policy = _policy ??= DetectionPolicy(s);
    policy.updateSettings(s);
    state = state.copyWith(settings: s, loaded: true, hitsRequired: policy.config.hitsRequired);
    _schedule(refreshBattery: _battery == null);
  }

  void _schedule({bool refreshBattery = false}) {
    _chain = _chain.then((_) => _reconcile(refreshBattery)).catchError((Object _) {});
  }

  Future<void> _reconcile(bool refreshBattery) async {
    if (!ref.mounted) return;
    final policy = _policy;
    final detector = _detector;
    if (policy == null || detector == null) return;
    if (refreshBattery) {
      try {
        _battery = await ref.read(batteryServiceProvider).level().timeout(const Duration(seconds: 2));
      } catch (_) {}
      if (!ref.mounted) return;
    }

    final s = state.settings;
    final testMode = state.testMode;
    final now = ref.read(clockProvider).now();
    final panicIdle = _panicIdle();
    final escort = _escortRunning();

    DangerPause? pause;
    final enabled = s.active || testMode;
    if (enabled) {
      if (!panicIdle) {
        pause = DangerPause.sosActive;
      } else if (!_foreground && !(escort && !testMode)) {
        pause = DangerPause.background;
      } else if (!testMode) {
        pause = switch (policy.blockReason(now: now, batteryPercent: _battery)) {
          ListenBlock.quietHours => DangerPause.quietHours,
          ListenBlock.lowBattery => DangerPause.lowBattery,
          _ => null,
        };
      }
    }
    final want = enabled && pause == null;

    // Quiet hours and the battery are re-checked only while enabled.
    if (enabled) {
      _conditions ??= Timer.periodic(conditionsInterval, (_) => _schedule(refreshBattery: true));
    } else {
      _conditions?.cancel();
      _conditions = null;
    }

    if (!want) {
      if (_runningWith != null || detector.isRunning) {
        _runningWith = null;
        await detector.stop();
      }
      if (!ref.mounted) return;
      state = state.copyWith(
        status: enabled ? DangerListenerStatus.paused : DangerListenerStatus.off,
        pausedBecause: pause,
        clearPause: pause == null,
        clearError: true,
        level: 0,
      );
      return;
    }

    final bothOff = !s.keywordDetection && !s.soundDetection;
    final options = DangerDetectorOptions(
      keywords: s.keywordDetection || (testMode && bothOff),
      sounds: s.soundDetection || (testMode && bothOff),
      keywordModelThreshold: policy.config.keywordModelThreshold,
    );
    if (_runningWith == options && detector.isRunning) return;

    final request = _requestPermissionOnce;
    _requestPermissionOnce = false;
    final r = await detector.start(options, requestPermission: request);
    if (!ref.mounted) return;
    r.when(
      ok: (_) {
        _runningWith = options;
        state = state.copyWith(status: DangerListenerStatus.listening, clearPause: true, clearError: true);
      },
      err: (m) {
        _runningWith = null;
        state = state.copyWith(status: DangerListenerStatus.error, error: m, clearPause: true);
      },
    );
  }

  void _onSignal(DangerSignal s) {
    if (!ref.mounted || !state.listening) return;
    final policy = _policy;
    if (policy == null) return;
    final decision = policy.evaluate(s, batteryPercent: state.testMode ? null : _battery);
    state = state.copyWith(
      lastSignal: s,
      lastOutcome: decision.outcome,
      hits: decision.confirmed ? 0 : decision.hits,
      hitsRequired: policy.config.hitsRequired,
    );
    if (!decision.confirmed) return;
    if (state.testMode) {
      state = state.copyWith(testConfirmations: state.testConfirmations + 1);
      return;
    }
    if (!_panicIdle()) return;
    // Start the countdown first; the phase change then releases the mic
    // (well before the evidence recorder needs it after the countdown).
    unawaited(ref.read(panicControllerProvider.notifier).trigger(TriggerSource.dangerListener));
    _schedule();
  }

  bool _panicIdle() {
    final phase = ref.read(panicControllerProvider).phase;
    return phase == PanicPhase.idle || phase == PanicPhase.resolved;
  }

  bool _escortRunning() {
    try {
      return ref.read(escortControllerProvider).running;
    } catch (_) {
      return false;
    }
  }

  void _dispose() {
    _settingsSub?.cancel();
    _signalSub?.cancel();
    _levelSub?.cancel();
    _conditions?.cancel();
    _lifecycle?.dispose();
    _lifecycle = null;
    final detector = _detector;
    if (detector != null && (_runningWith != null || detector.isRunning)) {
      unawaited(detector.stop().catchError((Object _) {}));
    }
    _runningWith = null;
  }
}

final dangerListenerControllerProvider =
    NotifierProvider<DangerListenerController, DangerListenerState>(DangerListenerController.new);
