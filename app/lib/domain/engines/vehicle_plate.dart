/// Indian vehicle registration numbers: normalisation and a loose sanity
/// check so a typo is caught before the plate is sent to guardians.
///
/// Accepts the state series (`KA 01 AB 1234`, `DL 3C AB 1234`) and the
/// Bharat series (`22 BH 1234 AA`). The check is advisory: the user may
/// still send an unusual plate, because a partial plate is better than none.
library;

abstract final class VehiclePlate {
  // The district group is lazy so the trailing number gets as many digits as
  // possible: `TN71234` is district 7, number 1234 (not 71 / 234).
  static final RegExp _state = RegExp(r'^([A-Z]{2})(\d{1,2}?)([A-Z]{0,3})(\d{1,4})$');
  static final RegExp _bharat = RegExp(r'^(\d{2})(BH)(\d{4})([A-Z]{1,2})$');

  /// Upper-cases and strips everything except letters and digits.
  static String normalize(String raw) =>
      raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  /// True when [raw] looks like a complete Indian registration number.
  static bool isPlausible(String raw) {
    final n = normalize(raw);
    final state = _state.firstMatch(n);
    if (state != null) return state.group(4)!.length == 4;
    return _bharat.hasMatch(n);
  }

  /// Groups a plate for reading aloud or over SMS, e.g. `KA 01 AB 1234`.
  /// Unrecognised input is returned normalised.
  static String format(String raw) {
    final n = normalize(raw);
    final b = _bharat.firstMatch(n);
    if (b != null) return [b[1], b[2], b[3], b[4]].join(' ');
    final s = _state.firstMatch(n);
    if (s != null) {
      var district = s[2]!;
      var series = s[3]!;
      // Delhi adds a category letter to a one-digit district: DL 3C AB 1234.
      if (s[1] == 'DL' && district.length == 1 && series.length == 3) {
        district = '$district${series[0]}';
        series = series.substring(1);
      }
      return [s[1], district, series, s[4]].where((p) => p!.isNotEmpty).join(' ');
    }
    return n;
  }
}
