import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entities/danger_listener.dart';
import '../../domain/services/danger_detector.dart';
import '../local/app_database.dart';

/// Danger listener choices, stored as JSON in the key/value table under its
/// own key so they never collide with [SafetySettings] fields.
class DriftDangerListenerSettingsRepository implements DangerListenerSettingsRepository {
  DriftDangerListenerSettingsRepository(this._db);
  final AppDatabase _db;

  static const key = 'danger_listener';

  static DangerListenerSettings _decode(String? raw) {
    if (raw == null) return const DangerListenerSettings();
    try {
      final j = jsonDecode(raw);
      return j is Map<String, Object?> ? DangerListenerSettings.fromJson(j) : const DangerListenerSettings();
    } on FormatException {
      return const DangerListenerSettings();
    }
  }

  SimpleSelectStatement<$KvTable, KvRow> _query() => _db.select(_db.kv)..where((t) => t.key.equals(key));

  @override
  Future<DangerListenerSettings> load() async => _decode((await _query().getSingleOrNull())?.value);

  @override
  Future<void> save(DangerListenerSettings s) =>
      _db.into(_db.kv).insertOnConflictUpdate(KvCompanion.insert(key: key, value: jsonEncode(s.toJson())));

  @override
  Stream<DangerListenerSettings> watch() => _query().watchSingleOrNull().map((r) => _decode(r?.value));
}
