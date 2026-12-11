import 'dart:async';

import 'package:shakti/core/result.dart';
import 'package:shakti/domain/entities/danger_listener.dart';
import 'package:shakti/domain/services/danger_detector.dart';

/// Scriptable [DangerDetector]: tests push signals and inspect start/stop.
class FakeDangerDetector implements DangerDetector {
  final _signals = StreamController<DangerSignal>.broadcast();
  final _levels = StreamController<double>.broadcast();

  bool _running = false;
  int starts = 0;
  int stops = 0;
  DangerDetectorOptions? lastOptions;
  final List<bool> permissionRequests = [];

  /// When set, [start] fails with this message.
  String? failWith;

  @override
  bool get isRunning => _running;

  @override
  Stream<DangerSignal> get signals => _signals.stream;

  @override
  Stream<double> get levels => _levels.stream;

  @override
  Future<Result<void>> start(DangerDetectorOptions options, {bool requestPermission = false}) async {
    starts++;
    permissionRequests.add(requestPermission);
    final fail = failWith;
    if (fail != null) {
      _running = false;
      return Err(fail);
    }
    lastOptions = options;
    _running = true;
    return const Ok(null);
  }

  @override
  Future<void> stop() async {
    if (_running) stops++;
    _running = false;
  }

  void emit(DangerSignal s) => _signals.add(s);

  void level(double v) => _levels.add(v);
}

class FakeDangerListenerSettingsRepository implements DangerListenerSettingsRepository {
  FakeDangerListenerSettingsRepository([this._value = const DangerListenerSettings()]);

  DangerListenerSettings _value;
  final _changes = StreamController<DangerListenerSettings>.broadcast();
  int saves = 0;

  DangerListenerSettings get value => _value;

  /// Simulates a change from elsewhere (another screen).
  void set(DangerListenerSettings s) {
    _value = s;
    _changes.add(s);
  }

  @override
  Future<DangerListenerSettings> load() async => _value;

  @override
  Future<void> save(DangerListenerSettings s) async {
    saves++;
    set(s);
  }

  @override
  Stream<DangerListenerSettings> watch() => _changes.stream;
}
