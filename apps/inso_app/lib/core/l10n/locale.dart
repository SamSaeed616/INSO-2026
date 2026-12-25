import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'preferences_native.dart'
    if (dart.library.js_interop) 'preferences_web.dart';

final localeProvider = NotifierProvider<LocaleSettings, Locale>(
  LocaleSettings.new,
);
final themeProvider = NotifierProvider<ThemeSettings, ThemeMode>(
  ThemeSettings.new,
);

class LocaleSettings extends Notifier<Locale> {
  @override
  Locale build() {
    if (!kIsWeb) unawaited(_restore());
    return _parse(
      readPreference('inso_locale') ??
          PlatformDispatcher.instance.locale.languageCode,
    );
  }

  Locale _parse(String? value) => Locale(value == 'ar' ? 'ar' : 'en');
  Future<void> _restore() async {
    final saved = await SharedPreferencesAsync().getString('inso_locale');
    if (saved != null) state = _parse(saved);
  }

  void toggle() {
    state = Locale(state.languageCode == 'ar' ? 'en' : 'ar');
    if (kIsWeb) {
      writePreference('inso_locale', state.languageCode);
    } else {
      unawaited(
        SharedPreferencesAsync().setString('inso_locale', state.languageCode),
      );
    }
  }
}

class ThemeSettings extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    if (!kIsWeb) unawaited(_restore());
    return _parse(readPreference('inso_theme'));
  }

  ThemeMode _parse(String? value) => ThemeMode.values.firstWhere(
    (mode) => mode.name == value,
    orElse: () => ThemeMode.system,
  );
  Future<void> _restore() async {
    final saved = await SharedPreferencesAsync().getString('inso_theme');
    if (saved != null) state = _parse(saved);
  }

  void toggle(Brightness brightness) {
    state = brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    if (kIsWeb) {
      writePreference('inso_theme', state.name);
    } else {
      unawaited(SharedPreferencesAsync().setString('inso_theme', state.name));
    }
  }
}

String tr(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
