import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/admin_api.dart';
import '../../features/admin/admin_billing_page.dart';
import '../../features/admin/admin_content_pages.dart';
import '../../features/admin/admin_import_page.dart';
import '../../features/admin/admin_media_page.dart';
import '../../features/admin/admin_ops_pages.dart';
import '../../features/admin/admin_overview_page.dart';
import '../../features/admin/admin_shell.dart';
import '../../features/admin/admin_system_pages.dart';
import '../../features/auth/auth.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/account/settings_page.dart';
import '../../features/account/student_records_page.dart';
import '../../features/analytics/analytics_page.dart';
import '../../features/exam_mode/exam_page.dart';
import '../../features/learn/learn_page.dart';
import '../../features/mistakes_review/mistakes_review_page.dart';
import '../../features/problems/problems_page.dart';
import '../../features/virtual_lab/lab_page.dart';
import '../../features/student_shared/shell/app_shell.dart';
import '../../features/student_shared/student_widgets.dart';
import '../../features/marketing/home.dart';
import '../../features/marketing/public_pages.dart';
import '../../features/marketing/public_shell.dart';
import '../../features/marketing/site_config.dart';
import '../l10n/locale.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _Refresh();
  ref.listen(authProvider, (_, _) => refresh.changed());
  ref.listen(siteConfigProvider, (_, _) => refresh.changed());
  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (_, state) {
      final auth = ref.read(authProvider);
      final session = auth.asData?.value;
      final config = ref.read(siteConfigProvider).valueOrNull;
      final path = state.uri.path;
      final admin = const [
        'EDITOR',
        'ADMIN',
        'SUPER_ADMIN',
      ].contains(session?.role);
      final isApp = path == '/app' || path.startsWith('/app/');
      final isAdmin = path == '/admin' || path.startsWith('/admin/');
      final workspace = isApp || isAdmin || path == '/change-password';
      if (config?.maintenance == true &&
          !admin &&
          !const [
            '/maintenance',
            '/login',
            '/forgot-password',
            '/reset-password',
            '/verify-email',
            '/support',
          ].contains(path)) {
        return '/maintenance';
      }
      if (path == '/maintenance' && config?.maintenance == false) return '/';
      if (path == '/register' && config?.registration == false) return '/login';
      if (auth.isLoading || (auth.hasError && (isApp || isAdmin))) return null;
      if (session == null && workspace) return '/login';
      if (session?.mustChangePassword == true &&
          (workspace || path == '/login' || path == '/register') &&
          path != '/change-password') {
        return '/change-password';
      }
      if (session != null && (path == '/login' || path == '/register')) {
        return admin ? '/admin' : '/app';
      }
      if (isAdmin && !admin) return '/app';
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            PublicShell(path: state.uri.path, child: child),
        routes: [
          _public(
            '/',
            (_, s) => HomePage(jumpToLab: s.uri.fragment == 'live-lab'),
          ),
          _public('/about', (_, _) => const AboutPage()),
          _public('/pricing', (_, _) => const PricingPage()),
          _public('/support', (_, _) => const SupportPage()),
          _public('/syllabus', (_, _) => const SyllabusPage()),
          _public('/changelog', (_, _) => const ChangelogPage()),
          _public(
            '/privacy',
            (_, _) => const LegalPage(document: LegalDocument.privacy),
          ),
          _public(
            '/terms',
            (_, _) => const LegalPage(document: LegalDocument.terms),
          ),
          _public(
            '/refund-policy',
            (_, _) => const LegalPage(document: LegalDocument.refundPolicy),
          ),
          _public('/maintenance', (_, _) => const MaintenancePage()),
        ],
      ),
      _public('/login', (_, _) => const LoginPage()),
      _public('/register', (_, _) => const RegisterPage()),
      _public('/forgot-password', (_, _) => const ForgotPasswordPage()),
      _public(
        '/reset-password',
        (_, s) => ResetPasswordPage(token: s.uri.fragment),
      ),
      _public(
        '/verify-email',
        (_, s) => VerifyEmailPage(token: s.uri.fragment),
      ),
      _public('/change-password', (_, _) => const ChangePasswordPage()),
      ShellRoute(
        builder: (context, state, child) => _WorkspaceGate(
          child: AppShell(path: state.uri.path, child: child),
        ),
        routes: [
          _public('/app', (_, _) => const DashboardPage()),
          _public('/app/lab', (_, state) => LabPage(initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0)),
          _public('/app/learn', (_, _) => const LearnPage()),
          _public('/app/learn/:slug', (_, s) => LearnPage(key: ValueKey(s.pathParameters['slug']), slug: s.pathParameters['slug'])),
          _public('/app/problems', (_, _) => const ProblemsPage()),
          _public('/app/problems/:slug', (_, s) => ProblemsPage(key: ValueKey(s.pathParameters['slug']), slug: s.pathParameters['slug'])),
          _public('/app/exam', (_, _) => const ExamPage()),
          _public('/app/mistakes', (_, _) => const MistakesPage()),
          _public('/app/review', (_, _) => const ReviewPage()),
          _public('/app/analytics', (_, _) => const AnalyticsPage()),
          _public('/app/notes', (_, _) => const NotesPage()),
          _public('/app/billing', (_, _) => const BillingPage()),
          _public('/app/cohort', (_, _) => const CohortPage()),
          _public('/app/settings', (_, _) => const SettingsPage()),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => _WorkspaceGate(admin: true,
          child: AdminShell(path: state.uri.path, child: child)),
        routes: [
          _public('/admin', (_, _) => const AdminOverviewPage()),
          _public('/admin/import', (_, _) => const AdminImportPage()),
          for (final resource in [AdminResource.syllabus, AdminResource.lessons, AdminResource.problems, AdminResource.exams])
            _public('/admin/${resource.path}', (_, _) => AdminContentPage(resource)),
          _public('/admin/media', (_, _) => const AdminMediaPage()),
          _public('/admin/tickets', (_, _) => const AdminOpsPage(users: false)),
          _public('/admin/users', (_, _) => const AdminOpsPage(users: true)),
          _public('/admin/billing', (_, _) => const AdminBillingPage()),
          _public('/admin/changelog', (_, _) => const AdminChangelogPage()),
          _public('/admin/ai', (_, _) => const AdminSystemPage(ai: true)),
          _public('/admin/site', (_, _) => const AdminSystemPage(ai: false)),
          _public('/admin/audit', (_, _) => const AdminAuditPage()),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        PublicShell(path: state.uri.path, child: const NotFoundPage()),
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

GoRoute _public(String path, GoRouterWidgetBuilder build) => GoRoute(
  path: path,
  pageBuilder: (context, state) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final child = build(context, state);
    if (reduce) return NoTransitionPage(key: state.pageKey, child: child);
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 180),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurveTween(curve: Curves.easeOutCubic).animate(animation);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.012),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  },
);

class _Refresh extends ChangeNotifier {
  void changed() => notifyListeners();
}

class _WorkspaceGate extends ConsumerWidget {
  const _WorkspaceGate({this.admin = false, this.child});
  final Widget? child;
  final bool admin;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final current = auth.asData?.value;
    if (auth.hasError && !auth.isLoading) {
      return Scaffold(body: Center(child: EmptyScienceState(
        title: tr(context, 'Could not verify your session', 'تعذّر التحقق من الجلسة'),
        action: tr(context, 'Retry', 'إعادة المحاولة'),
        onAction: () => ref.invalidate(authProvider),
      )));
    }
    if (auth.isLoading ||
        current == null ||
        current.mustChangePassword ||
        (admin &&
            !const ['EDITOR', 'ADMIN', 'SUPER_ADMIN'].contains(current.role))) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            semanticsLabel: tr(
              context,
              'Checking session',
              'جارٍ التحقّق من الجلسة',
            ),
          ),
        ),
      );
    }
    return child ?? WorkspacePage(admin: admin);
  }
}
