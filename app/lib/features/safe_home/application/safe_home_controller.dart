import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/result.dart';
import '../../../core/router/gate.dart';
import '../../../domain/engines/incident_hash_chain.dart';
import '../../../domain/entities/entities.dart';
import '../../lock/application/lock_controller.dart';
import 'safe_home_pdf.dart';

// ---------------------------------------------------------------------------
// Re-authentication
// ---------------------------------------------------------------------------

class SafeHomeAuth {
  const SafeHomeAuth({this.unlocked = false, this.busy = false, this.error});

  final bool unlocked;
  final bool busy;
  final String? error;
}

/// Asks for the app PIN (or biometrics, if the user enabled them) every time
/// Safe Home opens. Auto-disposed, so leaving the screen forgets the unlock.
///
/// PIN checks go through [LockController.unlock], so the duress PIN behaves
/// exactly as on the lock screen: it opens the decoy notes and starts a
/// covert SOS. Safe Home is never shown after a duress PIN.
class SafeHomeAuthController extends Notifier<SafeHomeAuth> {
  @override
  SafeHomeAuth build() {
    // Anything that takes the app out of the unlocked state also locks Safe Home.
    ref.listen<AppGate>(appGateProvider, (_, next) {
      if (next != AppGate.unlocked) state = const SafeHomeAuth();
    });
    return const SafeHomeAuth();
  }

  Future<void> unlockWithPin(String pin) async {
    if (state.busy || ref.read(appGateProvider) != AppGate.unlocked) return;
    state = const SafeHomeAuth(busy: true);
    final result = await ref.read(lockControllerProvider.notifier).unlock(pin);
    if (!ref.mounted) return;
    state = switch (result) {
      UnlockResult.ok => const SafeHomeAuth(unlocked: true),
      // The gate is already on the decoy; keep Safe Home closed.
      UnlockResult.decoy => const SafeHomeAuth(),
      UnlockResult.wrong => const SafeHomeAuth(error: 'Wrong PIN. Try again.'),
      UnlockResult.lockedOut => const SafeHomeAuth(error: 'Too many attempts. Wait and try again.'),
    };
  }

  /// Only offered when biometric unlock is on in Settings.
  Future<bool> unlockWithBiometrics() async {
    if (state.busy || ref.read(appGateProvider) != AppGate.unlocked) return false;
    try {
      final settings = await ref.read(settingsRepositoryProvider).load();
      if (!settings.biometricUnlock) return false;
      final bio = ref.read(biometricServiceProvider);
      if (!await bio.available) return false;
      final ok = await bio.authenticate('Confirm it is you');
      if (ok && ref.mounted && ref.read(appGateProvider) == AppGate.unlocked) {
        state = const SafeHomeAuth(unlocked: true);
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  void lock() => state = const SafeHomeAuth();

  /// Hides everything at once: Safe Home closes and the plain notes screen
  /// takes over. The notes screen's own hidden exit returns to the lock
  /// screen, so the PIN is needed to get back in.
  void quickExit() {
    state = const SafeHomeAuth();
    ref.read(appGateProvider.notifier).set(AppGate.decoy);
  }
}

final safeHomeAuthProvider = NotifierProvider.autoDispose<SafeHomeAuthController, SafeHomeAuth>(
  SafeHomeAuthController.new,
);

// ---------------------------------------------------------------------------
// Journal
// ---------------------------------------------------------------------------

class JournalState {
  const JournalState({required this.records, required this.report});

  final List<JournalRecord> records;
  final ChainReport report;

  /// The newest revision of each entry, newest incident first.
  List<JournalEntry> get entries => IncidentHashChain.latest(records);

  /// Every stored revision of [entryId], oldest first.
  List<JournalRecord> history(String entryId) => [
    for (final r in records)
      if (r.entry?.entryId == entryId) r,
  ];
}

class JournalController extends AsyncNotifier<JournalState> {
  @override
  Future<JournalState> build() => _load();

  Future<JournalState> _load() async {
    final repo = ref.read(safeHomeRepositoryProvider);
    final records = await repo.records();
    final anchor = await repo.anchor();
    return JournalState(
      records: records,
      report: IncidentHashChain.verify(records, anchor: anchor),
    );
  }

  /// Appends [entry] (a new entry or the next revision of one). Returns false
  /// when it could not be stored; nothing already stored is changed.
  Future<bool> save(JournalEntry entry) async {
    try {
      await ref.read(safeHomeRepositoryProvider).append(entry);
    } catch (_) {
      return false;
    }
    if (!ref.mounted) return true;
    state = AsyncData(await _load());
    return true;
  }

  Future<void> reload() async {
    state = AsyncData(await _load());
  }

  /// Builds the PDF and opens the share sheet. Only call after the user has
  /// confirmed the export warning.
  Future<Result<void>> exportPdf() async {
    final current = state.value ?? await _load();
    final settings = await ref.read(settingsRepositoryProvider).load();
    final bytes = await buildSafeHomePdf(
      records: current.records,
      report: current.report,
      generatedAt: ref.read(clockProvider).now(),
      name: settings.userName,
    );
    return ref
        .read(documentShareServiceProvider)
        .sharePdf(bytes, fileName: 'personal-record.pdf', subject: 'Personal record');
  }

  /// Deletes every entry, the safety plan and the encryption key.
  Future<void> eraseAll() async {
    await ref.read(safeHomeRepositoryProvider).eraseAll();
    if (ref.mounted) state = AsyncData(await _load());
  }
}

final journalControllerProvider = AsyncNotifierProvider.autoDispose<JournalController, JournalState>(
  JournalController.new,
);

// ---------------------------------------------------------------------------
// Safety plan
// ---------------------------------------------------------------------------

class SafetyPlanController extends AsyncNotifier<SafetyPlan> {
  @override
  Future<SafetyPlan> build() => ref.read(safeHomeRepositoryProvider).loadPlan();

  Future<void> toggle(String id, bool done) => _update((p) => p.toggle(id, done));

  Future<void> setNote(String id, String text) => _update((p) => p.withNote(id, text));

  Future<void> _update(SafetyPlan Function(SafetyPlan) change) async {
    final current = state.value ?? await future;
    final next = change(current);
    state = AsyncData(next);
    try {
      await ref.read(safeHomeRepositoryProvider).savePlan(next);
    } catch (_) {
      if (ref.mounted) state = AsyncData(current);
    }
  }
}

final safetyPlanProvider = AsyncNotifierProvider.autoDispose<SafetyPlanController, SafetyPlan>(
  SafetyPlanController.new,
);

/// Recordings in the evidence vault that an entry can reference.
final attachableEvidenceProvider = FutureProvider.autoDispose<List<EvidenceItem>>(
  (ref) => ref.read(audioEvidenceServiceProvider).list(),
);

/// Vault reference for an evidence file: its file name, never a full path.
String evidenceIdOf(EvidenceItem item) {
  final normalized = item.path.replaceAll(r'\', '/');
  return normalized.substring(normalized.lastIndexOf('/') + 1);
}
