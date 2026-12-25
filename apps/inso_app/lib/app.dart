import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/app_config.dart';
import 'core/l10n/locale.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/ai_assistant/ai_overlay.dart';

class InsoApp extends ConsumerWidget {
  const InsoApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: AppConfig.brand,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: ref.watch(themeProvider),
      theme: insoTheme(Brightness.light, locale),
      darkTheme: insoTheme(Brightness.dark, locale),
      routerConfig: router,
      builder: (context, child) => AiOverlay(
        router: router,
        locale: locale,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
