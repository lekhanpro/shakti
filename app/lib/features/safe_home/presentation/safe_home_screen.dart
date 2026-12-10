import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/pin_pad.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/repositories/repositories.dart';
import '../../../domain/services/services.dart';
import '../../home/application/home_providers.dart';
import '../application/safe_home_controller.dart';
import 'help_tab.dart';
import 'journal_tab.dart';
import 'plan_tab.dart';

/// Safe Home: a private journal, safety plan and rights guide.
///
/// Reachable only from Settings while the app is unlocked (the router sends
/// every other gate elsewhere). Asks for the PIN on every open, keeps the
/// screen out of screenshots and the app switcher, re-locks when the app is
/// hidden, and has a quick exit to the plain notes screen.
class SafeHomeScreen extends ConsumerStatefulWidget {
  const SafeHomeScreen({super.key});

  @override
  ConsumerState<SafeHomeScreen> createState() => _SafeHomeScreenState();
}

class _SafeHomeScreenState extends ConsumerState<SafeHomeScreen> {
  // Read up front: `ref` cannot be used from dispose().
  late final NativeGuardService _guard;
  late final SettingsRepository _settings;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _guard = ref.read(nativeGuardServiceProvider);
    _settings = ref.read(settingsRepositoryProvider);
    unawaited(_secure(true));
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (mounted) ref.read(safeHomeAuthProvider.notifier).lock();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    // Back to whatever the user chose in Settings.
    unawaited(_restoreSecure());
    super.dispose();
  }

  Future<void> _secure(bool on) async {
    try {
      await _guard.setSecureScreen(on);
    } catch (_) {}
  }

  Future<void> _restoreSecure() async {
    try {
      await _guard.setSecureScreen((await _settings.load()).secureScreen);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(safeHomeAuthProvider);
    // When Safe Home locks (app hidden, gate change, quick exit), also close
    // the editor and any dialog above it so no decrypted text stays visible.
    ref.listen<SafeHomeAuth>(safeHomeAuthProvider, (prev, next) {
      if (!(prev?.unlocked ?? false) || next.unlocked || !mounted) return;
      final route = ModalRoute.of(context);
      Navigator.of(context).popUntil((r) => r == route || r.isFirst);
    });
    final body = auth.unlocked ? const _Unlocked() : _Reauth(auth: auth);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Safe Home'),
          actions: const [QuickExitButton()],
          bottom: auth.unlocked
              ? const TabBar(
                  tabs: [
                    Tab(text: 'Journal'),
                    Tab(text: 'Plan'),
                    Tab(text: 'Help'),
                  ],
                )
              : null,
        ),
        body: ShaktiBackdrop(child: SafeArea(top: false, child: body)),
      ),
    );
  }
}

/// Always-visible exit to the plain notes screen.
class QuickExitButton extends ConsumerWidget {
  const QuickExitButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(right: ShaktiSpace.xs),
    child: Semantics(
      button: true,
      label: 'Quick exit',
      excludeSemantics: true,
      child: TextButton.icon(
        key: const ValueKey('safe-home-quick-exit'),
        style: TextButton.styleFrom(minimumSize: const Size(ShaktiSize.minTap, ShaktiSize.minTap)),
        onPressed: () => ref.read(safeHomeAuthProvider.notifier).quickExit(),
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Exit'),
      ),
    ),
  );
}

class _Reauth extends ConsumerStatefulWidget {
  const _Reauth({required this.auth});

  final SafeHomeAuth auth;

  @override
  ConsumerState<_Reauth> createState() => _ReauthState();
}

class _ReauthState extends ConsumerState<_Reauth> {
  final _pad = GlobalKey<PinPadState>();

  @override
  void didUpdateWidget(covariant _Reauth old) {
    super.didUpdateWidget(old);
    if (widget.auth.error != null && widget.auth.error != old.auth.error) _pad.currentState?.clear();
  }

  @override
  Widget build(BuildContext context) {
    final bio = ref.watch(liveSettingsProvider).value?.biometricUnlock ?? false;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: ShaktiSpace.screen.copyWith(top: ShaktiSpace.lg, bottom: ShaktiSpace.lg),
      children: [
        Semantics(
          header: true,
          child: Text('Enter your PIN', style: t.headlineSmall, textAlign: TextAlign.center),
        ),
        const SizedBox(height: ShaktiSpace.xs),
        Text(
          'Safe Home is private. It asks for your PIN every time it opens.',
          style: t.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: ShaktiSpace.lg),
        PinPad(
          key: _pad,
          enabled: !widget.auth.busy,
          errorText: widget.auth.error,
          submitLabel: 'Open',
          onSubmit: (pin) => ref.read(safeHomeAuthProvider.notifier).unlockWithPin(pin),
        ),
        if (bio)
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(ShaktiSize.minTap, ShaktiSize.minTap)),
              onPressed: () => ref.read(safeHomeAuthProvider.notifier).unlockWithBiometrics(),
              icon: const Icon(Icons.fingerprint_rounded),
              label: const Text('Use biometrics'),
            ),
          ),
      ],
    );
  }
}

class _Unlocked extends StatelessWidget {
  const _Unlocked();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      Expanded(child: TabBarView(children: [JournalTab(), PlanTab(), HelpTab()])),
      HelplineBar(),
    ],
  );
}

/// One tap to the dialer for 112, 181 and 1091. Nothing is called
/// automatically; the dialer opens with the number filled in.
class HelplineBar extends ConsumerWidget {
  const HelplineBar({super.key});

  static const numbers = [('112', 'Emergency'), ('181', 'Women Helpline'), ('1091', 'Women police')];

  @override
  Widget build(BuildContext context, WidgetRef ref) => Material(
    color: context.shakti.surface,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: ShaktiSpace.md, vertical: ShaktiSpace.xs),
      child: Row(
        children: [
          for (final (i, (number, label)) in numbers.indexed) ...[
            if (i > 0) const SizedBox(width: ShaktiSpace.xs),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Call $number, $label',
                excludeSemantics: true,
                child: OutlinedButton(
                  key: ValueKey('safe-home-call-$number'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(ShaktiSize.minTap, ShaktiSize.minTap),
                    padding: const EdgeInsets.symmetric(horizontal: ShaktiSpace.xs),
                    foregroundColor: number == '112' ? context.shakti.sosGlow : context.shakti.accent,
                  ),
                  onPressed: () => ref.read(dialerServiceProvider).dial(number),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('Call $number')),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
