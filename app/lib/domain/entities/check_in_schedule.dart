/// A scheduled "Check on me": at [hour]:[minute] Shakti asks "Are you safe?".
/// If the user does not confirm with her PIN within [graceMinutes], the normal
/// SOS countdown starts (which she can still cancel).
class CheckInSchedule {
  const CheckInSchedule({
    required this.id,
    required this.hour,
    required this.minute,
    required this.handledUntil,
    this.label = '',
    this.daily = false,
    this.date,
    this.graceMinutes = defaultGraceMinutes,
    this.enabled = true,
    this.lastOutcome,
    this.lastOutcomeAt,
  });

  static const defaultGraceMinutes = 10;
  static const graceChoices = [5, 10, 15, 30];

  final String id;

  /// Optional note, for example "Walking back from the station".
  final String label;
  final int hour;
  final int minute;

  /// Repeats every day at [hour]:[minute] when true.
  final bool daily;

  /// For a one-off check-in: the calendar day (time part ignored).
  final DateTime? date;
  final int graceMinutes;
  final bool enabled;

  /// Every occurrence due at or before this instant is finished (confirmed,
  /// escalated, missed, or scheduled before it was created). Set to "now"
  /// when a schedule is created, edited or re-enabled so a time that already
  /// passed today never prompts at once.
  final DateTime handledUntil;

  /// What happened to the most recent occurrence, for the list screen.
  final CheckInOutcome? lastOutcome;
  final DateTime? lastOutcomeAt;

  Duration get grace => Duration(minutes: graceMinutes);

  CheckInSchedule copyWith({
    String? label,
    int? hour,
    int? minute,
    bool? daily,
    DateTime? date,
    bool clearDate = false,
    int? graceMinutes,
    bool? enabled,
    DateTime? handledUntil,
    CheckInOutcome? lastOutcome,
    DateTime? lastOutcomeAt,
  }) => CheckInSchedule(
    id: id,
    label: label ?? this.label,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    daily: daily ?? this.daily,
    date: clearDate ? null : (date ?? this.date),
    graceMinutes: graceMinutes ?? this.graceMinutes,
    enabled: enabled ?? this.enabled,
    handledUntil: handledUntil ?? this.handledUntil,
    lastOutcome: lastOutcome ?? this.lastOutcome,
    lastOutcomeAt: lastOutcomeAt ?? this.lastOutcomeAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'hour': hour,
    'minute': minute,
    'daily': daily,
    'date': date?.toIso8601String(),
    'graceMinutes': graceMinutes,
    'enabled': enabled,
    'handledUntil': handledUntil.toIso8601String(),
    'lastOutcome': lastOutcome?.name,
    'lastOutcomeAt': lastOutcomeAt?.toIso8601String(),
  };

  /// Tolerant decoder; returns null when the record is unusable.
  static CheckInSchedule? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final hour = raw['hour'];
    final minute = raw['minute'];
    final handled = DateTime.tryParse('${raw['handledUntil']}');
    if (id is! String || id.isEmpty || hour is! int || minute is! int || handled == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    final grace = raw['graceMinutes'];
    final outcome = raw['lastOutcome'];
    return CheckInSchedule(
      id: id,
      label: raw['label'] is String ? raw['label'] as String : '',
      hour: hour,
      minute: minute,
      daily: raw['daily'] == true,
      date: raw['date'] is String ? DateTime.tryParse(raw['date'] as String) : null,
      graceMinutes: grace is int ? grace.clamp(1, 120) : defaultGraceMinutes,
      enabled: raw['enabled'] != false,
      handledUntil: handled,
      lastOutcome: CheckInOutcome.values.where((o) => o.name == outcome).firstOrNull,
      lastOutcomeAt: raw['lastOutcomeAt'] is String ? DateTime.tryParse(raw['lastOutcomeAt'] as String) : null,
    );
  }
}

enum CheckInOutcome {
  confirmed('Confirmed safe'),
  escalated('SOS started'),
  missed('Missed while Shakti was closed');

  const CheckInOutcome(this.label);
  final String label;
}
