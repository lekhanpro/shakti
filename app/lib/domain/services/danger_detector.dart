import '../../core/result.dart';
import '../entities/danger_listener.dart';

/// What to listen for in one detector session.
class DangerDetectorOptions {
  const DangerDetectorOptions({
    required this.keywords,
    required this.sounds,
    this.keywordModelThreshold = 0.25,
  });

  final bool keywords;
  final bool sounds;

  /// Passed to the keyword spotter; lower is more eager.
  final double keywordModelThreshold;

  @override
  bool operator ==(Object other) =>
      other is DangerDetectorOptions &&
      other.keywords == keywords &&
      other.sounds == sounds &&
      other.keywordModelThreshold == keywordModelThreshold;

  @override
  int get hashCode => Object.hash(keywords, sounds, keywordModelThreshold);
}

/// On-device distress detection from the microphone.
///
/// Implementations must keep all audio on the device: nothing is recorded to
/// storage and nothing is sent over the network. They emit raw
/// [DangerSignal]s only; whether a signal is acted on is decided by the
/// `DetectionPolicy` engine and, after that, by the user during the SOS
/// countdown.
abstract interface class DangerDetector {
  /// Starts listening. Fails (without throwing) when the microphone
  /// permission is missing or the models cannot be loaded. Calling start
  /// while running restarts with the new [options]. The system permission
  /// prompt is shown only when [requestPermission] is true (a direct user
  /// action), never on an automatic restart.
  Future<Result<void>> start(DangerDetectorOptions options, {bool requestPermission = false});

  /// Stops listening and releases the microphone. Safe to call repeatedly.
  Future<void> stop();

  bool get isRunning;

  /// Raw detections.
  Stream<DangerSignal> get signals;

  /// Input loudness, 0..1, a few times a second while running. For the test
  /// meter only.
  Stream<double> get levels;
}

/// Persistence for [DangerListenerSettings].
abstract interface class DangerListenerSettingsRepository {
  Future<DangerListenerSettings> load();
  Future<void> save(DangerListenerSettings s);
  Stream<DangerListenerSettings> watch();
}
