/// Safe Home: a private, encrypted, tamper-evident journal and safety plan.
///
/// Pure data. Hashing and verification live in `IncidentHashChain`; storage
/// and encryption live in `lib/data`.
library;

import 'dart:convert';

/// The kind of incident a journal entry records.
enum IncidentKind {
  physical('Physical'),
  verbal('Verbal'),
  threats('Threats'),
  financialControl('Financial control'),
  isolation('Isolation'),
  sexual('Sexual'),
  other('Other');

  const IncidentKind(this.label);
  final String label;

  static IncidentKind parse(Object? name) => values.firstWhere((k) => k.name == name, orElse: () => IncidentKind.other);
}

/// One revision of a journal entry. Edits never overwrite: they append a new
/// revision with the same [entryId] and `revision + 1`.
class JournalEntry {
  const JournalEntry({
    required this.entryId,
    required this.occurredAt,
    required this.kind,
    required this.description,
    this.revision = 1,
    this.injuries = '',
    this.witnesses = '',
    this.evidenceIds = const [],
  });

  /// Stable id shared by every revision of the same entry.
  final String entryId;

  /// 1 for the original, then 2, 3... for each edit.
  final int revision;

  /// When the incident happened. Editable by the user.
  final DateTime occurredAt;
  final IncidentKind kind;
  final String description;
  final String injuries;
  final String witnesses;

  /// File names of encrypted recordings in the evidence vault.
  final List<String> evidenceIds;

  bool get isEdit => revision > 1;

  /// Next revision of this entry with the given changes.
  JournalEntry revise({
    DateTime? occurredAt,
    IncidentKind? kind,
    String? description,
    String? injuries,
    String? witnesses,
    List<String>? evidenceIds,
  }) => JournalEntry(
    entryId: entryId,
    revision: revision + 1,
    occurredAt: occurredAt ?? this.occurredAt,
    kind: kind ?? this.kind,
    description: description ?? this.description,
    injuries: injuries ?? this.injuries,
    witnesses: witnesses ?? this.witnesses,
    evidenceIds: evidenceIds ?? this.evidenceIds,
  );

  /// Fixed-key map used for the canonical JSON that is hashed.
  Map<String, Object?> toJson() => {
    'v': 1,
    'entryId': entryId,
    'revision': revision,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
    'kind': kind.name,
    'description': description,
    'injuries': injuries,
    'witnesses': witnesses,
    'evidenceIds': [...evidenceIds],
  };

  /// Throws [FormatException] on missing or mistyped required fields.
  factory JournalEntry.fromJson(Map<String, Object?> j) {
    final id = j['entryId'];
    final revision = j['revision'];
    final occurred = j['occurredAt'];
    if (id is! String || id.isEmpty || revision is! int || revision < 1 || occurred is! String) {
      throw const FormatException('Malformed journal entry');
    }
    String text(String k) => j[k] is String ? j[k]! as String : '';
    final evidence = j['evidenceIds'];
    return JournalEntry(
      entryId: id,
      revision: revision,
      occurredAt: DateTime.parse(occurred),
      kind: IncidentKind.parse(j['kind']),
      description: text('description'),
      injuries: text('injuries'),
      witnesses: text('witnesses'),
      evidenceIds: evidence is List ? evidence.whereType<String>().toList() : const [],
    );
  }
}

/// A stored link of the hash chain, as read back from storage.
class JournalRecord {
  const JournalRecord({
    required this.seq,
    required this.createdAt,
    required this.prevHash,
    required this.hash,
    required this.payload,
  });

  /// Strictly increasing position in the chain, starting at 1.
  final int seq;

  /// Exact UTC ISO-8601 string that was hashed when the record was written.
  final String createdAt;
  final String prevHash;
  final String hash;

  /// The canonical entry JSON, or null when the stored record could not be
  /// decrypted (wrong key or tampered ciphertext).
  final String? payload;

  /// The decoded entry, or null when [payload] is missing or malformed.
  JournalEntry? get entry {
    final p = payload;
    if (p == null) return null;
    try {
      return JournalEntry.fromJson(_decode(p));
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Map<String, Object?> _decode(String s) {
    final v = jsonDecode(s);
    if (v is Map<String, Object?>) return v;
    throw const FormatException('Not an object');
  }
}

/// Where the head of the chain was after the last write. Kept outside the
/// database so that deleting the newest rows is detectable.
class ChainAnchor {
  const ChainAnchor({required this.count, required this.headHash});

  final int count;
  final String headHash;

  String encode() => '$count:$headHash';

  static ChainAnchor? decode(String? raw) {
    if (raw == null) return null;
    final i = raw.indexOf(':');
    if (i <= 0) return null;
    final count = int.tryParse(raw.substring(0, i));
    if (count == null || count < 0) return null;
    return ChainAnchor(count: count, headHash: raw.substring(i + 1));
  }
}

/// A guided safety-plan checklist. Item ids come from the app's fixed list;
/// free-text answers (code word, safe place...) are kept per id.
class SafetyPlan {
  const SafetyPlan({this.done = const {}, this.notes = const {}});

  final Set<String> done;
  final Map<String, String> notes;

  bool isDone(String id) => done.contains(id);
  String note(String id) => notes[id] ?? '';

  SafetyPlan toggle(String id, bool value) =>
      SafetyPlan(done: value ? {...done, id} : ({...done}..remove(id)), notes: notes);

  SafetyPlan withNote(String id, String text) {
    final next = {...notes};
    if (text.trim().isEmpty) {
      next.remove(id);
    } else {
      next[id] = text.trim();
    }
    return SafetyPlan(done: done, notes: next);
  }

  Map<String, Object?> toJson() => {'v': 1, 'done': (done.toList()..sort()), 'notes': notes};

  /// Tolerant: anything unreadable becomes an empty plan.
  factory SafetyPlan.fromJson(Object? j) {
    if (j is! Map) return const SafetyPlan();
    final done = j['done'];
    final notes = j['notes'];
    return SafetyPlan(
      done: done is List ? done.whereType<String>().toSet() : const {},
      notes: notes is Map
          ? {
              for (final e in notes.entries)
                if (e.key is String && e.value is String) e.key as String: e.value as String,
            }
          : const {},
    );
  }
}
