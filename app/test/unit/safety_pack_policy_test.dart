import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/domain/engines/safety_pack_policy.dart';
import 'package:shakti/domain/entities/entities.dart';

SafeHaven _h(String id, double lat, HavenCategory c) =>
    SafeHaven(id: id, name: id, category: c, point: GeoPoint(lat, 77.5946));

void main() {
  final now = DateTime(2026, 12, 11, 12);
  const me = GeoPoint(12.9716, 77.5946);

  group('SafetyPackPolicy', () {
    test('age labels', () {
      expect(SafetyPackPolicy.ageLabel(now, now), 'just now');
      expect(SafetyPackPolicy.ageLabel(now.subtract(const Duration(minutes: 12)), now), '12 min ago');
      expect(SafetyPackPolicy.ageLabel(now.subtract(const Duration(hours: 3)), now), '3 h ago');
      expect(SafetyPackPolicy.ageLabel(now.subtract(const Duration(days: 1)), now), '1 day ago');
      expect(SafetyPackPolicy.ageLabel(now.subtract(const Duration(days: 5)), now), '5 days ago');
    });

    test('stale after 30 days', () {
      HavenPack pack(int days) => HavenPack(
        center: me,
        radiusM: 5000,
        updatedAt: now.subtract(Duration(days: days)),
        count: 1,
      );
      expect(SafetyPackPolicy.isStale(pack(30), now), isFalse);
      expect(SafetyPackPolicy.isStale(pack(31), now), isTrue);
    });

    test('around uses the pack radius (at least 5 km) and sorts nearest first', () {
      final havens = [
        _h('far', 13.0616, HavenCategory.police), // ~10 km north
        _h('near', 12.9806, HavenCategory.hospital), // ~1 km
        _h('mid', 13.0136, HavenCategory.shelter), // ~4.7 km
      ];
      expect(SafetyPackPolicy.around(me, havens).map((h) => h.id), ['near', 'mid']);
      final small = HavenPack(center: me, radiusM: 1000, updatedAt: now, count: 3);
      expect(SafetyPackPolicy.around(me, havens, pack: small).map((h) => h.id), ['near', 'mid']);
      final big = HavenPack(center: me, radiusM: 15000, updatedAt: now, count: 3);
      expect(SafetyPackPolicy.around(me, havens, pack: big).map((h) => h.id), ['near', 'mid', 'far']);
    });

    test('counts and radius labels', () {
      final counts = SafetyPackPolicy.countByCategory([
        _h('a', 1, HavenCategory.police),
        _h('b', 1, HavenCategory.police),
        _h('c', 1, HavenCategory.pharmacy),
      ]);
      expect(counts[HavenCategory.police], 2);
      expect(counts[HavenCategory.pharmacy], 1);
      expect(counts[HavenCategory.shelter], 0);
      expect(SafetyPackPolicy.radiusLabel(10000), '10 km');
      expect(SafetyPackPolicy.radiusChoicesM, contains(SafetyPackPolicy.defaultRadiusM));
      expect(SafetyPackPolicy.radiusChoicesM.reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(15000));
    });
  });

  group('HavenPack json', () {
    test('round trip', () {
      final p = HavenPack(center: me, radiusM: 10000, updatedAt: now, count: 42, label: 'Bengaluru');
      final back = HavenPack.fromJson(p.toJson())!;
      expect(back.center, me);
      expect(back.radiusM, 10000);
      expect(back.updatedAt, now);
      expect(back.count, 42);
      expect(back.label, 'Bengaluru');
    });

    test('rejects broken records', () {
      expect(HavenPack.fromJson(null), isNull);
      expect(HavenPack.fromJson({'lat': 1, 'lng': 2, 'radiusM': 0, 'updatedAt': '$now'}), isNull);
      expect(HavenPack.fromJson({'lat': 100, 'lng': 2, 'radiusM': 5, 'updatedAt': '$now'}), isNull);
      expect(HavenPack.fromJson({'lat': 1, 'lng': 2, 'radiusM': 5}), isNull);
      final p = HavenPack.fromJson({'lat': 1, 'lng': 2, 'radiusM': 5, 'updatedAt': '$now'})!;
      expect(p.count, 0);
      expect(p.label, '');
    });
  });

  group('EtaEstimator', () {
    test('route seconds round up, minimum one minute', () {
      expect(EtaEstimator.fromRouteSeconds(0), 1);
      expect(EtaEstimator.fromRouteSeconds(60), 1);
      expect(EtaEstimator.fromRouteSeconds(61), 2);
      expect(EtaEstimator.fromRouteSeconds(600), 10);
    });

    test('straight-line walking estimate includes a detour factor', () {
      // ~1 km north: 1000 * 1.3 / 1.25 = 1040 s -> 18 min.
      final m = EtaEstimator.walkingMinutes(me, const GeoPoint(12.98059, 77.5946));
      expect(m, inInclusiveRange(17, 18));
      expect(EtaEstimator.walkingMinutes(me, me), 1);
    });
  });

  group('BatteryAdvisor', () {
    test('warns at or below 15% only during a session and only once', () {
      expect(BatteryAdvisor.shouldWarn(level: 15, sessionActive: true, warned: false), isTrue);
      expect(BatteryAdvisor.shouldWarn(level: 16, sessionActive: true, warned: false), isFalse);
      expect(BatteryAdvisor.shouldWarn(level: 10, sessionActive: false, warned: false), isFalse);
      expect(BatteryAdvisor.shouldWarn(level: 10, sessionActive: true, warned: true), isFalse);
      expect(BatteryAdvisor.shouldWarn(level: null, sessionActive: true, warned: false), isFalse);
      expect(BatteryAdvisor.shouldWarn(level: -1, sessionActive: true, warned: false), isFalse);
    });

    test('re-arms only after charging to 20% or when the session ends', () {
      expect(BatteryAdvisor.nextWarned(level: 14, warned: true, sessionActive: true), isTrue);
      expect(BatteryAdvisor.nextWarned(level: 19, warned: true, sessionActive: true), isTrue);
      expect(BatteryAdvisor.nextWarned(level: 20, warned: true, sessionActive: true), isFalse);
      expect(BatteryAdvisor.nextWarned(level: 10, warned: true, sessionActive: false), isFalse);
      expect(BatteryAdvisor.nextWarned(level: null, warned: true, sessionActive: true), isTrue);
    });
  });
}
