// Renders README screenshots of real screens with fictional data.
//
// Skipped unless SHAKTI_SCREENSHOTS=1, so `flutter test` and CI never write
// files. Run from app/:
//   SHAKTI_SCREENSHOTS=1 SHAKTI_SHOTS_DIR=<dir> flutter test test/_preview
// Then frame the raw PNGs with docs/assets/screenshots/frame.mjs.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/app.dart';
import 'package:shakti/core/router/app_router.dart';
import 'package:shakti/core/router/gate.dart';
import 'package:shakti/core/router/routes.dart';
import 'package:shakti/domain/engines/pin_hasher.dart';
import 'package:shakti/domain/entities/danger_listener.dart';
import 'package:shakti/domain/entities/entities.dart';
import 'package:shakti/features/check_in/application/check_in_controller.dart';
import 'package:shakti/features/home/application/home_providers.dart';
import 'package:shakti/features/panic/application/panic_controller.dart';

import '../fakes/fakes.dart';

final _enabled = Platform.environment['SHAKTI_SCREENSHOTS'] == '1';
final _outDir = Platform.environment['SHAKTI_SHOTS_DIR'] ?? 'build/screenshots';

/// A tall Android phone in logical pixels; captured at 2.5x.
const _size = Size(412, 892);
const _pixelRatio = 2.5;
const _boundary = ValueKey('shot');

Future<void> _loadFonts() async {
  Future<void> load(String family, List<Future<ByteData>> files) async {
    final loader = FontLoader(family);
    files.forEach(loader.addFont);
    await loader.load();
  }

  Future<ByteData> file(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());

  final flex = rootBundle.load('assets/fonts/GoogleSansFlex-Variable.ttf');
  await load('Google Sans Flex', [flex]);
  // Unstyled framework text (dialogs, snackbars) falls back to Roboto.
  await load('Roboto', [rootBundle.load('assets/fonts/GoogleSansFlex-Variable.ttf')]);
  await load('Nunito', [
    rootBundle.load('assets/fonts/Nunito-Regular.ttf'),
    rootBundle.load('assets/fonts/Nunito-SemiBold.ttf'),
    rootBundle.load('assets/fonts/Nunito-Bold.ttf'),
  ]);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'D:\tools\flutter';
  await load('MaterialIcons', [
    file('$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf'),
  ]);
}

/// Fictional people and places. Numbers follow the 98765 xxxxx placeholder style.
Fakes _fakes({bool dark = false}) {
  final f = Fakes();
  f.settings.settings = SafetySettings(
    onboardingComplete: true,
    userName: 'Meera',
    appearance: dark ? AppearancePreference.dark : AppearancePreference.light,
    bloodGroup: 'B+',
    showSafeHome: true,
  );
  f.contacts.contacts = const [
    EmergencyContact(id: 'a', name: 'Amma', phone: '+919876500001', relationship: 'Mother'),
    EmergencyContact(id: 'b', name: 'Priya', phone: '+919876500002', relationship: 'Friend', priority: 2),
    EmergencyContact(id: 'c', name: 'Ravi', phone: '+919876500003', relationship: 'Brother', priority: 3),
  ];
  f.safePlaces.places = const [
    SafePlace(id: 'home', name: 'Home', point: GeoPoint(12.9680, 77.6000)),
    SafePlace(id: 'college', name: 'College', point: GeoPoint(12.9790, 77.5910)),
    SafePlace(id: 'work', name: 'Work', point: GeoPoint(12.9750, 77.6060)),
  ];
  return f;
}

Future<ProviderContainer> _app(WidgetTester tester, Fakes f, {String? pin}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (pin != null) {
    await tester.runAsync(() async {
      f.secureStore.map[PinKeys.primary] = await PinHasher.hash(pin, iterations: 1000);
    });
  }
  final c = ProviderContainer(overrides: f.overrides());
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const RepaintBoundary(
        key: _boundary,
        child: MediaQuery(
          data: MediaQueryData(size: _size, disableAnimations: true),
          child: ShaktiApp(),
        ),
      ),
    ),
  );
  await _settle(tester);
  if (c.read(appGateProvider) != AppGate.unlocked) {
    c.read(appGateProvider.notifier).set(AppGate.unlocked);
    await _settle(tester);
  }
  return c;
}

/// Fixed pumps: the orb and live pulse never settle.
Future<void> _settle(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _go(WidgetTester tester, ProviderContainer c, String route, {bool push = false}) async {
  final router = c.read(appRouterProvider);
  if (push) {
    unawaited(router.push(route));
  } else {
    router.go(route);
  }
  await _settle(tester);
}

Future<void> _shoot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundary));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final out = File('$_outDir/$name.png');
    await out.parent.create(recursive: true);
    await out.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _close(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 40));
  c.dispose();
}

