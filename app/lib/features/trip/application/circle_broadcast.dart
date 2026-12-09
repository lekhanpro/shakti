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
  /// [location] (if any) so the preview and segment count stay honest.
  String previewRide(
    RideDetails ride,
    String userName, {
    GeoPoint? location,
  }) => SmsComposer.ride(
    userName: userName,
    vehicle: ride.vehicle,
    plate: VehiclePlate.format(ride.plate),
    driver: ride.driver,
    destination: ride.destination,
    etaMinutes: ride.etaMinutes,
    location: location,
    at: ref.read(clockProvider).now(),
  );

  /// Previews the "I'm safe" check-in as it would be sent.
  String previewCheckIn(String userName, {GeoPoint? location}) =>
      SmsComposer.checkIn(
        userName: userName,
        location: location,
        at: ref.read(clockProvider).now(),
      );

  Future<BroadcastState> sendRide(RideDetails ride) => _send(
    (name, point, at) => SmsComposer.ride(
      userName: name,
      vehicle: ride.vehicle,
      plate: VehiclePlate.format(ride.plate),
      driver: ride.driver,
      destination: ride.destination,
      etaMinutes: ride.etaMinutes,
      location: point,
      at: at,
    ),
  );

  Future<BroadcastState> sendCheckIn() => _send(
    (name, point, at) =>
        SmsComposer.checkIn(userName: name, location: point, at: at),
  );

  Future<BroadcastState> _send(
    String Function(String name, GeoPoint? point, DateTime at) compose,
  ) async {
    if (state is BroadcastSending) return state;
    state = const BroadcastSending();
    BroadcastState next;
    try {
      next = await _deliver(compose);
    } catch (_) {
      // A storage or plugin failure must never leave the UI stuck on sending.
      next = const BroadcastFailed('Something went wrong. Nothing was sent.');
    }
    if (ref.mounted) state = next;
    return next;
  }

  Future<BroadcastState> _deliver(
    String Function(String name, GeoPoint? point, DateTime at) compose,
  ) async {
    final contacts = await ref.read(contactRepositoryProvider).active();
    if (contacts.isEmpty) {
      return const BroadcastFailed('Add or resume a trusted contact first.');
    }
    final sms = ref.read(smsServiceProvider);
    if (!await sms.ensurePermission()) {
      return const BroadcastFailed(
        'SMS permission is needed to message your circle.',
      );
    }
    var userName = '';
    try {
      userName = (await ref.read(settingsRepositoryProvider).load()).userName;
    } catch (_) {
      // The composer falls back to a neutral name.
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
    final message = compose(userName, point, ref.read(clockProvider).now());
    Result<int> result;
    try {
      result = await sms
          .sendToAll(contacts.map((c) => c.phone).toList(), message)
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
