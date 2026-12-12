import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// System bars for Shakti's floating glass.
///
/// The app draws edge to edge: content scrolls beneath the clear dock and
/// the system navigation bar. Android otherwise paints that bar itself. Over
/// three-button navigation it adds a translucent contrast scrim and a
/// divider line just below the dock. On Android 14 and earlier, a legacy
/// opaque bar takes `SystemUiOverlayStyle.dark`'s black, which the default
/// `AppBar` style supplies. Either one reads as a box under or around the
/// dock. Both are switched off here.
SystemUiOverlayStyle shaktiOverlayStyle(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: brightness,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: dark
        ? Brightness.light
        : Brightness.dark,
    systemNavigationBarContrastEnforced: false,
    systemStatusBarContrastEnforced: false,
  );
}

/// Draws the app behind the system bars on every Android version, so the
/// floating dock sits over content rather than above a separate bar.
void enableEdgeToEdge() {
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
}
