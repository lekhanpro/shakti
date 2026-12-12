import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/misc.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as maplibre;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/backend_config.dart';
import 'core/di/providers.dart';
import 'data/audio/sherpa_danger_detector.dart';
import 'data/local/app_database.dart';
import 'data/repositories/danger_listener_settings_repository.dart';
import 'data/repositories/drift_repositories.dart';
import 'data/remote/nominatim_geocoding_service.dart';
import 'data/remote/openfreemap_style_service.dart';
import 'data/remote/osrm_routing_service.dart';
import 'data/remote/overpass_haven_service.dart';
import 'data/remote/photon_search_service.dart';
import 'data/remote/supabase_functions.dart';
import 'data/repositories/safe_home_repository.dart';
import 'data/services/aes_record_cipher.dart';
import 'data/services/document_services.dart';
import 'data/services/local_reminder_service.dart';
import 'data/services/native_guard_service.dart';
import 'data/services/platform_services.dart';
import 'data/services/platform_evidence.dart';
import 'data/services/sync_service_impl.dart';
import 'domain/services/services.dart';

Future<List<Override>> bootstrap() async {
  final db = AppDatabase.open();
  final connectivity = PlatformConnectivityService();
  final location = PlatformLocationService();
  const store = PlatformSecureStore();
  final audio = PlatformAudioEvidenceService(store);
  final siren = PlatformSirenService();
  unawaited(location.warmCache());
  // OpenFreeMap asks clients to identify themselves. Fire and forget: the map
  // is never on the SOS path and must not delay startup.
  try {
    unawaited(
      maplibre.setHttpHeaders({'User-Agent': shaktiUserAgent}).catchError((Object _) {}),
    );
  } catch (_) {}
  try {
    await audio.cleanInterruptedFiles();
  } catch (_) {
    /* Storage cleanup must not prevent emergency startup. */
  }
  const url = String.fromEnvironment('SUPABASE_URL');
  const anon = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );
  SupabaseClient? client;
  // A placeholder key would make every cloud call fail at sign-in while the
  // UI claimed online AI; treat it as "not configured" so offline tools show.
  final configProblem = backendConfigProblem(url, anon);
  if (configProblem != null) {
    developer.log('Cloud backend disabled: $configProblem', name: 'shakti.bootstrap');
  } else {
    try {
      await Supabase.initialize(url: url, publishableKey: anon);
      client = Supabase.instance.client;
    } catch (_) {
      // A cloud configuration/storage failure must not prevent local SOS startup.
    }
  }
  final cloud = client;
  Future<void>? signingIn;
  Future<void> authenticate() async {
    if (cloud == null) throw StateError('Cloud backend is not configured');
    final session = cloud.auth.currentSession;
    if (session != null && !session.isExpired) return;
    await (signingIn ??= (session == null ? cloud.auth.signInAnonymously() : cloud.auth.refreshSession())
            .then<void>((_) {})
            .whenComplete(() => signingIn = null))
        .timeout(const Duration(seconds: 12));
  }

  Future<({Object? data, int status})> invoke(String fn, Map<String, Object?> body) async {
    try {
      await authenticate();
    } on TimeoutException {
      // Report a slow sign-in as an auth problem, not a slow AI reply.
      throw const AuthException('Sign-in timed out', code: 'timeout');
    }
    return supabaseInvoker(cloud!)(fn, body);
  }

  final sync = SyncServiceImpl(
    db,
    cloud == null ? const NullRemoteSink() : _AuthenticatedSink(cloud, authenticate),
    connectivity,
    const SystemClock(),
  );
  sync.start();
  final retry = Timer.periodic(const Duration(seconds: 15), (_) {
    unawaited(sync.flush().catchError((Object _) => 0));
  });
  return [
    contactRepositoryProvider.overrideWith((ref) {
      ref.onDispose(() {
        retry.cancel();
        unawaited(sync.dispose());
        unawaited(db.close());
        unawaited(siren.dispose());
      });
      return DriftContactRepository(db);
    }),
    incidentRepositoryProvider.overrideWithValue(DriftIncidentRepository(db)),
    settingsRepositoryProvider.overrideWithValue(DriftSettingsRepository(db)),
    havenCacheRepositoryProvider.overrideWithValue(DriftHavenCacheRepository(db)),
    safePlaceRepositoryProvider.overrideWithValue(DriftSafePlaceRepository(db)),
    chatRepositoryProvider.overrideWithValue(DriftChatRepository(db)),
    checkInScheduleRepositoryProvider.overrideWithValue(DriftCheckInScheduleRepository(db)),
    reminderServiceProvider.overrideWithValue(LocalReminderService()),
    locationServiceProvider.overrideWithValue(location),
    smsServiceProvider.overrideWithValue(PlatformSmsService()),
    connectivityServiceProvider.overrideWithValue(connectivity),
    batteryServiceProvider.overrideWithValue(PlatformBatteryService()),
    hapticsServiceProvider.overrideWithValue(PlatformHapticsService()),
    sirenServiceProvider.overrideWithValue(siren),
    strobeServiceProvider.overrideWithValue(PlatformStrobeService()),
    audioEvidenceServiceProvider.overrideWithValue(audio),
    evidenceExportServiceProvider.overrideWithValue(PlatformEvidenceExportService(audio)),
    geocodingServiceProvider.overrideWithValue(NominatimGeocodingService()),
    cloudDispatchServiceProvider.overrideWithValue(
      cloud == null ? const OfflineCloudDispatch() : SupabaseCloudDispatchService(invoke),
    ),
    syncServiceProvider.overrideWithValue(sync),
    aiServiceProvider.overrideWithValue(cloud == null ? const OfflineAiService() : SupabaseAiService(invoke)),
    aiBackendConfiguredProvider.overrideWithValue(cloud != null),
    havenServiceProvider.overrideWithValue(OverpassHavenService()),
    routingServiceProvider.overrideWithValue(OsrmRoutingService()),
    searchServiceProvider.overrideWithValue(PhotonSearchService()),
    mapStyleServiceProvider.overrideWithValue(OpenFreeMapStyleService(cacheDir: getApplicationSupportDirectory)),
    secureStoreProvider.overrideWithValue(store),
    biometricServiceProvider.overrideWithValue(PlatformBiometricService()),
    nativeGuardServiceProvider.overrideWithValue(MethodChannelNativeGuardService()),
    voiceTriggerServiceProvider.overrideWithValue(PlatformVoiceTriggerService()),
    shakeSensorServiceProvider.overrideWithValue(PlatformShakeSensorService()),
    safeHomeRepositoryProvider.overrideWithValue(DriftSafeHomeRepository(db, AesRecordCipher(store), store)),
    documentShareServiceProvider.overrideWithValue(PlatformDocumentShareService()),
    dialerServiceProvider.overrideWithValue(const PlatformDialerService()),
    dangerDetectorProvider.overrideWithValue(SherpaDangerDetector()),
    dangerListenerSettingsRepositoryProvider.overrideWithValue(DriftDangerListenerSettingsRepository(db)),
  ];
}

class _AuthenticatedSink implements RemoteSink {
  _AuthenticatedSink(SupabaseClient client, this.authenticate) : sink = SupabaseRemoteSink(client);
  final SupabaseRemoteSink sink;
  final Future<void> Function() authenticate;
  @override
  Future<void> upsertIncident(Map<String, Object?> row) async {
    await authenticate();
    await sink.upsertIncident(row);
  }

  @override
  Future<void> insertBreadcrumbs(List<Map<String, Object?>> rows) async {
    await authenticate();
    await sink.insertBreadcrumbs(rows);
  }
}
