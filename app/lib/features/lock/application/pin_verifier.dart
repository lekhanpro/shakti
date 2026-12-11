import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/engines/pin_hasher.dart';
import '../../home/application/home_providers.dart';

enum PinVerdict {
  /// The user's own PIN.
  primary,

  /// The duress (decoy) PIN: look like success, raise a silent SOS.
  duress,
  wrong,
}

/// Checks [pin] against the stored primary and duress hashes. A missing
/// primary hash never verifies: the PIN is mandatory.
Future<PinVerdict> verifyPin(Ref ref, String pin) async {
  try {
    final store = ref.read(secureStoreProvider);
    final primary = await store.read(PinKeys.primary);
    if (primary != null && primary.isNotEmpty && await PinHasher.verify(pin, primary)) return PinVerdict.primary;
    final decoy = await store.read(PinKeys.decoy);
    if (decoy != null && decoy.isNotEmpty && await PinHasher.verify(pin, decoy)) return PinVerdict.duress;
  } catch (_) {
    // Storage failure: treat as wrong; the caller keeps protecting.
  }
  return PinVerdict.wrong;
}
