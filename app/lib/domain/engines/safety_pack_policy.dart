/// Rules for the offline safety pack, the walking ETA estimate and the
/// low-battery warning. Pure Dart so every boundary is unit-tested.
library;

import '../entities/entities.dart';
import 'proximity.dart';

abstract final class SafetyPackPolicy {
  /// Radius choices offered to the user. Capped at 15 km: Overpass queries
  /// beyond that are slow on the public endpoints and often time out.
  static const radiusChoicesM = [5000.0, 10000.0, 15000.0];
  static const defaultRadiusM = 10000.0;

  /// A pack older than this is shown as out of date.
  static const staleAfter = Duration(days: 30);

  static bool isStale(HavenPack pack, DateTime now) => now.difference(pack.updatedAt) > staleAfter;

  /// "just now", "12 min ago", "3 h ago", "5 days ago".
  static String ageLabel(DateTime updatedAt, DateTime now) {
    final d = now.difference(updatedAt);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    final days = d.inDays;
    return days == 1 ? '1 day ago' : '$days days ago';
  }

  /// Places from the pack that are relevant around [me]: inside the pack
  /// radius of [me] (or the default 5 km when there is no pack), nearest first.
  static List<SafeHaven> around(GeoPoint me, List<SafeHaven> havens, {HavenPack? pack}) {
    final radius = pack == null ? 5000.0 : (pack.radiusM < 5000 ? 5000.0 : pack.radiusM);
    return Proximity.sortByDistance(me, havens.where((h) => Proximity.within(me, h.point, radius)).toList());
  }

  /// Saved places per category, for the pack summary.
  static Map<HavenCategory, int> countByCategory(List<SafeHaven> havens) => {
    for (final c in HavenCategory.values) c: havens.where((h) => h.category == c).length,
  };

  static String radiusLabel(double m) => '${(m / 1000).round()} km';
}

abstract final class EtaEstimator {
  /// Typical walking pace, metres per second (about 4.5 km/h).
  static const walkingMps = 1.25;

  /// Streets are rarely straight: straight-line distance times this factor.
  static const detourFactor = 1.3;

  /// Minutes from a known route duration, rounded up, at least 1.
  static int fromRouteSeconds(double seconds) => seconds <= 60 ? 1 : (seconds / 60).ceil();

  /// Rough walking minutes between two points when no route is available.
  static int walkingMinutes(GeoPoint from, GeoPoint to) =>
      fromRouteSeconds(Proximity.haversineM(from, to) * detourFactor / walkingMps);
}

abstract final class BatteryAdvisor {
  /// Warn at or below this level while a walk or check-in is running.
  static const warnAtPercent = 15;

  /// After a warning, warn again only once the level was back at or above
  /// this (charging), so a level hovering at 14-15% does not nag.
  static const rearmAtPercent = 20;

  /// Whether to show the low-battery offer now. [warned] is true once it was
  /// shown in the current session.
  static bool shouldWarn({required int? level, required bool sessionActive, required bool warned}) =>
      sessionActive && !warned && level != null && level >= 0 && level <= warnAtPercent;

  /// Next value of the "already warned" flag for a new [level] reading.
  static bool nextWarned({required int? level, required bool warned, required bool sessionActive}) {
    if (!sessionActive) return false;
    if (level != null && level >= rearmAtPercent) return false;
    return warned;
  }
}
