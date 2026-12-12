import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai_guard/presentation/ai_guard_screen.dart';
import '../../features/ai_guard/presentation/fir_screen.dart';
import '../../features/check_in/presentation/check_in_screen.dart';
import '../../features/check_in/presentation/safety_prompts_listener.dart';
import '../../features/contacts/presentation/contacts_screen.dart';
import '../../features/danger_listener/presentation/danger_listener_screen.dart';
import '../../features/de_escalation/presentation/fake_call_screen.dart';
import '../../features/de_escalation/presentation/siren_screen.dart';
import '../../features/escort/presentation/escort_screen.dart';
import '../../features/evidence_vault/presentation/evidence_screen.dart';
import '../../features/guides/presentation/guides_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/lock/presentation/decoy_notes_screen.dart';
import '../../features/lock/presentation/lock_screen.dart';
import '../../features/medical/presentation/medical_id_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/panic/presentation/history_screen.dart';
import '../../features/panic/presentation/sos_screen.dart';
import '../../features/safe_home/presentation/safe_home_screen.dart';
import '../../features/safety_map/presentation/safety_map_screen.dart';
import '../../features/safety_map/presentation/safety_pack_screen.dart';
import '../../features/settings/presentation/safe_places_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/trip/presentation/ride_screen.dart';
import '../../features/trip/presentation/where_are_you_screen.dart';
import 'app_shell.dart';
import 'gate.dart';
import 'routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Router with a redirect gate driven by [appGateProvider]:
/// onboarding -> lock -> (decoy | app). Active incidents force `/sos`.
final appRouterProvider = Provider<GoRouter>((ref) {
  final gate = ValueNotifier<AppGate>(ref.read(appGateProvider));
  ref.listen<AppGate>(appGateProvider, (_, next) => gate.value = next);
  ref.onDispose(gate.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.home,
    refreshListenable: gate,
    redirect: (context, state) => gateRedirect(gate.value, state.matchedLocation),
    routes: [
      GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: Routes.lock, builder: (_, _) => const LockScreen()),
      GoRoute(path: Routes.decoy, builder: (_, _) => const DecoyNotesScreen()),
      StatefulShellRoute.indexedStack(
        // The escort warning must reach the user on any tab or pushed screen.
        builder: (context, state, shell) =>
            SafetyPromptsListener(child: EscortWarningListener(child: AppShell(shell: shell))),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.map, builder: (_, _) => const SafetyMapScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.guard, builder: (_, _) => const AiGuardScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen())]),
        ],
      ),
      GoRoute(
        path: Routes.sos,
        pageBuilder: (_, _) => const NoTransitionPage(child: SosScreen()),
      ),
      GoRoute(path: Routes.contacts, builder: (_, _) => const ContactsScreen()),
      GoRoute(
        path: Routes.fakeCall,
        pageBuilder: (_, _) => const NoTransitionPage(child: FakeCallScreen()),
      ),
      GoRoute(path: Routes.siren, builder: (_, _) => const SirenScreen()),
      GoRoute(path: Routes.evidence, builder: (_, _) => const EvidenceScreen()),
      GoRoute(
        path: Routes.fir,
        // History passes the incident id so the draft starts from it.
        builder: (_, state) => FirScreen(incidentId: state.extra is String ? state.extra! as String : null),
      ),
      GoRoute(path: Routes.safePlaces, builder: (_, _) => const SafePlacesScreen()),
      GoRoute(path: Routes.history, builder: (_, _) => const HistoryScreen()),
      // Walk with me left the tab bar for the Tools menu; Ride Safe and the
      // Home session card push it too.
      GoRoute(path: Routes.escort, builder: (_, _) => const EscortScreen()),
      GoRoute(path: Routes.ride, builder: (_, _) => const RideScreen()),
      GoRoute(path: Routes.guides, builder: (_, _) => const GuidesScreen()),
      GoRoute(path: Routes.checkIns, builder: (_, _) => const CheckInScreen()),
      GoRoute(path: Routes.safetyPack, builder: (_, _) => const SafetyPackScreen()),
      GoRoute(path: Routes.whereAreYou, builder: (_, _) => const WhereAreYouScreen()),
      GoRoute(path: Routes.medicalId, builder: (_, _) => const MedicalIdScreen()),
      GoRoute(path: Routes.safeHome, builder: (_, _) => const SafeHomeScreen()),
      GoRoute(path: Routes.dangerListener, builder: (_, _) => const DangerListenerScreen()),
    ],
  );
});
