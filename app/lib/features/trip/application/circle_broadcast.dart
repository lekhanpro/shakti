import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/result.dart';
import '../../../domain/engines/engines.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/services.dart';

/// What the last non-emergency broadcast to the trusted circle did.
sealed class BroadcastState {
  const BroadcastState();
}

final class BroadcastIdle extends BroadcastState {
  const BroadcastIdle();
}

final class BroadcastSending extends BroadcastState {
  const BroadcastSending();
}

final class BroadcastSent extends BroadcastState {
  const BroadcastSent(this.recipients, this.message);
  final int recipients;
  final String message;
}

final class BroadcastFailed extends BroadcastState {
  const BroadcastFailed(this.reason);
  final String reason;
}

/// Details of a ride the user is about to take.
class RideDetails {
  const RideDetails({
    required this.vehicle,
    required this.plate,
    this.driver = '',
    this.destination = '',
    this.etaMinutes,
  });

  final String vehicle;
  final String plate;
  final String driver;
  final String destination;
  final int? etaMinutes;
}

/// Sends calm, non-emergency messages to active contacts over carrier SMS:
/// a ride notice before a trip, and a one-tap "I'm safe" check-in.
///
/// These never touch the SOS path. Location is best effort with a short
/// timeout; a missing fix still sends the message.
class CircleBroadcastController extends Notifier<BroadcastState> {
  static const locationTimeout = Duration(seconds: 4);
  static const smsTimeout = Duration(seconds: 20);

  @override
  BroadcastState build() => const BroadcastIdle();

  void reset() => state = const BroadcastIdle();

  /// The last cached fix, if the location service keeps one. Used only to
  /// make previews realistic; sending always asks for a fresh fix.
  GeoPoint? lastKnownPoint() {
    final location = ref.read(locationServiceProvider);
    return location is CachedLocationService
        ? (location as CachedLocationService).cachedFix?.point
        : null;
  }

  /// Previews the ride SMS as it would be sent. Pass the last known
  /// [location] (if any) and the current [settings] (for neutral wording)
  /// so the preview and segment count stay honest.
  String previewRide(
    RideDetails ride,
    String userName, {
    GeoPoint? location,
    SafetySettings? settings,
  }) => _ride(
    ride,
    (settings ?? const SafetySettings()).copyWith(userName: userName),
    location,
    ref.read(clockProvider).now(),
  );

  /// Previews the "I'm safe" check-in as it would be sent.
  String previewCheckIn(
    String userName, {
    GeoPoint? location,
    SafetySettings? settings,
  }) => _checkIn(
    (settings ?? const SafetySettings()).copyWith(userName: userName),
    location,
    ref.read(clockProvider).now(),
  );

  static String _ride(
    RideDetails ride,
    SafetySettings s,
    GeoPoint? point,
    DateTime at,
  ) => SmsComposer.ride(
    userName: s.userName,
    vehicle: ride.vehicle,
    plate: VehiclePlate.format(ride.plate),
    driver: ride.driver,
    destination: ride.destination,
    etaMinutes: ride.etaMinutes,
    location: point,
    at: at,
    neutral: s.neutralCircleSms,
  );

  static String _checkIn(SafetySettings s, GeoPoint? point, DateTime at) =>
      SmsComposer.checkIn(
        userName: s.userName,
        location: point,
        at: at,
        neutralText: s.neutralTemplate,
      );

  Future<BroadcastState> sendRide(RideDetails ride) =>
      _send((s, point, at) => _ride(ride, s, point, at));

  Future<BroadcastState> sendCheckIn() => _send(_checkIn);

  /// "Share ETA" to a saved place, to every active contact.
  Future<BroadcastState> sendEta({required String placeName, required int minutes, bool estimated = false}) =>
      _send(
        (s, point, at) => SmsComposer.eta(
          userName: s.userName,
          placeName: placeName,
          minutes: minutes,
          location: point,
          estimated: estimated,
          neutral: s.neutralCircleSms,
          at: at,
        ),
      );

  /// A user-initiated low-battery notice to every active contact.
  Future<BroadcastState> sendLowBattery(int battery) => _send(
    (s, point, at) => SmsComposer.lowBattery(
      userName: s.userName,
      battery: battery,
      location: point,
      neutral: s.neutralCircleSms,
      at: at,
    ),
  );

  /// Previews the "Where are you?" reply as it would be sent.
  String previewWhereAmI({GeoPoint? location}) =>
      SmsComposer.whereAmI(location: location, at: ref.read(clockProvider).now());

  /// Replies to one contact (paused or not) with the current location. Only
  /// ever sent after the user picks the contact and taps send.
  Future<BroadcastState> sendWhereAmI(EmergencyContact contact) =>
      _send((s, point, at) => SmsComposer.whereAmI(location: point, at: at), phones: [contact.phone]);

  Future<BroadcastState> _send(
    String Function(SafetySettings s, GeoPoint? point, DateTime at) compose, {
    List<String>? phones,
  }) async {
    if (state is BroadcastSending) return state;
    state = const BroadcastSending();
    BroadcastState next;
    try {
      next = await _deliver(compose, phones: phones);
    } catch (_) {
      // A storage or plugin failure must never leave the UI stuck on sending.
      next = const BroadcastFailed('Something went wrong. Nothing was sent.');
    }
    if (ref.mounted) state = next;
    return next;
  }

  Future<BroadcastState> _deliver(
    String Function(SafetySettings s, GeoPoint? point, DateTime at) compose, {
    List<String>? phones,
  }) async {
    final recipients = phones ?? [for (final c in await ref.read(contactRepositoryProvider).active()) c.phone];
    if (recipients.isEmpty) {
      return const BroadcastFailed('Add or resume a trusted contact first.');
    }
    final sms = ref.read(smsServiceProvider);
    if (!await sms.ensurePermission()) {
      return const BroadcastFailed(
        'SMS permission is needed to message your circle.',
      );
    }
    var settings = const SafetySettings();
    try {
      settings = await ref.read(settingsRepositoryProvider).load();
    } catch (_) {
      // The composer falls back to a neutral name and the default wording.
    }
    GeoPoint? point;
    try {
      final fix = await ref
          .read(locationServiceProvider)
          .currentFix(timeout: locationTimeout)
          .timeout(locationTimeout + const Duration(seconds: 1));
      point = fix.valueOrNull?.point;
    } catch (_) {
      point = null;
    }
    final message = compose(settings, point, ref.read(clockProvider).now());
    Result<int> result;
    try {
      result = await sms
          .sendToAll(recipients, message)
          .timeout(smsTimeout);
    } catch (_) {
      result = const Err('SMS could not be handed to the carrier in time.');
    }
    return result.when(
      ok: (sent) => sent > 0
          ? BroadcastSent(sent, message)
          : const BroadcastFailed('No message could be handed to the carrier.'),
      err: BroadcastFailed.new,
    );
  }
}

final circleBroadcastProvider =
    NotifierProvider<CircleBroadcastController, BroadcastState>(
      CircleBroadcastController.new,
    );
