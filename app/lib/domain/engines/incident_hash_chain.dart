/// Tamper-evidence for the Safe Home journal.
///
/// Each record stores `hash = SHA-256(prevHash || canonicalJson || createdAt)`
/// as lowercase hex, where `prevHash` is the previous record's hash (or
/// [IncidentHashChain.genesis] for the first). Changing, removing, inserting
/// or reordering any record breaks every link after it.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../entities/safe_home.dart';

enum ChainBreak {
  /// The stored hash does not match the content: the record was edited.
  contentChanged,

  /// The record does not point at the previous record's hash: a record was
  /// removed, inserted or moved.
  linkBroken,

  /// Sequence numbers skip or repeat.
  sequenceGap,

  /// The record could not be decrypted.
  unreadable,

  /// Newer records that existed at the last write are missing.
  truncated,
}

class ChainReport {
  const ChainReport._({required this.length, this.brokenAt, this.reason});

  const ChainReport.valid(int length) : this._(length: length);

  const ChainReport.broken({required int length, required int brokenAt, required ChainBreak reason})
    : this._(length: length, brokenAt: brokenAt, reason: reason);

  /// Number of records checked.
  final int length;

  /// Index (0-based, in the order checked) of the first bad record. Equal to
  /// [length] for [ChainBreak.truncated].
  final int? brokenAt;
  final ChainBreak? reason;

  bool get isValid => reason == null;

  String get summary => switch (reason) {
    null => length == 0 ? 'No entries yet' : 'All $length records verified',
    ChainBreak.contentChanged => 'Record ${brokenAt! + 1} was changed outside Safe Home',
    ChainBreak.linkBroken => 'Record ${brokenAt! + 1} is out of order or one before it is missing',
    ChainBreak.sequenceGap => 'A record is missing before record ${brokenAt! + 1}',
    ChainBreak.unreadable => 'Record ${brokenAt! + 1} could not be decrypted',
    ChainBreak.truncated => 'The newest records are missing',
  };
}

abstract final class IncidentHashChain {
  /// The previous hash of the first record.
  static final String genesis = '0' * 64;

  /// JSON with object keys sorted recursively and no whitespace, so the same
  /// data always produces the same bytes.
  static String canonicalJson(Object? value) {
    Object? sort(Object? v) {
      if (v is Map) {
        final keys = v.keys.map((k) => k.toString()).toList()..sort();
        return {for (final k in keys) k: sort(v[k])};
      }
      if (v is List) return [for (final e in v) sort(e)];
      return v;
    }

    return jsonEncode(sort(value));
  }

  /// Canonical JSON for one journal entry.
  static String entryPayload(JournalEntry entry) => canonicalJson(entry.toJson());

  static String computeHash(String prevHash, String payload, String createdAt) =>
      sha256.convert(utf8.encode('$prevHash$payload$createdAt')).toString();

  /// Hash of the latest record, or [genesis] for an empty chain.
  static String head(List<JournalRecord> records) => records.isEmpty ? genesis : records.last.hash;

  /// Checks [records] in the given order (storage returns them by `seq`).
  /// When an [anchor] from the last write is known, a chain shorter than the
  /// anchor, or whose head no longer matches it, is reported as truncated.
  static ChainReport verify(List<JournalRecord> records, {ChainAnchor? anchor}) {
    var prev = genesis;
    for (var i = 0; i < records.length; i++) {
      final r = records[i];
      final payload = r.payload;
      if (r.seq != i + 1) {
        // A repeated or skipped seq: decide whether content was also moved.
        final reason = r.prevHash == prev ? ChainBreak.sequenceGap : ChainBreak.linkBroken;
        return ChainReport.broken(length: records.length, brokenAt: i, reason: reason);
      }
      if (r.prevHash != prev) {
        return ChainReport.broken(length: records.length, brokenAt: i, reason: ChainBreak.linkBroken);
      }
      if (payload == null) {
        return ChainReport.broken(length: records.length, brokenAt: i, reason: ChainBreak.unreadable);
      }
      if (computeHash(r.prevHash, payload, r.createdAt) != r.hash) {
        return ChainReport.broken(length: records.length, brokenAt: i, reason: ChainBreak.contentChanged);
      }
      prev = r.hash;
    }
    if (anchor != null &&
        (anchor.count > records.length || (anchor.count == records.length && anchor.headHash != prev))) {
      return ChainReport.broken(length: records.length, brokenAt: records.length, reason: ChainBreak.truncated);
    }
    return ChainReport.valid(records.length);
  }

  /// The newest revision of every entry, newest incident first. Records that
  /// cannot be read are skipped.
  static List<JournalEntry> latest(List<JournalRecord> records) {
    final byId = <String, JournalEntry>{};
    for (final r in records) {
      final e = r.entry;
      if (e == null) continue;
      final seen = byId[e.entryId];
      if (seen == null || e.revision > seen.revision) byId[e.entryId] = e;
    }
    return byId.values.toList()..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  }
}
