import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

String local(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

String translated(BuildContext context, Map<String, dynamic> row, String key) {
  final primary = row['$key${local(context, 'En', 'Ar')}'] as String?;
  return primary == null || primary.trim().isEmpty
      ? row['$key${local(context, 'Ar', 'En')}'] as String? ?? ''
      : primary;
}

class MarketingPage extends StatelessWidget {
  const MarketingPage({
    super.key,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.children,
    this.maxWidth = 1240,
  });

  final String label, title, subtitle;
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 24,
            vertical: 40,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 26,
            children: [
              Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      title,
                      style: theme.textTheme.headlineLarge?.copyWith(
                        fontFamily: theme.textTheme.headlineMedium?.fontFamily,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class PagePanel extends StatelessWidget {
  const PagePanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            colors.surface.withValues(alpha: dark ? .92 : .96),
            colors.surfaceContainerLow.withValues(alpha: dark ? .88 : .9),
          ],
        ),
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: dark ? .22 : .07),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: child,
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

class PageNotice extends StatelessWidget {
  const PageNotice({
    super.key,
    required this.icon,
    required this.message,
    this.retry,
  });
  final IconData icon;
  final String message;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => PagePanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        Text(message),
        if (retry != null)
          OutlinedButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(local(context, 'Try again', 'إعادة المحاولة')),
          ),
      ],
    ),
  );
}

Widget pageLoading(BuildContext context) => LinearProgressIndicator(
  semanticsLabel: local(context, 'Loading', 'جار التحميل'),
);

Widget pageLink(BuildContext context, String path, String en, String ar) =>
    TextButton(
      onPressed: () => context.go(path),
      child: Text(local(context, en, ar)),
    );

class PageGrid extends StatelessWidget {
  const PageGrid({
    super.key,
    required this.children,
    this.minimumWidth = 260,
    this.maxColumns = 3,
  });
  final List<Widget> children;
  final double minimumWidth;
  final int maxColumns;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const gap = 14.0;
      final columns = ((bounds.maxWidth + gap) / (minimumWidth + gap))
          .floor()
          .clamp(1, maxColumns);
      final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}
