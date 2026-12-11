import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import '../glass/shakti_glass.dart';
import 'liquid_glass_layer.dart';
import 'page_transitions.dart';
import 'system_chrome.dart';
import 'tokens.dart';

abstract final class AppTheme {
  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    bg: ShaktiColors.bg,
    surface: ShaktiColors.surface,
    surfaceHigh: ShaktiColors.surfaceHigh,
    outline: ShaktiColors.outline,
    hi: ShaktiColors.textHi,
    mid: ShaktiColors.textMid,
    lo: ShaktiColors.textLo,
  );

  static ThemeData light() => _build(
    brightness: Brightness.light,
    bg: ShaktiColors.lightBg,
    surface: ShaktiColors.lightSurface,
    surfaceHigh: ShaktiColors.lightSurfaceHigh,
    outline: ShaktiColors.lightOutline,
    hi: ShaktiColors.lightTextHi,
    mid: ShaktiColors.lightTextMid,
    lo: ShaktiColors.lightTextLo,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color bg,
    required Color surface,
    required Color surfaceHigh,
    required Color outline,
    required Color hi,
    required Color mid,
    required Color lo,
  }) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: brightness == Brightness.dark
          ? ShaktiColors.lilac
          : ShaktiColors.actionDeep,
      onPrimary: brightness == Brightness.dark ? ShaktiColors.bg : Colors.white,
      primaryContainer: dark
          ? ShaktiColors.darkAccentContainer
          : ShaktiColors.lightAccentContainer,
      onPrimaryContainer: hi,
      secondary: dark ? ShaktiColors.darkSafe : ShaktiColors.lightSafe,
      secondaryContainer: dark
          ? ShaktiColors.darkSafeContainer
          : ShaktiColors.lightSafeContainer,
      onSecondaryContainer: dark
          ? ShaktiColors.darkSafe
          : ShaktiColors.lightSafe,
      onSecondary: dark ? ShaktiColors.bg : Colors.white,
      tertiary: dark ? ShaktiColors.darkWarn : ShaktiColors.lightWarn,
      tertiaryContainer: dark
          ? ShaktiColors.darkWarningContainer
          : ShaktiColors.lightWarningContainer,
      onTertiaryContainer: dark
          ? ShaktiColors.darkWarn
          : ShaktiColors.lightWarn,
      onTertiary: dark ? ShaktiColors.bg : Colors.white,
      error: ShaktiColors.sos,
      onError: Colors.white,
      errorContainer: ShaktiColors.sos.withValues(alpha: 0.16),
      onErrorContainer: hi,
      surface: surface,
      onSurface: hi,
      onSurfaceVariant: mid,
      surfaceContainerLowest: bg,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHigh,
      outline: dark ? ShaktiColors.textLo : ShaktiColors.lightStrongOutline,
      outlineVariant: outline,
      surfaceTint: dark ? ShaktiColors.lilac : ShaktiColors.brand,
      inverseSurface: dark ? ShaktiColors.lightSurface : ShaktiColors.surface,
      onInverseSurface: dark ? ShaktiColors.lightTextHi : ShaktiColors.textHi,
      inversePrimary: dark ? ShaktiColors.brand : ShaktiColors.lilac,
      shadow: dark ? Colors.black : ShaktiColors.lightTextHi,
      scrim: Colors.black,
    );

    // Google Sans Flex: weight through FontWeight, optical size and
    // roundness through FontVariation. Display cuts are big, heavy and tight
    // (opsz follows the size, so counters close up and strokes thin out);
    // body and labels grow rounder and friendlier.
    TextStyle h(
      double size,
      FontWeight w, {
      double height = 1.18,
      double ls = -0.4,
      double round = ShaktiFonts.headingRound,
    }) => TextStyle(
      fontFamily: ShaktiFonts.heading,
      fontSize: size,
      fontWeight: w,
      fontVariations: ShaktiFonts.axes(size, round: round),
      height: height,
      letterSpacing: ls,
      color: hi,
    );
    TextStyle b(
      double size,
      FontWeight w, {
      Color? color,
      double height = 1.5,
      double ls = 0.1,
      double round = ShaktiFonts.bodyRound,
    }) => TextStyle(
      fontFamily: ShaktiFonts.body,
      fontSize: size,
      fontWeight: w,
      fontVariations: ShaktiFonts.axes(size, round: round),
      height: height,
      letterSpacing: ls,
      color: color ?? mid,
    );

    const display = ShaktiFonts.displayRound;
    const label = ShaktiFonts.labelRound;
    final text = TextTheme(
      displayLarge: h(
        48,
        FontWeight.w800,
        height: 1.02,
        ls: -1.6,
        round: display,
      ),
      displayMedium: h(
        36,
        FontWeight.w800,
        height: 1.06,
        ls: -1.1,
        round: display,
      ),
      displaySmall: h(
        30,
        FontWeight.w700,
        height: 1.1,
        ls: -0.7,
        round: display,
      ),
      headlineLarge: h(26, FontWeight.w700, ls: -0.6),
      headlineMedium: h(23, FontWeight.w700, ls: -0.4),
      headlineSmall: h(20, FontWeight.w600, ls: -0.2),
      titleLarge: h(18, FontWeight.w600, ls: 0),
      titleMedium: b(16, FontWeight.w600, color: hi, ls: 0),
      titleSmall: b(14, FontWeight.w600, color: hi, ls: 0),
      bodyLarge: b(16, FontWeight.w400, color: hi),
      bodyMedium: b(14, FontWeight.w400),
      bodySmall: b(12, FontWeight.w400, color: lo, ls: 0.2),
      labelLarge: b(15, FontWeight.w600, color: hi, height: 1.2, round: label),
      labelMedium: b(
        13,
        FontWeight.w600,
        color: mid,
        height: 1.2,
        round: label,
      ),
      labelSmall: b(
        11,
        FontWeight.w700,
        color: lo,
        height: 1.2,
        ls: 0.3,
        round: label,
      ),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ShaktiRadius.md),
    );
    // Themed Material surfaces carry the glass rim of `ShaktiGlass`.
    GlassRimBorder rim(BorderRadiusGeometry radius, {BorderSide? side}) =>
        GlassRimBorder(
          borderRadius: radius,
          side: side ?? BorderSide.none,
          dark: dark,
          ink: hi,
        );
    final sheetVeil = GlassStyle.sheet.veil(dark);
    const minSize = Size(ShaktiSize.minTap, ShaktiSize.minTap);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      fontFamily: ShaktiFonts.body,
      textTheme: text,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkRipple.splashFactory,
      // Predictive back on Android, native slide on iOS; the scrim matches the
      // page so the fade never flashes a foreign color.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ShaktiPageTransitionsBuilder(background: bg),
          TargetPlatform.iOS: const CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: const CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: ShaktiPageTransitionsBuilder(background: bg),
          TargetPlatform.linux: ShaktiPageTransitionsBuilder(background: bg),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        systemOverlayStyle: shaktiOverlayStyle(brightness),
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        foregroundColor: hi,
      ),
      // A plain Card reads as in-flow glass: the card veil, hairline and rim.
      cardTheme: CardThemeData(
        color: Color.alphaBlend(
          surface.withValues(alpha: GlassStyle.card.veil(dark)),
          bg,
        ),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: rim(
          BorderRadius.circular(ShaktiRadius.card),
          side: BorderSide(color: outline.withValues(alpha: 0.7)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(ShaktiSize.minTap, 56),
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          shape: shape,
          textStyle: text.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: ShaktiSpace.lg),
          animationDuration: ShaktiMotion.press,
        ).copyWith(backgroundBuilder: liquidGlassLayer()),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              minimumSize: const Size(ShaktiSize.minTap, 56),
              shape: shape,
              side: BorderSide(
                color: brightness == Brightness.dark
                    ? ShaktiColors.glassEdge
                    : outline,
              ),
              foregroundColor: hi,
              textStyle: text.labelLarge,
              animationDuration: ShaktiMotion.press,
            ).copyWith(
              // Translucent glass: the scene shows through a light surface tint.
              backgroundColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.disabled)
                    ? Colors.transparent
                    : surface.withValues(alpha: dark ? 0.42 : 0.55),
              ),
              backgroundBuilder: liquidGlassLayer(translucent: true),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: minSize,
          textStyle: text.labelLarge,
          shape: shape,
        ).copyWith(backgroundBuilder: liquidGlassLayer(quiet: true)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: minSize),
      ),
      inputDecorationTheme: InputDecorationTheme(
        errorStyle: TextStyle(
          color: dark ? ShaktiColors.sosGlow : ShaktiColors.sosDeep,
        ),
        filled: true,
        // The field glass veil over the page ground; the strong outline below
        // keeps the 3:1 boundary inputs need.
        fillColor: Color.alphaBlend(
          surface.withValues(alpha: GlassStyle.field.veil(dark)),
          dark ? surfaceHigh : bg,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: ShaktiSpace.md,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ShaktiRadius.md),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ShaktiRadius.md),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ShaktiRadius.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ShaktiRadius.md),
          borderSide: const BorderSide(color: ShaktiColors.sos),
        ),
        labelStyle: text.bodyMedium,
        hintStyle: text.bodyMedium?.copyWith(color: lo),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall!.copyWith(
            color: s.contains(WidgetState.selected) ? hi : lo,
            letterSpacing: 0.2,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? hi : lo,
            size: 24,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.onPrimary : lo,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? scheme.primary : surfaceHigh,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: ShaktiSpace.sm,
        iconColor: mid,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShaktiRadius.md),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Color.alphaBlend(
          surface.withValues(alpha: GlassStyle.chip.veil(dark)),
          surfaceHigh,
        ),
        selectedColor: scheme.primary,
        secondarySelectedColor: scheme.primary,
        checkmarkColor: scheme.onPrimary,
        side: BorderSide(color: outline),
        labelStyle: text.labelMedium,
        secondaryLabelStyle: text.labelMedium?.copyWith(
          color: scheme.onPrimary,
        ),
        shape: rim(BorderRadius.circular(ShaktiRadius.pill)),
        padding: const EdgeInsets.symmetric(
          horizontal: ShaktiSpace.sm,
          vertical: ShaktiSpace.xs,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(minSize),
          shape: WidgetStatePropertyAll(
            rim(BorderRadius.circular(ShaktiRadius.pill)),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: outline)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? scheme.primaryContainer
                : surface.withValues(alpha: GlassStyle.chip.veil(dark)),
          ),
          foregroundColor: WidgetStatePropertyAll(hi),
          textStyle: WidgetStatePropertyAll(text.labelMedium),
        ),
      ),
      // Floating overlays: opaque sheet-glass veils (no backdrop is
      // sampled through a theme) with the glass rim and its light.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color.alphaBlend(
          surfaceHigh.withValues(alpha: sheetVeil),
          surface,
        ),
        contentTextStyle: text.bodyMedium?.copyWith(color: hi),
        actionTextColor: scheme.primary,
        elevation: 2,
        shape: rim(BorderRadius.circular(ShaktiRadius.md)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Color.alphaBlend(
          surface.withValues(alpha: sheetVeil),
          bg,
        ),
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        modalBarrierColor: Colors.black.withValues(alpha: dark ? 0.5 : 0.28),
        shape: rim(
          const BorderRadius.vertical(top: Radius.circular(ShaktiRadius.lg)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Color.alphaBlend(
          surface.withValues(alpha: sheetVeil),
          bg,
        ),
        surfaceTintColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: dark ? 0.5 : 0.28),
        shape: rim(BorderRadius.circular(ShaktiRadius.lg)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Color.alphaBlend(surface.withValues(alpha: sheetVeil), bg),
        surfaceTintColor: Colors.transparent,
        shape: rim(BorderRadius.circular(ShaktiRadius.md)),
      ),
      dividerTheme: DividerThemeData(
        color: outline.withValues(alpha: 0.6),
        space: 1,
        thickness: 1,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        thumbColor: Colors.white,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    );
  }
}
