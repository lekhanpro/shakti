import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/theme/font_licenses.dart';
import 'core/theme/system_chrome.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  enableEdgeToEdge();
  final overrides = await bootstrap();
  runApp(ProviderScope(overrides: overrides, child: const ShaktiApp()));
}
