import 'package:flutter/material.dart';

ThemeData insoTheme(Brightness brightness, Locale locale) {
  final ar = locale.languageCode == 'ar';
  final dark = brightness == Brightness.dark;
  final seed = ColorScheme.fromSeed(
    seedColor: const Color(0xff0057ff),
    brightness: brightness,
  );
  final scheme = seed.copyWith(
    primary: dark ? const Color(0xff7aa7ff) : const Color(0xff0057ff),
    secondary: dark ? const Color(0xff67e8f9) : const Color(0xff0891b2),
    tertiary: dark ? const Color(0xffc4b5fd) : const Color(0xff6d28d9),
    surface: dark ? const Color(0xff0c1526) : const Color(0xfffffdf8),
    surfaceContainerLow: dark
        ? const Color(0xff0e1728)
        : const Color(0xfff1f5f9),
    surfaceContainer: dark ? const Color(0xff121d31) : const Color(0xffe8eef7),
    outlineVariant: dark ? const Color(0xff26344d) : const Color(0xffd7e0ec),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: ar ? 'IBM Plex Sans Arabic' : 'Plus Jakarta Sans',
    scaffoldBackgroundColor: dark
        ? const Color(0xff050914)
        : const Color(0xfff6f1e7),
    visualDensity: VisualDensity.standard,
  );
  final display = ar ? 'IBM Plex Sans Arabic' : 'Space Grotesk';
  final text = base.textTheme.copyWith(
    displayLarge: base.textTheme.displayLarge?.copyWith(
      fontFamily: display,
      fontWeight: FontWeight.w600,
      height: ar ? 1.18 : 1.04,
      letterSpacing: ar ? 0 : -1.2,
    ),
    displayMedium: base.textTheme.displayMedium?.copyWith(
      fontFamily: display,
      fontWeight: FontWeight.w600,
      height: ar ? 1.2 : 1.06,
      letterSpacing: ar ? 0 : -0.9,
    ),
    headlineLarge: base.textTheme.headlineLarge?.copyWith(
      fontFamily: display,
      fontWeight: FontWeight.w600,
      height: ar ? 1.25 : 1.12,
      letterSpacing: ar ? 0 : -0.6,
    ),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontFamily: display,
      fontWeight: FontWeight.w600,
      height: ar ? 1.3 : 1.16,
      letterSpacing: ar ? 0 : -0.35,
    ),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w600,
      height: ar ? 1.4 : 1.25,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.4,
    ),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.w400,
      height: ar ? 1.75 : 1.58,
    ),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w400,
      height: ar ? 1.7 : 1.52,
    ),
    bodySmall: base.textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w400,
      height: ar ? 1.65 : 1.45,
      color: scheme.onSurfaceVariant,
    ),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: ar ? 0 : 0.35,
    ),
  );
  const radius = 16.0;
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
  );
  return base.copyWith(
    textTheme: text,
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      backgroundColor: base.scaffoldBackgroundColor,
      foregroundColor: scheme.onSurface,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 24),
        shape: const StadiumBorder(),
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 22),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: const StadiumBorder(),
        textStyle: text.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: dark ? const Color(0xff0e1728) : const Color(0xfff8fafc),
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 18,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: scheme.primary, width: 1.8),
      ),
      errorMaxLines: 3,
      helperMaxLines: 3,
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      labelStyle: text.labelLarge,
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.onPrimaryContainer,
    ),
    sliderTheme: base.sliderTheme.copyWith(
      trackHeight: 5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.outlineVariant,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
    listTileTheme: ListTileThemeData(
      shape: shape,
      selectedTileColor: scheme.primaryContainer.withValues(alpha: .55),
      selectedColor: scheme.onPrimaryContainer,
      contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      showDragHandle: true,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.surfaceContainer,
    ),
  );
}
