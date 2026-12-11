import '../entities/danger_listener.dart';

/// Tuning for [DetectionPolicy]. Derived from the user's sensitivity.
class DetectionPolicyConfig {
  const DetectionPolicyConfig({
    required this.soundThreshold,
    required this.keywordThreshold,
    required this.keywordModelThreshold,
    required this.hitsRequired,
    required this.window,
    this.debounce = const Duration(milliseconds: 1500),
    this.cooldown = const Duration(seconds: 30),
  }) : assert(hitsRequired >= 1);

  /// Minimum tagger probability for a sound hit.
  final double soundThreshold;

  /// Minimum confidence for a keyword hit (spotters usually report 1.0).
  final double keywordThreshold;

  /// Trigger threshold handed to the keyword spotter itself (lower is more
  /// eager). Not used by the policy; carried here so one sensitivity choice
  /// tunes both stages.
  final double keywordModelThreshold;

  /// Distinct hits needed inside [window] to confirm.
  final int hitsRequired;
  final Duration window;

  /// The same label again within this span is the same event, not a new hit.
  /// The sound tagger's windows overlap, so one scream can be seen twice.
  final Duration debounce;

  /// After a confirmation nothing is confirmed again for this long. The
  /// listener is paused during the SOS itself, so in practice this is the
  /// quiet period after a cancelled countdown: long enough for a false alarm
  /// (a TV scene) to pass, short enough that a real attack that continues
  /// after a forced cancel is picked up again.
  final Duration cooldown;

  factory DetectionPolicyConfig.forSensitivity(DangerSensitivity s) => switch (s) {
        DangerSensitivity.low => const DetectionPolicyConfig(
            soundThreshold: 0.65,
            keywordThreshold: 0.5,
            keywordModelThreshold: 0.35,
            hitsRequired: 3,
            window: Duration(seconds: 10),
          ),
        DangerSensitivity.balanced => const DetectionPolicyConfig(
            soundThreshold: 0.5,
            keywordThreshold: 0.5,
            keywordModelThreshold: 0.25,
            hitsRequired: 2,
            window: Duration(seconds: 8),
          ),
        DangerSensitivity.high => const DetectionPolicyConfig(
            soundThreshold: 0.35,
            keywordThreshold: 0.5,
            keywordModelThreshold: 0.18,
            hitsRequired: 2,
            window: Duration(seconds: 12),
          ),
      };
}

/// What [DetectionPolicy.evaluate] did with a signal.
enum DetectionOutcome {
  /// Enough evidence: start the SOS countdown.
  confirmed,

  /// Counted, but more evidence is needed.
  pending,

  /// Below the confidence threshold.
  belowThreshold,

  /// Repeat of the same event.
  debounced,

  /// A confirmation happened recently.
  coolingDown,

  /// The detection type is switched off.
  kindDisabled,

  /// Inside the user's quiet hours.
  quietHours,

  /// Battery below the user's floor and not charging.
  lowBattery,
}

class DetectionDecision {
  const DetectionDecision(this.outcome, {this.hits = 0, this.hitsRequired = 0});

  final DetectionOutcome outcome;

  /// Hits inside the window after this signal (0 when not counted).
  final int hits;
  final int hitsRequired;

  bool get confirmed => outcome == DetectionOutcome.confirmed;
}

/// Why the listener should not be running right now.
enum ListenBlock { disabled, quietHours, lowBattery }

/// Turns a noisy stream of raw [DangerSignal]s into rare, deliberate
/// confirmations. Pure Dart, deterministic, driven by the signal timestamps.
///
/// Rules, in order:
/// 1. Switched-off detection kinds, quiet hours and the battery guard drop
///    the signal.
/// 2. Confidence below the kind's threshold drops the signal.
/// 3. Within [DetectionPolicyConfig.cooldown] of the last confirmation,
///    signals are dropped.
/// 4. The same label within [DetectionPolicyConfig.debounce] of its last hit
///    is the same event.
/// 5. Otherwise the hit is counted. The detection is confirmed when the
///    window holds [DetectionPolicyConfig.hitsRequired] hits, or at least two
///    hits that include both a keyword and a sound (independent models
///    agreeing is stronger evidence than one model repeating itself).
class DetectionPolicy {
  DetectionPolicy(DangerListenerSettings settings, {DetectionPolicyConfig? config})
      : _settings = settings,
        _config = config ?? DetectionPolicyConfig.forSensitivity(settings.sensitivity),
        _fixedConfig = config != null;

  DangerListenerSettings _settings;
  DetectionPolicyConfig _config;
  final bool _fixedConfig;

