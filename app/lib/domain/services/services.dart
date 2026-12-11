/// Abstract ports for every platform capability. The domain and application
/// layers depend only on these; `lib/data/services` provides the plugin-backed
/// implementations and tests provide fakes.
library;

import '../../core/result.dart';
import '../entities/entities.dart';

/// An already available location; reading this must never start or await GPS.
abstract interface class CachedLocationService {
  LocationFix? get cachedFix;
}

/// Authenticated encryption for small text records (Safe Home).
abstract interface class RecordCipher {
  /// Encrypts [plaintext] into an opaque, self-describing string.
  Future<String> seal(String plaintext);

  /// Returns the plaintext, or null when [sealed] is malformed, was made with
  /// another key, or fails authentication.
  Future<String?> open(String sealed);

  /// Forgets the key, so everything sealed with it is unreadable.
  Future<void> destroyKey();
}

/// Shares a finished document through the system share sheet. Only ever
/// called after an explicit user action.
abstract interface class DocumentShareService {
  Future<Result<void>> sharePdf(List<int> bytes, {required String fileName, required String subject});
}

/// Opens the phone dialer with a number filled in. Never places the call.
abstract interface class DialerService {
  Future<bool> dial(String number);
}

abstract interface class EvidenceExportService {
  Future<Result<void>> share(String encryptedPath);
}

abstract interface class LocationService {
  /// Best-effort current fix. Must complete within [timeout]; falls back to the
  /// last known fix, else returns [Err].
  Future<Result<LocationFix>> currentFix({Duration timeout = const Duration(seconds: 4)});

  /// Continuous fixes (used by breadcrumb streaming and geofencing).
  Stream<LocationFix> watch({Duration interval = const Duration(seconds: 10)});

  Future<bool> ensurePermission({bool background = false});

  /// Checks that device location is on, then asks for foreground permission
  /// if it has not been decided yet. Never awaits a GPS fix.
  Future<LocationAccess> requestAccess();

  /// Opens this app's system settings page (for a permanently denied permission).
  Future<bool> openAppSettings();

  /// Opens the device location settings (for location services turned off).
  Future<bool> openLocationSettings();
}

/// Result of [LocationService.requestAccess].
enum LocationAccess {
  /// Precise foreground location is available.
  granted,

  /// Only approximate location was allowed (Android 12+), often 1-3 km off.
  approximate,

  /// The user declined this time; asking again is allowed.
  denied,

  /// Android will not show the prompt again; only app settings can grant it.
  deniedForever,

  /// Device location (GPS) is switched off.
  servicesOff;

  bool get canLocate => this == granted || this == approximate;
}

abstract interface class SmsService {
  /// Sends [message] to every recipient. Returns the number actually handed to
  /// the carrier.
  Future<Result<int>> sendToAll(List<String> phones, String message);
  Future<bool> ensurePermission();
}

abstract interface class ConnectivityService {
  Future<bool> isOnline();
  Stream<bool> get onlineChanges;
}

/// How reliably a scheduled reminder will appear.
enum ReminderPrecision {
  /// At the exact minute, even in battery-saving idle.
  exact,

  /// Android may delay it by several minutes (exact alarms not allowed).
  inexact,

  /// Notifications are blocked; the reminder will not show.
  off,
}

/// Local, on-device reminders (scheduled notifications). Never uses the
/// network.
abstract interface class ReminderService {
  /// Asks for notification permission if it has not been decided yet.
  Future<bool> ensurePermission();

  /// Schedules a notification at [at] (local time), replacing any with [id].
  Future<ReminderPrecision> schedule(int id, DateTime at, {required String title, required String body});

  /// Shows a notification now.
  Future<void> showNow(int id, {required String title, required String body});

  Future<void> cancel(int id);
}

abstract interface class BatteryService {
  Future<int?> level();
}

abstract interface class HapticsService {
  Future<void> tick();
  Future<void> heavy();
  Future<void> sosPattern();
  Future<void> cancel();
}

abstract interface class SirenService {
  Future<void> start();
  Future<void> stop();
  bool get isPlaying;
}

abstract interface class StrobeService {
  Future<bool> get available;
  Future<void> start({Duration period = const Duration(milliseconds: 120)});
  Future<void> stop();
}

abstract interface class AudioEvidenceService {
  /// Starts a covert encrypted recording that auto-stops after [duration].
  /// Resolves with the encrypted file path once finished.
  Future<Result<String>> record(String incidentId, {Duration duration = const Duration(seconds: 60)});
  Future<void> stop();
  Future<List<EvidenceItem>> list();

  /// Decrypts to a temp file for playback / sharing. Caller deletes it.
  Future<Result<String>> decryptToTemp(String encryptedPath);
  Future<void> delete(String encryptedPath);
}

abstract interface class GeocodingService {
  Future<String?> reverse(GeoPoint p);
}

/// Forward geocoding (search-as-you-type). Never throws.
abstract interface class SearchService {
  /// Places matching [query], biased towards [near] when given. An empty list
  /// means no match; [Err] means the search could not run.
  Future<Result<List<PlaceResult>>> search(String query, {GeoPoint? near});
}

/// Basemap style for the safety map, as MapLibre style JSON with
/// administrative boundary layers already removed. Never throws.
abstract interface class MapStyleService {
  Future<Result<String>> style({required bool dark});
}

abstract interface class CloudDispatchService {
  /// Calls the `emergency-dispatch` edge function (Telegram + push).
  Future<Result<void>> dispatch(Incident incident, {required String userName, String? telegramChatId});
  Future<Result<void>> notifyResolved(Incident incident, {required String userName, String? telegramChatId});
}

abstract interface class SyncService {
  Future<void> enqueueIncident(Incident incident);
  Future<void> enqueueBreadcrumb(Breadcrumb b);

  /// Drains the queue; returns number of rows synced.
  Future<int> flush();
}

abstract interface class AiService {
  Future<Result<String>> chat(List<ChatMessage> history, {GeoPoint? location});
  Future<Result<String>> draftFir(FirInput input);
}

abstract interface class HavenService {
  Future<Result<List<SafeHaven>>> nearby(GeoPoint center, {double radiusM = 5000});
}

abstract interface class RoutingService {
  Future<Result<List<WalkRoute>>> walkingRoutes(GeoPoint from, GeoPoint to);
}

abstract interface class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

abstract interface class BiometricService {
  Future<bool> get available;
  Future<bool> authenticate(String reason);
}

/// Bridge to the native Kotlin guard service (power trigger,
/// FLAG_SECURE, foreground service).
abstract interface class NativeGuardService {
  Stream<TriggerSource> get triggers;
  Future<void> startGuard();
  Future<void> stopGuard();
  Future<void> setSecureScreen(bool on);
}

abstract interface class VoiceTriggerService {
  Future<bool> get available;
  Future<void> start(List<String> phrases, void Function() onMatch);
  Future<void> stop();
  bool get isListening;
}

abstract interface class ShakeSensorService {
  /// Raw accelerometer samples (m/s^2, including gravity).
  Stream<({double x, double y, double z, DateTime at})> get samples;
}

abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();
  @override
  DateTime now() => DateTime.now();
}
