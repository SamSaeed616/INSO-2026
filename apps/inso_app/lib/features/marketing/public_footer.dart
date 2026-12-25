part of 'public_shell.dart';

class _PublicFooter extends ConsumerWidget {
  const _PublicFooter();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(publicHealth);
    final up = h.valueOrNull?['database'] == true;
    final latency = h.valueOrNull?['latencyMs'];
    final theme = Theme.of(context);
    final sections = [
      (
        tr(context, 'Product', 'المنتج'),
        [
          ('/syllabus', tr(context, 'Syllabus', 'المنهج')),
          ('/#live-lab', tr(context, 'Mini-lab', 'المختبر المصغّر')),
          ('/pricing', tr(context, 'Pricing', 'الأسعار')),
        ],
      ),
      (
        tr(context, 'Resources', 'الموارد'),
        [
          ('/about', tr(context, 'About', 'عن المنصّة')),
          ('/support', tr(context, 'Support', 'الدعم')),
          ('/changelog', tr(context, 'Changelog', 'سجلّ التغييرات')),
        ],
      ),
      (
        tr(context, 'Legal', 'السياسات'),
        [
          ('/privacy', tr(context, 'Privacy', 'الخصوصية')),
          ('/terms', tr(context, 'Terms', 'الشروط')),
          ('/refund-policy', tr(context, 'Refund policy', 'سياسة الاسترداد')),
        ],
      ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerLow),
      child: Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 24,
            vertical: 42,
          ),
          child: Wrap(
            spacing: 42,
            runSpacing: 24,
            children: [
              SizedBox(
                width: 230,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppConfig.brand, style: theme.textTheme.titleLarge),
                    Text(
                      tr(
                        context,
                        'A bilingual workspace for nuclear-science preparation.',
                        'منصّة ثنائية اللغة للتحضير في العلوم النووية.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 9,
                          color: up
                              ? const Color(0xff059669)
                              : theme.colorScheme.outline,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            h.isLoading
                                ? tr(
                                    context,
                                    'Checking status…',
                                    'جارٍ التحقّق…',
                                  )
                                : up
                                ? '${tr(context, 'API online', 'الخادم متاح')}${latency is num ? ' · $latency ms' : ''}'
                                : tr(
                                    context,
                                    'API unavailable',
                                    'الخادم غير متاح',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              for (final (title, links) in sections)
                SizedBox(
                  width: 140,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      for (final (path, label) in links)
                        TextButton(
                          onPressed: () => context.go(path),
                          child: Text(label),
                        ),
                    ],
                  ),
                ),
              SizedBox(
                width: 112,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'Appearance', 'المظهر'),
                      style: theme.textTheme.titleMedium,
                    ),
                    TextButton(
                      onPressed: ref.read(localeProvider.notifier).toggle,
                      child: Text(tr(context, 'العربية', 'English')),
                    ),
                    TextButton(
                      onPressed: () => ref
                          .read(themeProvider.notifier)
                          .toggle(theme.brightness),
                      child: Text(tr(context, 'Toggle theme', 'تبديل المظهر')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