  final List<DangerSignal> _hits = [];
  final Map<String, DateTime> _lastByLabel = {};
  DateTime? _lastConfirmed;

  DangerListenerSettings get settings => _settings;
  DetectionPolicyConfig get config => _config;

  /// Applies new settings. Changing sensitivity clears the evidence so far.
  void updateSettings(DangerListenerSettings s) {
    final sensitivityChanged = s.sensitivity != _settings.sensitivity;
    _settings = s;
    if (sensitivityChanged && !_fixedConfig) {
      _config = DetectionPolicyConfig.forSensitivity(s.sensitivity);
      _hits.clear();
      _lastByLabel.clear();
    }
  }

  /// Forgets the evidence so far but keeps the cooldown. Used when an SOS
  /// countdown is cancelled: the same false alarm (a TV scene) must not
  /// re-trigger seconds later.
  void clearEvidence() {
    _hits.clear();
    _lastByLabel.clear();
  }

  /// Forgets all evidence and the cooldown (for example when test mode
  /// starts or stops).
  void reset() {
    clearEvidence();
    _lastConfirmed = null;
  }

  /// Hits currently inside the window ending at [now].
  int hitsAt(DateTime now) {
    _prune(now);
    return _hits.length;
  }

  /// Null when the listener may run now; otherwise the reason it may not.
  ListenBlock? blockReason({required DateTime now, int? batteryPercent, bool charging = false}) {
    if (!_settings.active) return ListenBlock.disabled;
    if (isQuietTime(now)) return ListenBlock.quietHours;
    if (_batteryLow(batteryPercent, charging)) return ListenBlock.lowBattery;
    return null;
  }

  /// True when [now] falls inside the user's quiet hours.
  bool isQuietTime(DateTime now) {
    if (!_settings.quietHoursEnabled) return false;
    return minuteInRange(now.hour * 60 + now.minute, _settings.quietStartMinute, _settings.quietEndMinute);
  }

  /// Half-open range [start, end) of minutes after midnight; wraps past
  /// midnight when start > end; empty when start == end.
  static bool minuteInRange(int minute, int start, int end) {
    if (start == end) return false;
    if (start < end) return minute >= start && minute < end;
    return minute >= start || minute < end;
  }

  bool _batteryLow(int? percent, bool charging) =>
      percent != null && !charging && percent < _settings.minBatteryPercent;

  DetectionDecision evaluate(DangerSignal s, {int? batteryPercent, bool charging = false}) {
    final kindOn = switch (s.kind) {
      DangerSignalKind.keyword => _settings.keywordDetection,
      DangerSignalKind.sound => _settings.soundDetection,
    };
    if (!kindOn) return const DetectionDecision(DetectionOutcome.kindDisabled);
    if (isQuietTime(s.at)) return const DetectionDecision(DetectionOutcome.quietHours);
    if (_batteryLow(batteryPercent, charging)) return const DetectionDecision(DetectionOutcome.lowBattery);

    final threshold = switch (s.kind) {
      DangerSignalKind.keyword => _config.keywordThreshold,
      DangerSignalKind.sound => _config.soundThreshold,
    };
    if (s.confidence < threshold) return const DetectionDecision(DetectionOutcome.belowThreshold);

    final last = _lastConfirmed;
    if (last != null && s.at.difference(last) < _config.cooldown) {
      return const DetectionDecision(DetectionOutcome.coolingDown);
    }

    final key = '${s.kind.name}:${s.label.toLowerCase()}';
    final prev = _lastByLabel[key];
    if (prev != null && !s.at.isBefore(prev) && s.at.difference(prev) < _config.debounce) {
      return DetectionDecision(DetectionOutcome.debounced, hits: hitsAt(s.at), hitsRequired: _config.hitsRequired);
    }
    _lastByLabel[key] = s.at;

    _hits.add(s);
    _prune(s.at);

    final hasKeyword = _hits.any((h) => h.kind == DangerSignalKind.keyword);
    final hasSound = _hits.any((h) => h.kind == DangerSignalKind.sound);
    final corroborated = hasKeyword && hasSound && _hits.length >= 2;
    final count = _hits.length;
    if (count >= _config.hitsRequired || corroborated) {
      _lastConfirmed = s.at;
      _hits.clear();
      _lastByLabel.clear();
      return DetectionDecision(DetectionOutcome.confirmed, hits: count, hitsRequired: _config.hitsRequired);
    }
    return DetectionDecision(DetectionOutcome.pending, hits: count, hitsRequired: _config.hitsRequired);
  }

  void _prune(DateTime now) {
    _hits.removeWhere((h) => now.difference(h.at) > _config.window || h.at.isAfter(now));
  }
}