void main() {
  setUpAll(() async {
    if (_enabled) await _loadFonts();
  });

  void shot(String description, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(description, body, skip: !_enabled);

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    shot('home $mode', (tester) async {
      final c = await _app(tester, _fakes(dark: dark));
      await _shoot(tester, 'home-$mode');
      await _close(tester, c);
    });

    shot('tools $mode', (tester) async {
      final c = await _app(tester, _fakes(dark: dark));
      await tester.tap(find.byKey(const ValueKey('dock-tools')).first);
      await _settle(tester, 12);
      await _shoot(tester, 'tools-$mode');
      await _close(tester, c);
    });

    shot('map $mode', (tester) async {
      final f = _fakes(dark: dark);
      // A valid (empty) style: the MapLibre platform view cannot paint in a
      // widget test, so the basemap stays blank instead of showing an error.
      f.mapStyle.error = null;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
        return call.method == 'create' ? 1 : null;
      });
      // Answer the map's Pigeon calls with an empty success.
      final ok = const StandardMessageCodec().encodeMessage(<Object?>[null]);
      messenger.allMessagesHandler = (channel, handler, message) {
        if (handler != null) return handler(message);
        return channel.contains('maplibre') ? Future.value(ok) : null;
      };
      addTearDown(() {
        messenger.allMessagesHandler = null;
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      });
      final c = await _app(tester, f);
      await _go(tester, c, Routes.map);
      await _settle(tester, 12);
      await _shoot(tester, 'map-$mode');
      await _close(tester, c);
    });

    shot('sos countdown $mode', (tester) async {
      final c = await _app(tester, _fakes(dark: dark));
      unawaited(c.read(panicControllerProvider.notifier).trigger(TriggerSource.hudTap));
      await tester.pump();
      await tester.pump();
      await _go(tester, c, Routes.sos, push: true);
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump(const Duration(milliseconds: 100));
      await _shoot(tester, 'sos-countdown-$mode');
      c.read(panicControllerProvider.notifier).abort();
      await _close(tester, c);
    });

    shot('sos active $mode', (tester) async {
      final c = await _app(tester, _fakes(dark: dark));
      unawaited(c.read(panicControllerProvider.notifier).trigger(TriggerSource.hudTap));
      await tester.pump();
      await _go(tester, c, Routes.sos, push: true);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await _settle(tester, 10);
      await _shoot(tester, 'sos-active-$mode');
      await tester.runAsync(() => c.read(panicControllerProvider.notifier).resolve(falseAlarm: true));
      await _close(tester, c);
    });

    shot('settings $mode', (tester) async {
      final c = await _app(tester, _fakes(dark: dark));
      await _go(tester, c, Routes.settings);
      await _shoot(tester, 'settings-$mode');
      await _close(tester, c);
    });
  }

  shot('check on me', (tester) async {
    CheckInController.tickEvery = const Duration(hours: 1);
    final f = _fakes();
    f.checkIns.schedules = [
      CheckInSchedule(
        id: 'evening',
        label: 'Walking back from the station',
        hour: 21,
        minute: 30,
        daily: true,
        handledUntil: DateTime(2026, 12, 11),
      ),
      CheckInSchedule(
        id: 'late',
        label: 'Late lab session',
        hour: 23,
        minute: 0,
        date: DateTime(2026, 12, 12),
        graceMinutes: 15,
        handledUntil: DateTime(2026, 12, 11),
      ),
    ];
    final c = await _app(tester, f);
    await _go(tester, c, Routes.checkIns, push: true);
    await _shoot(tester, 'check-on-me');
    await _close(tester, c);
  });

  shot('danger listener consent', (tester) async {
    final c = await _app(tester, _fakes(dark: true));
    await _go(tester, c, Routes.dangerListener, push: true);
    await _shoot(tester, 'danger-consent');
    await _close(tester, c);
  });

  shot('danger listener test meter', (tester) async {
    final f = _fakes(dark: true);
    f.dangerSettings.set(const DangerListenerSettings(consentGiven: true));
    final c = await _app(tester, f);
    await _go(tester, c, Routes.dangerListener, push: true);
    await tester.scrollUntilVisible(
      find.text('Test mode'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(tester, 4);
    await tester.tap(find.byType(Switch).last);
    await _settle(tester);
    for (final v in [0.35, 0.6, 0.52]) {
      f.dangerDetector.level(v);
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
    await _settle(tester, 4);
    await _shoot(tester, 'danger-test');
    await _close(tester, c);
  });

  shot('safe home discreet', (tester) async {
    final c = await _app(tester, _fakes(dark: true), pin: '2468');
    await _go(tester, c, Routes.safeHome, push: true);
    await _shoot(tester, 'safe-home');
    await _close(tester, c);
  });

  shot('ride safe', (tester) async {
    final c = await _app(tester, _fakes());
    await _go(tester, c, Routes.ride, push: true);
    final fields = find.byType(TextField);
    if (fields.evaluate().length >= 3) {
      await tester.enterText(fields.at(0), 'KA01AB1234');
      await tester.enterText(fields.at(1), 'Suresh');
      await tester.enterText(fields.at(2), 'Home');
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle(tester);
    await _shoot(tester, 'ride-safe');
    await _close(tester, c);
  });
}

