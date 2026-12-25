import 'package:flutter/material.dart';

ThemeData insoTheme(Brightness brightness, Locale locale) {
  final ar = locale.languageCode == 'ar';
  final dark = brightness == Brightness.dark;
  final seed = ColorScheme.fromSeed(
    seedColor: const Color(0xff0057ff),
    brightness: brightness,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: seed,
    fontFamily: ar ? 'IBM Plex Sans Arabic' : 'Plus Jakarta Sans',
    scaffoldBackgroundColor: dark
        ? const Color(0xff070b14)
        : const Color(0xfff8fafc),
  );
  final display = ar ? 'Cairo' : 'Space Grotesk';
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displayLarge: base.textTheme.displayLarge?.copyWith(
        fontFamily: display,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontFamily: display,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
