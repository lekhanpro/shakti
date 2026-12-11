library;

import '../entities/entities.dart';

abstract interface class ContactRepository {
  Stream<List<EmergencyContact>> watchAll();
  Future<List<EmergencyContact>> active();
  Future<void> upsert(EmergencyContact c);
  Future<void> delete(String id);
}

abstract interface class IncidentRepository {
  Stream<List<Incident>> watchAll();
  Future<Incident?> byId(String id);
  Future<Incident?> latestOpen();
  Future<void> save(Incident i);
  Future<void> addBreadcrumb(Breadcrumb b);
  Future<List<Breadcrumb>> breadcrumbs(String incidentId);
}

abstract interface class SettingsRepository {
  Future<SafetySettings> load();
  Future<void> save(SafetySettings s);
  Stream<SafetySettings> watch();
}

abstract interface class HavenCacheRepository {
  Future<List<SafeHaven>> cached();

  /// Replaces every cached place. Used only by an explicit offline-pack
  /// download, which is the user's choice of area.
  Future<void> replaceAll(List<SafeHaven> havens);

  /// Adds or updates [havens] and keeps everything else, so an ordinary map
  /// load never shrinks a downloaded offline pack.
  Future<void> merge(List<SafeHaven> havens);

  /// The offline safety pack's metadata, if one was downloaded.
  Future<HavenPack?> pack();
  Future<void> savePack(HavenPack pack);
}

/// "Check on me" schedules, persisted locally.
abstract interface class CheckInScheduleRepository {
  Future<List<CheckInSchedule>> all();
  Stream<List<CheckInSchedule>> watchAll();
  Future<void> upsert(CheckInSchedule s);
  Future<void> delete(String id);
}

abstract interface class SafePlaceRepository {
  Stream<List<SafePlace>> watchAll();
  Future<List<SafePlace>> all();
  Future<void> upsert(SafePlace p);
  Future<void> delete(String id);
}

abstract interface class ChatRepository {
  Stream<List<ChatMessage>> watchAll();
  Future<void> add(ChatMessage m);
  Future<void> clear();
}

/// Safe Home journal (append-only hash chain) and safety plan, both
/// encrypted at rest.
abstract interface class SafeHomeRepository {
  /// Every stored record, ordered by `seq`.
  Future<List<JournalRecord>> records();

  /// Appends [entry] as the new head of the chain and returns its record.
  Future<JournalRecord> append(JournalEntry entry);

  /// The chain head and length after the last successful append, if known.
  Future<ChainAnchor?> anchor();

  Future<SafetyPlan> loadPlan();
  Future<void> savePlan(SafetyPlan plan);

  /// Deletes every record, the plan and the encryption key.
  Future<void> eraseAll();
}
