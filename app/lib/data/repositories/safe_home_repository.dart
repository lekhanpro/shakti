import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/engines/incident_hash_chain.dart';
import '../../domain/entities/safe_home.dart';
import '../../domain/repositories/repositories.dart';
import '../../domain/services/services.dart';
import '../local/app_database.dart';

/// Drift-backed Safe Home store. Journal content and the safety plan are
/// sealed with [RecordCipher] before they reach SQLite; the chain anchor
/// lives in secure storage so that removing the newest rows is detectable.
class DriftSafeHomeRepository implements SafeHomeRepository {
  DriftSafeHomeRepository(this._db, this._cipher, this._store, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const planKey = 'safehome.plan';
  static const anchorKey = 'safehome.anchor';

  final AppDatabase _db;
  final RecordCipher _cipher;
  final SecureStore _store;
  final DateTime Function() _now;

  @override
  Future<List<JournalRecord>> records() async {
    final rows = await (_db.select(_db.vaultRecords)..orderBy([(t) => OrderingTerm.asc(t.seq)])).get();
    return [for (final row in rows) await _decode(row)];
  }

  Future<JournalRecord> _decode(VaultRecordRow row) async {
    String createdAt = '';
    String? payload;
    final clear = await _cipher.open(row.sealed);
    if (clear != null) {
      try {
        final j = jsonDecode(clear);
        if (j is Map && j['c'] is String && j['p'] is String) {
          createdAt = j['c'] as String;
          payload = j['p'] as String;
        }
      } on FormatException {
        payload = null;
      }
    }
    return JournalRecord(seq: row.seq, createdAt: createdAt, prevHash: row.prevHash, hash: row.hash, payload: payload);
  }

  @override
  Future<JournalRecord> append(JournalEntry entry) async {
    final record = await _db.transaction(() async {
      final last =
          await (_db.select(_db.vaultRecords)
                ..orderBy([(t) => OrderingTerm.desc(t.seq)])
                ..limit(1))
              .getSingleOrNull();
      final seq = (last?.seq ?? 0) + 1;
      final prev = last?.hash ?? IncidentHashChain.genesis;
      final createdAt = _now().toUtc().toIso8601String();
      final payload = IncidentHashChain.entryPayload(entry);
      final hash = IncidentHashChain.computeHash(prev, payload, createdAt);
      final sealed = await _cipher.seal(jsonEncode({'c': createdAt, 'p': payload}));
      await _db
          .into(_db.vaultRecords)
          .insert(VaultRecordsCompanion.insert(seq: Value(seq), prevHash: prev, hash: hash, sealed: sealed));
      return JournalRecord(seq: seq, createdAt: createdAt, prevHash: prev, hash: hash, payload: payload);
    });
    await _store.write(anchorKey, ChainAnchor(count: record.seq, headHash: record.hash).encode());
    return record;
  }

  @override
  Future<ChainAnchor?> anchor() async => ChainAnchor.decode(await _store.read(anchorKey));

  @override
  Future<SafetyPlan> loadPlan() async {
    final row = await (_db.select(_db.kv)..where((t) => t.key.equals(planKey))).getSingleOrNull();
    if (row == null) return const SafetyPlan();
    final clear = await _cipher.open(row.value);
    if (clear == null) return const SafetyPlan();
    try {
      return SafetyPlan.fromJson(jsonDecode(clear));
    } on FormatException {
      return const SafetyPlan();
    }
  }

  @override
  Future<void> savePlan(SafetyPlan plan) async {
    final sealed = await _cipher.seal(jsonEncode(plan.toJson()));
    await _db.into(_db.kv).insertOnConflictUpdate(KvCompanion.insert(key: planKey, value: sealed));
  }

  @override
  Future<void> eraseAll() async {
    await _db.transaction(() async {
      await _db.delete(_db.vaultRecords).go();
      await (_db.delete(_db.kv)..where((t) => t.key.equals(planKey))).go();
    });
    await _store.delete(anchorKey);
    await _cipher.destroyKey();
  }
}
