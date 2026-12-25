import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/locale.dart';
import '../ai_assistant/ai_redact_mask.dart';
import 'auth_controller.dart';
import 'auth_layout.dart';
import 'auth_pages.dart';

class WorkspacePage extends ConsumerStatefulWidget {
  const WorkspacePage({super.key, this.admin = false});
  final bool admin;

  @override
  ConsumerState<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends ConsumerState<WorkspacePage> {
  bool _signingOut = false;
  bool _signOutFailed = false;

  Future<void> _signOut() async {
    setState(() {
      _signingOut = true;
      _signOutFailed = false;
    });
    try {
      await ref.read(authProvider.notifier).logout();
    } on AuthFailure {
      if (mounted) setState(() => _signOutFailed = true);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    final session = auth.asData?.value;
    if (session?.mustChangePassword ?? false) return const ChangePasswordPage();
    final canEnter =
        session != null &&
        (!widget.admin ||
            const {'ADMIN', 'SUPER_ADMIN'}.contains(session.role));
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.brand),
        actions: [
          if (canEnter)
            IconButton(
              onPressed: _signingOut ? null : _signOut,
              icon: const Icon(Icons.logout),
              tooltip: tr(context, 'Sign out', 'تسجيل الخروج'),
            ),
          TextButton(
            onPressed: () => ref.read(localeProvider.notifier).toggle(),
            child: Text(tr(context, 'العربية', 'English')),
          ),
          IconButton(
            onPressed: () =>
                ref.read(themeProvider.notifier).toggle(theme.brightness),
            tooltip: tr(context, 'Switch color theme', 'تبديل المظهر'),
            icon: const Icon(Icons.contrast),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: auth.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 24,
                    vertical: 48,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: !canEnter
                        ? Column(
                            children: [
                              AuthNotice(
                                auth.hasError
                                    ? tr(
                                        context,
                                        'We couldn’t check your session.',
                                        'تعذّر التحقّق من جلستك.',
                                      )
                                    : tr(
                                        context,
                                        'You don’t have access to this workspace.',
                                        'ليس لديك إذن بالوصول إلى مساحة العمل هذه.',
                                      ),
                                error: true,
                              ),
                              if (auth.hasError)
                                FilledButton(
                                  onPressed: () => ref.invalidate(authProvider),
                                  child: Text(
                                    tr(context, 'Try again', 'حاول مجددًا'),
                                  ),
                                )
                              else
                                FilledButton(
                                  onPressed: () => context.go(
                                    session == null ? '/login' : '/app',
                                  ),
                                  child: Text(
                                    session == null
                                        ? tr(context, 'Sign in', 'تسجيل الدخول')
                                        : tr(
                                            context,
                                            'Go to workspace',
                                            'انتقل إلى مساحة العمل',
                                          ),
                                  ),
                                ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_signingOut) const LinearProgressIndicator(),
                              if (_signOutFailed)
                                AuthNotice(
                                  tr(
                                    context,
                                    'Could not sign out. Please try again.',
                                    'تعذّر تسجيل الخروج. حاول مجددًا.',
                                  ),
                                  error: true,
                                ),
                              Text(
                                widget.admin
                                    ? tr(context, 'Administration', 'الإدارة')
                                    : tr(
                                        context,
                                        'Your workspace',
                                        'مساحة عملك',
                                      ),
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 12),
                              AiRedactMask(
                                child: Text(
                                  tr(
                                    context,
                                    'Welcome, ${session.user.name}.',
                                    'مرحبًا، ${session.user.name}.',
                                  ),
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
    );
  }
}
