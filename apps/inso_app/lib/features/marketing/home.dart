import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/locale.dart';
import '../../core/widgets/smart_math_text.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.brand),
        actions: [
          TextButton(
            onPressed: ref.read(localeProvider.notifier).toggle,
            child: Text(tr(context, 'العربية', 'English')),
          ),
          IconButton(
            tooltip: tr(context, 'Switch color theme', 'تبديل المظهر'),
            onPressed: () =>
                ref.read(themeProvider.notifier).toggle(theme.brightness),
            icon: const Icon(Icons.contrast),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 24,
            vertical: 56,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    context,
                    'NUCLEAR SCIENCE · COMPETITION PREPARATION',
                    'العلوم النووية · الاستعداد للمسابقة',
                  ),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  tr(
                    context,
                    'Understand the theory.\nThink like an experimentalist.',
                    'افهم النظرية.\nوفكّر كباحث تجريبي.',
                  ),
                  style: theme.textTheme.displayLarge,
                ),
                const SizedBox(height: 22),
                Text(
                  tr(
                    context,
                    'An Arabic and English workspace for INSO preparation.',
                    'مساحة ثنائية اللغة للاستعداد لأولمبياد العلوم النووية.',
                  ),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 32),
                SmartMathText(
                  tr(
                    context,
                    r'Nuclear notation reads left to right: $^{235}_{92}\text{U}$.',
                    r'تُقرأ الصيغة النووية من اليسار إلى اليمين: $^{235}_{92}\text{U}$.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
