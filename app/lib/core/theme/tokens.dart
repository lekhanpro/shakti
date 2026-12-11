import 'package:flutter/material.dart';

/// Design tokens. Features must use these, never raw hex values.
///
/// Palette intent ("Jamun & Peacock", December 2026 rebrand):
///  * [sos] (rose) is reserved for emergency affordances only. Never decorate
///    with it and never use it as the brand colour.
///  * [action] / [brand] (jamun violet) for primary non-emergency actions.
///  * [peacock] (teal) is a decorative brand accent: the logo circle hand and spark, glass
///    tints and illustrations. It never carries state meaning.
///  * [safe] (emerald) for protected / resolved states.
///  * [warn] (amber) for the countdown and caution.
///
/// Every text/background pair is checked by `brand/tools/contrast.mjs`
/// (WCAG AA); keep that script green when changing a value here.
abstract final class ShaktiColors {
  // Emergency (unchanged by the rebrand: rose means SOS and nothing else).
  static const sos = Color(0xFFE11D48);
  static const sosDeep = Color(0xFFBE123C);
  static const sosGlow = Color(0xFFFB7185);

  // Brand: jamun violet. Names kept for source compatibility.
  static const action = Color(0xFF7445DB);
  static const actionDeep = Color(0xFF5E22C7);
  static const brand = Color(0xFF5E22C7);
  static const lilac = Color(0xFFCDB6FF);
  static const peacock = Color(0xFF0E8FA3);
  static const peacockSoft = Color(0xFF5FD4E6);

  // Vivid semantic fills (icons and dots; pair with a label).
  static const safe = Color(0xFF10B981);
  static const safeDeep = Color(0xFF059669);
  static const warn = Color(0xFFF59E0B);
  static const info = Color(0xFF3B9CF0);

  // Dark surfaces: violet-tinted night, tuned so glass has depth to refract.
  static const bg = Color(0xFF0E0A1A);
  static const ambient = Color(0xFF150F26);
  static const surface = Color(0xFF1A1530);
  static const surfaceHigh = Color(0xFF262043);
  static const outline = Color(0xFF3D355F);
  static const glassEdge = Color(0xFF4A4170);
  static const textHi = Color(0xFFF5F2FD);
  static const textMid = Color(0xFFCCC5E3);
  static const textLo = Color(0xFFAAA2C8);

  // Light surfaces: cool lavender-white, so clear glass reads as glass.
  static const lightBg = Color(0xFFF6F4FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceHigh = Color(0xFFEEEAF6);
  static const lightOutline = Color(0xFFDDD7EA);
  static const lightTextHi = Color(0xFF1B1631);
  static const lightTextMid = Color(0xFF4B4463);
  static const lightTextLo = Color(0xFF5F5879);

  static const lightStrongOutline = Color(0xFF776F90);
  static const lightAccentContainer = Color(0xFFEDE5FF);
  static const darkAccentContainer = Color(0xFF3A2378);
  static const lightSafe = Color(0xFF126B47);
  static const darkSafe = Color(0xFF7BDCAE);
  static const lightSafeContainer = Color(0xFFDDF2E6);
  static const darkSafeContainer = Color(0xFF163828);
  static const lightWarn = Color(0xFF875800);
  static const darkWarn = Color(0xFFF0C066);
  static const lightWarningContainer = Color(0xFFFAEDCC);
  static const darkWarningContainer = Color(0xFF3D3018);
  static const lightInfo = Color(0xFF1D5FA3);
  static const darkInfo = Color(0xFF8DC3F4);

  // Stealth / decoy "Notes" look
  static const stealthBg = Color(0xFFF5F5F4);
  static const stealthInk = Color(0xFF292524);

  // Map haven categories (always paired with an icon, never colour alone)
  static const police = Color(0xFF60A5FA);
  static const hospital = Color(0xFFF87171);
  static const pharmacy = Color(0xFF34D399);
  static const shelter = Color(0xFFC084FC);
}

abstract final class ShaktiSpace {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
  static const screen = EdgeInsets.symmetric(horizontal: 24);
  static const dockClearance = 128.0;
}

abstract final class ShaktiRadius {
  static const sm = 12.0;
  static const md = 16.0;
  static const card = 20.0;
  static const lg = 28.0;
  static const pill = 999.0;
}

abstract final class ShaktiMotion {
  static const press = Duration(milliseconds: 140);
  static const navigation = Duration(milliseconds: 240);
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 500);
  static const breathe = Duration(milliseconds: 1600);
  static const curve = Curves.easeOutCubic;

  /// True when the OS asks for reduced motion; animations must degrade to
  /// static states.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

abstract final class ShaktiSize {
  static const minTap = 48.0;
  static const sosButton = 220.0;
}

/// Font families bundled in `assets/fonts` (no runtime download).
abstract final class ShaktiFonts {
  static const heading = 'Manrope';
  static const body = 'Inter';
}

/// Semantic colors follow the interpolated Material scheme in either appearance.
class ShaktiPalette {
  ShaktiPalette._(this._scheme);
  final ColorScheme _scheme;
  bool get isDark => _scheme.brightness == Brightness.dark;
  Color get bg => _scheme.surfaceContainerLowest;
  Color get ambient => bg;
  Color get surface => _scheme.surface;
  Color get surfaceHigh => _scheme.surfaceContainerHigh;
  Color get outline => _scheme.outlineVariant;
  Color get glassEdge => _scheme.outlineVariant;
  Color get textHi => _scheme.onSurface;
  Color get textMid => _scheme.onSurfaceVariant;
  Color get textLo => _scheme.onSurfaceVariant;
  Color get accent => _scheme.primary;
  Color get lilac => accent;
  Color get brand => accent;
  Color get action => accent;
  Color get actionDeep => accent;
  Color get onAccent => _scheme.onPrimary;
  Color get accentContainer => _scheme.primaryContainer;
  Color get safe => _scheme.secondary;
  Color get safeDeep => ShaktiColors.lightSafe;
  Color get safeContainer => _scheme.secondaryContainer;
  Color get warn => _scheme.tertiary;
  Color get warningContainer => _scheme.tertiaryContainer;
  Color get info => isDark ? ShaktiColors.darkInfo : ShaktiColors.lightInfo;
  Color get sos => ShaktiColors.sos;
  Color get sosDeep => ShaktiColors.sosDeep;
  Color get sosGlow => isDark ? ShaktiColors.sosGlow : ShaktiColors.sosDeep;
  Color get police => isDark ? ShaktiColors.police : ShaktiColors.lightInfo;
  Color get hospital => sosGlow;
  Color get pharmacy => safe;
  Color get shelter => accent;
}

extension ShaktiThemeContext on BuildContext {
  ShaktiPalette get shakti => ShaktiPalette._(Theme.of(this).colorScheme);
}
