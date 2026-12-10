import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/router/gate.dart';
import 'package:shakti/core/router/routes.dart';

void main() {
  test('cancelling an SOS leaves the emergency screen for home', () {
    // Regression: swipe-to-cancel returned the gate to unlocked while the
    // router stayed on /sos, which renders nothing in the idle phase.
    expect(gateRedirect(AppGate.unlocked, Routes.sos), Routes.home);
  });

  test('a live emergency pins every location to /sos', () {
    expect(gateRedirect(AppGate.emergency, Routes.home), Routes.sos);
    expect(gateRedirect(AppGate.emergency, Routes.sos), isNull);
  });

  test('cancelling from the lock screen returns to the lock screen', () {
    expect(gateRedirect(AppGate.locked, Routes.sos), Routes.lock);
  });

  test('unlocked tabs and utility routes are not redirected', () {
    for (final route in [Routes.home, Routes.map, Routes.contacts, Routes.history]) {
      expect(gateRedirect(AppGate.unlocked, route), isNull, reason: route);
    }
  });
}
