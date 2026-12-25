import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/auth.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/virtual_lab/lab_page.dart';
import '../../features/student_shared/shell/app_shell.dart';
import '../../features/student_shared/shell/command_palette.dart';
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
          for (final destination in destinations.skip(1).where((d) => d.path != '/app/lab'))
            _public(destination.path, (context, state) => _pending(context, state, destination)),
          _public('/app/lab', (_, state) => LabPage(initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0)),
          _public('/app/learn/:slug', (context, state) => _pending(context, state, destinations[1])),
          _public('/app/problems/:slug', (context, state) => _pending(context, state, destinations[2])),
        ],
      ),
      _public('/admin', (_, _) => const _WorkspaceGate(admin: true)),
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
      transitionDuration: const Duration(milliseconds: 220),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurveTween(curve: Curves.easeOut).animate(animation),
        child: child,
      ),
    );
  },
);

Widget _pending(BuildContext context, GoRouterState state, Destination d) => StudentPage(
  route: state.uri.path, title: tr(context,d.en,d.ar), children: [
    EmptyScienceState(title:tr(context,'Not available yet','غير متاح بعد')),
  ],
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
