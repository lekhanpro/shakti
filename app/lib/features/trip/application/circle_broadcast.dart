import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/result.dart';
import '../../../domain/engines/engines.dart';
import '../../../domain/entities/entities.dart';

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

  /// Previews the ride SMS exactly as it would be sent, without location.
  String previewRide(RideDetails ride, String userName) => SmsComposer.ride(
    userName: userName,
    vehicle: ride.vehicle,
    plate: VehiclePlate.format(ride.plate),
    driver: ride.driver,
    destination: ride.destination,
    etaMinutes: ride.etaMinutes,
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
    final contacts = await ref.read(contactRepositoryProvider).active();
    if (contacts.isEmpty) {
      return state = const BroadcastFailed(
        'Add or resume a trusted contact first.',
      );
    }
    final sms = ref.read(smsServiceProvider);
    if (!await sms.ensurePermission()) {
      return state = const BroadcastFailed(
        'SMS permission is needed to message your circle.',
      );
    }
    final settings = await ref.read(settingsRepositoryProvider).load();
    GeoPoint? point;
    try {
      final fix = await ref
          .read(locationServiceProvider)
          .currentFix(timeout: locationTimeout);
      point = fix.valueOrNull?.point;
    } catch (_) {
      point = null;
    }
    final message = compose(
      settings.userName,
      point,
      ref.read(clockProvider).now(),
    );
    Result<int> result;
    try {
      result = await sms
          .sendToAll(contacts.map((c) => c.phone).toList(), message)
          .timeout(smsTimeout);
    } catch (_) {
      result = const Err('SMS timed out');
    }
    return state = result.when(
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
