import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../../core/widgets/science_background.dart';
import '../auth/auth_controller.dart';

const adminLinks = [
  ('', 'Overview', 'نظرة عامة', Icons.dashboard_outlined, 0, 1),
  ('import', 'Import packs', 'استيراد الحزم', Icons.upload_file, 1, 0),
  ('syllabus', 'Syllabus', 'المنهج', Icons.account_tree_outlined, 1, 0),
  ('lessons', 'Lessons', 'الدروس', Icons.menu_book, 1, 0),
  ('problems', 'Problems', 'المسائل', Icons.calculate_outlined, 1, 0),
  ('exams', 'Exams', 'الاختبارات', Icons.assignment_outlined, 1, 0),
  ('media', 'Media', 'الوسائط', Icons.image_outlined, 1, 0),
  ('tickets', 'Support tickets', 'تذاكر الدعم', Icons.support_agent, 2, 1),
  ('users', 'Users', 'المستخدمون', Icons.people_outline, 2, 1),
  (
    'billing',
    'Billing & coupons',
    'الفوترة والقسائم',
    Icons.payments_outlined,
    2,
    1,
  ),
  ('changelog', 'Changelog', 'سجل التغييرات', Icons.edit_note, 2, 1),
  (
    'ai',
    'AI settings & usage',
    'الذكاء الاصطناعي والاستخدام',
    Icons.auto_awesome_outlined,
    3,
    1,
  ),
  ('site', 'Site settings', 'إعدادات الموقع', Icons.settings_outlined, 3, 2),
  ('audit', 'Audit logs', 'سجل التدقيق', Icons.history, 3, 1),
];
int adminTier(String? role) => switch (role) {
  'SUPER_ADMIN' => 2,
  'ADMIN' => 1,
  _ => 0,
};
String adminPath(String slug) => slug.isEmpty ? '/admin' : '/admin/$slug';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  final scaffold = GlobalKey<ScaffoldState>();
  bool collapsed = false;
  bool signingOut = false;
  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).asData?.value?.role;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final current = adminLinks.firstWhere(
      (link) => adminPath(link.$1) == widget.path,
      orElse: () => adminLinks.first,
    );
    Widget nav(bool compact, bool drawer) => ListView(
      padding: const EdgeInsetsDirectional.all(8),
      children: [
        if (!compact)
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.science_outlined)),
            title: const Text('INSO Forge'),
            subtitle: Text(tr(context, 'Admin workspace', 'مساحة الإدارة')),
          ),
        for (final (group, en, ar) in const [
          (0, 'Overview', 'نظرة عامة'),
          (1, 'Content', 'المحتوى'),
          (2, 'Operations', 'العمليات'),
          (3, 'System', 'النظام'),
        ])
          if (adminLinks.any(
            (l) => l.$5 == group && l.$6 <= adminTier(role),
          )) ...[
            if (compact)
              const Divider()
            else
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 0, 4),
                child: Text(
                  tr(context, en, ar),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            for (final (slug, en, ar, icon, g, tier) in adminLinks)
              if (g == group && tier <= adminTier(role))
                if (compact)
                  IconButton(
                    tooltip: tr(context, en, ar),
                    isSelected: widget.path == adminPath(slug),
                    icon: Icon(icon),
                    onPressed: () => context.go(adminPath(slug)),
                  )
                else
                  ListTile(
                    leading: Icon(icon),
                    title: Text(tr(context, en, ar)),
                    selected: widget.path == adminPath(slug),
                    onTap: () {
                      if (drawer) scaffold.currentState?.closeDrawer();
                      context.go(adminPath(slug));
                    },
                  ),
          ],
      ],
    );
    return Scaffold(
      key: scaffold,
      drawer: wide ? null : Drawer(child: SafeArea(child: nav(false, true))),
      appBar: AppBar(
        title: Text(
          tr(context, current.$2, current.$3),
          overflow: TextOverflow.ellipsis,
        ),
        leading: IconButton(
          icon: const Icon(Icons.menu),
          tooltip: tr(context, 'Navigation', 'التنقل'),
          onPressed: () {
            if (wide) {
              setState(() => collapsed = !collapsed);
            } else {
              scaffold.currentState?.openDrawer();
            }
          },
        ),
        actions: [
          if (wide && role != null) Chip(label: Text(role)),
          IconButton(
            icon: const Icon(Icons.school_outlined),
            tooltip: tr(
              context,
              'Back to student workspace',
              'العودة إلى مساحة الطالب',
            ),
            onPressed: () => context.go('/app'),
          ),
          TextButton(
            onPressed: () => ref.read(localeProvider.notifier).toggle(),
            child: Text(tr(context, 'AR', 'EN')),
          ),
          IconButton(
            icon: const Icon(Icons.contrast),
            tooltip: tr(context, 'Toggle theme', 'تبديل المظهر'),
            onPressed: () => ref
                .read(themeProvider.notifier)
                .toggle(Theme.of(context).brightness),
          ),
          PopupMenuButton<int>(
            itemBuilder: (_) => [
              if (!wide && role != null)
                PopupMenuItem(enabled: false, child: Text(role)),
              PopupMenuItem(
                value: 1,
                enabled: !signingOut,
                child: Text(tr(context, 'Sign out', 'تسجيل الخروج')),
              ),
            ],
            onSelected: (_) async {
              setState(() => signingOut = true);
              try {
                await ref.read(authProvider.notifier).logout();
              } on AuthFailure {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr(context, 'Could not sign out', 'تعذّر تسجيل الخروج'),
                      ),
                    ),
                  );
                }
              } finally {
                if (mounted) setState(() => signingOut = false);
              }
            },
          ),
        ],
      ),
      body: ScienceBackdrop(
        child: Row(
          children: [
            if (wide) ...[
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: collapsed ? 72 : 240,
                child: nav(collapsed, false),
              ),
              const VerticalDivider(width: 1),
            ],
            Expanded(
              child:
                  current.$6 > adminTier(role) &&
                      !(current.$1.isEmpty && role == 'EDITOR')
                  ? Center(
                      child: Text(tr(context, 'Access denied', 'الوصول مرفوض')),
                    )
                  : widget.child,
            ),
          ],
        ),
      ),
    );
  }
}
