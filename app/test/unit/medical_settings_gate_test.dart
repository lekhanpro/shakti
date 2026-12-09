import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/core/router/gate.dart';
import 'package:shakti/core/router/routes.dart';
import 'package:shakti/domain/entities/safety_settings.dart';

void main() {
  group('medical settings JSON', () {
    test('defaults keep Medical ID off the lock screen', () {
      const s = SafetySettings();
      expect(s.medicalIdOnLock, isFalse);
      expect(s.allergies, '');
      expect(SafetySettings.fromJson(const {}).medicalIdOnLock, isFalse);
    });

    test('round-trips medical fields', () {
      const original = SafetySettings(
        userName: 'Priya',
        bloodGroup: 'O+',
        allergies: 'Penicillin',
        medicalNotes: 'Asthma, carries inhaler',
        medicalIdOnLock: true,
      );
      final restored = SafetySettings.fromJson(original.toJson());
      expect(restored.bloodGroup, 'O+');
      expect(restored.allergies, 'Penicillin');
      expect(restored.medicalNotes, 'Asthma, carries inhaler');
      expect(restored.medicalIdOnLock, isTrue);
      expect(restored.userName, 'Priya');
    });

    test('mistyped medical fields fall back to defaults', () {
      final s = SafetySettings.fromJson(const {
        'allergies': 42,
        'medicalIdOnLock': 'yes',
      });
      expect(s.allergies, '');
      expect(s.medicalIdOnLock, isFalse);
    });

    test('copyWith keeps or replaces medical fields', () {
      const s = SafetySettings(allergies: 'Dust', medicalIdOnLock: true);
      expect(s.copyWith(userName: 'A').allergies, 'Dust');
      expect(s.copyWith(medicalIdOnLock: false).medicalIdOnLock, isFalse);
      expect(s.copyWith(allergies: 'None').allergies, 'None');
    });
  });

  group('gateRedirect', () {
    test('locked allows the lock screen and Medical ID only', () {
      expect(gateRedirect(AppGate.locked, Routes.lock), isNull);
      expect(gateRedirect(AppGate.locked, Routes.medicalId), isNull);
      for (final r in [
        Routes.home,
        Routes.ride,
        Routes.guides,
        Routes.settings,
      ]) {
        expect(gateRedirect(AppGate.locked, r), Routes.lock, reason: r);
      }
    });

    test('other gates do not expose Medical ID', () {
      expect(
        gateRedirect(AppGate.onboarding, Routes.medicalId),
        Routes.onboarding,
      );
      expect(gateRedirect(AppGate.decoy, Routes.medicalId), Routes.decoy);
      expect(gateRedirect(AppGate.emergency, Routes.medicalId), Routes.sos);
      expect(gateRedirect(AppGate.loading, Routes.medicalId), isNull);
    });

    test('unlocked reaches the new screens', () {
      for (final r in [Routes.medicalId, Routes.ride, Routes.guides]) {
        expect(gateRedirect(AppGate.unlocked, r), isNull, reason: r);
      }
      expect(gateRedirect(AppGate.unlocked, Routes.lock), Routes.home);
    });
  });
}
