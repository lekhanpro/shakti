/// Route paths. Tabs live inside the StatefulShellRoute; everything else is a
/// full-screen route on the root navigator.
abstract final class Routes {
  // Gate
  static const onboarding = '/onboarding';
  static const lock = '/lock';
  static const decoy = '/notes';

  // Tabs
  static const home = '/home';
  static const map = '/map';
  static const guard = '/guard';
  static const settings = '/settings';

  // Full-screen
  static const sos = '/sos';
  static const escort = '/escort';
  static const contacts = '/contacts';
  static const fakeCall = '/fake-call';
  static const siren = '/siren';
  static const evidence = '/evidence';
  static const fir = '/fir';
  static const safePlaces = '/safe-places';
  static const history = '/history';
  static const ride = '/ride';
  static const guides = '/guides';
  static const dangerListener = '/danger-listener';
  static const checkIns = '/check-ins';
  static const safetyPack = '/safety-pack';
  static const whereAreYou = '/where-are-you';

  /// Private journal. Only reachable while unlocked; never in decoy mode.
  static const safeHome = '/safe-home';

  /// Reachable from the lock screen too, when the user opted in.
  static const medicalId = '/medical-id';
}
