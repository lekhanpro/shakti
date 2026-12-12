/// Entities for the opt-in, on-device danger listener.
///
/// Pure Dart. A detection never calls emergency services by itself: a
/// confirmed detection may only start the normal, cancellable SOS countdown.
library;

/// Which on-device model produced a [DangerSignal].
enum DangerSignalKind {
  /// A spoken distress phrase ("help me", "bachao").
  keyword,

  /// A distress sound (scream, shout, crying, breaking glass).
  sound,
}

/// One raw detection from a [DangerDetector]. Not yet a decision: the
/// [DetectionPolicy] decides whether enough evidence has accumulated.
class DangerSignal {
  const DangerSignal({
    required this.kind,
    required this.label,
    required this.confidence,
    required this.at,
  });

  final DangerSignalKind kind;

  /// Human-readable label: the keyword phrase or the sound class.
  final String label;

  /// 0..1. Keyword spotters do not expose a score; they report 1.0 and the
  /// threshold is applied inside the model instead.
  final double confidence;
  final DateTime at;

  @override
  String toString() => 'DangerSignal(${kind.name}, $label, ${confidence.toStringAsFixed(2)})';
}

/// How eagerly the listener confirms a detection. Higher sensitivity means
/// fewer missed events and more false alarms.
enum DangerSensitivity {
  low('Low', 'Fewer false alarms. Needs clear, repeated cries.'),
  balanced('Balanced', 'Recommended. Needs two signals within a few seconds.'),
  high('High', 'Reacts faster. Expect more false alarms in noisy places.');

  const DangerSensitivity(this.label, this.description);
  final String label;
  final String description;

  static DangerSensitivity fromName(Object? v) =>
      DangerSensitivity.values.firstWhere((e) => e.name == v, orElse: () => DangerSensitivity.balanced);
}

/// User choices for the danger listener. Stored separately from
/// [SafetySettings] under its own key.
class DangerListenerSettings {
  const DangerListenerSettings({
    this.enabled = false,
    this.consentGiven = false,
    this.keywordDetection = true,
    this.soundDetection = true,
    this.sensitivity = DangerSensitivity.balanced,
    this.quietHoursEnabled = false,
    this.quietStartMinute = 23 * 60,
    this.quietEndMinute = 6 * 60,
    this.minBatteryPercent = 15,
  });

  /// Master switch. Only meaningful once [consentGiven] is true.
  final bool enabled;

  /// The user read and accepted the on-device listening explanation.
  final bool consentGiven;
  final bool keywordDetection;
  final bool soundDetection;
  final DangerSensitivity sensitivity;

  /// Quiet hours: no listening between [quietStartMinute] and
  /// [quietEndMinute] (minutes after local midnight; the range may wrap).
  final bool quietHoursEnabled;
  final int quietStartMinute;
  final int quietEndMinute;

  /// Below this battery level (and not charging) the listener pauses.
  final int minBatteryPercent;

  /// True when the listener is allowed to run at all.
  bool get active => enabled && consentGiven && (keywordDetection || soundDetection);

  DangerListenerSettings copyWith({
    bool? enabled,
    bool? consentGiven,
    bool? keywordDetection,
    bool? soundDetection,
    DangerSensitivity? sensitivity,
    bool? quietHoursEnabled,
    int? quietStartMinute,
    int? quietEndMinute,
    int? minBatteryPercent,
  }) =>
      DangerListenerSettings(
        enabled: enabled ?? this.enabled,
        consentGiven: consentGiven ?? this.consentGiven,
        keywordDetection: keywordDetection ?? this.keywordDetection,
        soundDetection: soundDetection ?? this.soundDetection,
        sensitivity: sensitivity ?? this.sensitivity,
        quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
        quietStartMinute: quietStartMinute ?? this.quietStartMinute,
        quietEndMinute: quietEndMinute ?? this.quietEndMinute,
        minBatteryPercent: minBatteryPercent ?? this.minBatteryPercent,
      );

  Map<String, Object?> toJson() => {
        'enabled': enabled,
        'consentGiven': consentGiven,
        'keywordDetection': keywordDetection,
        'soundDetection': soundDetection,
        'sensitivity': sensitivity.name,
        'quietHoursEnabled': quietHoursEnabled,
        'quietStartMinute': quietStartMinute,
        'quietEndMinute': quietEndMinute,
        'minBatteryPercent': minBatteryPercent,
      };

  /// Tolerant decoder: unknown or malformed fields fall back to the safe
  /// default (listening off).
  factory DangerListenerSettings.fromJson(Map<String, Object?> j) {
    bool b(String k, bool d) => j[k] is bool ? j[k]! as bool : d;
    int minute(String k, int d) {
      final v = j[k];
      return v is int && v >= 0 && v < 24 * 60 ? v : d;
    }

    final battery = j['minBatteryPercent'];
    const defaults = DangerListenerSettings();
    return DangerListenerSettings(
      enabled: b('enabled', defaults.enabled),
      consentGiven: b('consentGiven', defaults.consentGiven),
      keywordDetection: b('keywordDetection', defaults.keywordDetection),
      soundDetection: b('soundDetection', defaults.soundDetection),
      sensitivity: DangerSensitivity.fromName(j['sensitivity']),
      quietHoursEnabled: b('quietHoursEnabled', defaults.quietHoursEnabled),
      quietStartMinute: minute('quietStartMinute', defaults.quietStartMinute),
      quietEndMinute: minute('quietEndMinute', defaults.quietEndMinute),
      minBatteryPercent: battery is int && battery >= 0 && battery <= 100 ? battery : defaults.minBatteryPercent,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DangerListenerSettings &&
      other.enabled == enabled &&
      other.consentGiven == consentGiven &&
      other.keywordDetection == keywordDetection &&
      other.soundDetection == soundDetection &&
      other.sensitivity == sensitivity &&
      other.quietHoursEnabled == quietHoursEnabled &&
      other.quietStartMinute == quietStartMinute &&
      other.quietEndMinute == quietEndMinute &&
      other.minBatteryPercent == minBatteryPercent;

  @override
  int get hashCode => Object.hash(enabled, consentGiven, keywordDetection, soundDetection, sensitivity,
      quietHoursEnabled, quietStartMinute, quietEndMinute, minBatteryPercent);
}
