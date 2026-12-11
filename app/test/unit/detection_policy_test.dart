import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/domain/engines/detection_policy.dart';
import 'package:shakti/domain/entities/danger_listener.dart';

final t0 = DateTime(2026, 12, 11, 20);

DangerSignal kw(String label, Duration at, {double p = 1}) =>
    DangerSignal(kind: DangerSignalKind.keyword, label: label, confidence: p, at: t0.add(at));

DangerSignal snd(String label, Duration at, {double p = 0.9}) =>
    DangerSignal(kind: DangerSignalKind.sound, label: label, confidence: p, at: t0.add(at));

Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

const on = DangerListenerSettings(enabled: true, consentGiven: true);

void main() {
  group('confirmation', () {
    test('one keyword alone is not enough at balanced sensitivity', () {
      final p = DetectionPolicy(on);
      final d = p.evaluate(kw('help me', s(0)));
      expect(d.outcome, DetectionOutcome.pending);
      expect(d.hits, 1);
      expect(d.hitsRequired, 2);
    });

    test('two distinct keywords within the window confirm', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      expect(p.evaluate(kw('let me go', s(3))).outcome, DetectionOutcome.confirmed);
    });

    test('the same phrase repeated after the debounce confirms', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      expect(p.evaluate(kw('help me', s(2))).outcome, DetectionOutcome.confirmed);
    });

    test('hits further apart than the window do not combine', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      final d = p.evaluate(kw('let me go', s(9)));
      expect(d.outcome, DetectionOutcome.pending);
      expect(d.hits, 1);
    });

    test('low sensitivity needs three hits', () {
      final p = DetectionPolicy(on.copyWith(sensitivity: DangerSensitivity.low));
      expect(p.evaluate(snd('Screaming', s(0), p: 0.9)).outcome, DetectionOutcome.pending);
      expect(p.evaluate(snd('Screaming', s(2), p: 0.9)).outcome, DetectionOutcome.pending);
      expect(p.evaluate(snd('Screaming', s(4), p: 0.9)).outcome, DetectionOutcome.confirmed);
    });

    test('a keyword and a sound together confirm even at low sensitivity', () {
      final p = DetectionPolicy(on.copyWith(sensitivity: DangerSensitivity.low));
      p.evaluate(snd('Screaming', s(0)));
      expect(p.evaluate(kw('bachao', s(1))).outcome, DetectionOutcome.confirmed);
    });

    test('confirmation clears the evidence', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      p.evaluate(kw('let me go', s(1)));
      expect(p.hitsAt(t0.add(s(1))), 0);
    });
  });

  group('thresholds and debounce', () {
    test('sound below the threshold is ignored', () {
      final p = DetectionPolicy(on);
      expect(p.evaluate(snd('Screaming', s(0), p: 0.3)).outcome, DetectionOutcome.belowThreshold);
      expect(p.hitsAt(t0), 0);
    });

    test('high sensitivity accepts fainter sounds', () {
      final p = DetectionPolicy(on.copyWith(sensitivity: DangerSensitivity.high));
      expect(p.evaluate(snd('Screaming', s(0), p: 0.4)).outcome, DetectionOutcome.pending);
    });

    test('overlapping tagger windows on one event count once', () {
      final p = DetectionPolicy(on);
      p.evaluate(snd('Screaming', s(0)));
      final d = p.evaluate(snd('Screaming', s(1)));
      expect(d.outcome, DetectionOutcome.debounced);
      expect(d.hits, 1);
    });

    test('debounce is per label', () {
      final p = DetectionPolicy(on);
      p.evaluate(snd('Screaming', s(0)));
      expect(p.evaluate(snd('Shout', s(0.5))).outcome, DetectionOutcome.confirmed);
    });
  });

  group('cooldown', () {
    test('nothing confirms again within the cooldown', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      p.evaluate(kw('let me go', s(1)));
      expect(p.evaluate(kw('help me', s(10))).outcome, DetectionOutcome.coolingDown);
      expect(p.evaluate(kw('let me go', s(20))).outcome, DetectionOutcome.coolingDown);
    });

    test('confirms again after the cooldown', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      p.evaluate(kw('let me go', s(1)));
      p.evaluate(kw('help me', s(32)));
      expect(p.evaluate(kw('let me go', s(33))).outcome, DetectionOutcome.confirmed);
    });

    test('clearEvidence keeps the cooldown (a cancelled false alarm cannot loop)', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      p.evaluate(kw('let me go', s(1)));
      p.clearEvidence();
      expect(p.evaluate(kw('help me', s(5))).outcome, DetectionOutcome.coolingDown);
    });

    test('clearEvidence drops pending hits', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      p.clearEvidence();
      expect(p.evaluate(kw('let me go', s(1))).outcome, DetectionOutcome.pending);
    });

    test('reset clears the cooldown', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      p.evaluate(kw('let me go', s(1)));
      p.reset();
      p.evaluate(kw('help me', s(5)));
      expect(p.evaluate(kw('let me go', s(6))).outcome, DetectionOutcome.confirmed);
    });
  });

  group('kinds, quiet hours, battery', () {
    test('a switched-off kind is ignored', () {
      final p = DetectionPolicy(on.copyWith(soundDetection: false));
      expect(p.evaluate(snd('Screaming', s(0))).outcome, DetectionOutcome.kindDisabled);
      final q = DetectionPolicy(on.copyWith(keywordDetection: false));
      expect(q.evaluate(kw('help me', s(0))).outcome, DetectionOutcome.kindDisabled);
    });

    test('quiet hours wrap past midnight', () {
      expect(DetectionPolicy.minuteInRange(23 * 60 + 30, 23 * 60, 6 * 60), isTrue);
      expect(DetectionPolicy.minuteInRange(3 * 60, 23 * 60, 6 * 60), isTrue);
      expect(DetectionPolicy.minuteInRange(6 * 60, 23 * 60, 6 * 60), isFalse);
      expect(DetectionPolicy.minuteInRange(12 * 60, 23 * 60, 6 * 60), isFalse);
      expect(DetectionPolicy.minuteInRange(13 * 60, 9 * 60, 17 * 60), isTrue);
      expect(DetectionPolicy.minuteInRange(5, 60, 60), isFalse, reason: 'empty range');
    });

    test('signals during quiet hours are dropped and listening is blocked', () {
      final p = DetectionPolicy(on.copyWith(quietHoursEnabled: true, quietStartMinute: 19 * 60, quietEndMinute: 21 * 60));
      expect(p.evaluate(kw('help me', s(0))).outcome, DetectionOutcome.quietHours);
      expect(p.blockReason(now: t0), ListenBlock.quietHours);
      expect(p.blockReason(now: DateTime(2026, 12, 11, 22)), isNull);
    });

    test('low battery blocks unless charging; unknown battery does not', () {
      final p = DetectionPolicy(on);
      expect(p.blockReason(now: t0, batteryPercent: 10), ListenBlock.lowBattery);
      expect(p.blockReason(now: t0, batteryPercent: 10, charging: true), isNull);
      expect(p.blockReason(now: t0, batteryPercent: 50), isNull);
      expect(p.blockReason(now: t0), isNull);
      expect(p.evaluate(kw('help me', s(0)), batteryPercent: 5).outcome, DetectionOutcome.lowBattery);
    });

    test('disabled or unconsented settings block listening', () {
      expect(DetectionPolicy(const DangerListenerSettings()).blockReason(now: t0), ListenBlock.disabled);
      expect(DetectionPolicy(const DangerListenerSettings(enabled: true)).blockReason(now: t0), ListenBlock.disabled);
      expect(
        DetectionPolicy(on.copyWith(keywordDetection: false, soundDetection: false)).blockReason(now: t0),
        ListenBlock.disabled,
      );
      expect(DetectionPolicy(on).blockReason(now: t0), isNull);
    });
  });

  group('settings changes', () {
    test('changing sensitivity swaps the config and clears evidence', () {
      final p = DetectionPolicy(on);
      p.evaluate(kw('help me', s(0)));
      p.updateSettings(on.copyWith(sensitivity: DangerSensitivity.low));
      expect(p.config.hitsRequired, 3);
      expect(p.hitsAt(t0.add(s(1))), 0);
    });

    test('a fixed config survives sensitivity changes', () {
      const cfg = DetectionPolicyConfig(
        soundThreshold: 0.1,
        keywordThreshold: 0.1,
        keywordModelThreshold: 0.2,
        hitsRequired: 1,
        window: Duration(seconds: 5),
      );
      final p = DetectionPolicy(on, config: cfg);
      p.updateSettings(on.copyWith(sensitivity: DangerSensitivity.low));
      expect(p.config.hitsRequired, 1);
      expect(p.evaluate(kw('help me', s(0))).outcome, DetectionOutcome.confirmed);
    });

    test('keyword model threshold falls as sensitivity rises', () {
      final low = DetectionPolicyConfig.forSensitivity(DangerSensitivity.low).keywordModelThreshold;
      final mid = DetectionPolicyConfig.forSensitivity(DangerSensitivity.balanced).keywordModelThreshold;
      final high = DetectionPolicyConfig.forSensitivity(DangerSensitivity.high).keywordModelThreshold;
      expect(low, greaterThan(mid));
      expect(mid, greaterThan(high));
    });
  });

  group('settings JSON', () {
    test('round-trips', () {
      final v = on.copyWith(
        sensitivity: DangerSensitivity.high,
        quietHoursEnabled: true,
        quietStartMinute: 22 * 60,
        quietEndMinute: 7 * 60,
        soundDetection: false,
        minBatteryPercent: 20,
      );
      expect(DangerListenerSettings.fromJson(v.toJson()), v);
    });

    test('malformed values fall back to safe defaults', () {
      final v = DangerListenerSettings.fromJson({
        'enabled': 'yes',
        'consentGiven': 1,
        'sensitivity': 'extreme',
        'quietStartMinute': 99999,
        'minBatteryPercent': -4,
      });
      expect(v.enabled, isFalse);
      expect(v.consentGiven, isFalse);
      expect(v.sensitivity, DangerSensitivity.balanced);
      expect(v.quietStartMinute, 23 * 60);
      expect(v.minBatteryPercent, 15);
      expect(v.active, isFalse);
    });
  });
}
