import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth.dart';
import 'ai_capture.dart';
import 'ai_context.dart';
import 'ai_controller.dart';
import 'ai_panel.dart';
import 'ai_widgets.dart';

class AiOverlay extends ConsumerStatefulWidget {
  const AiOverlay({
    super.key,
    required this.router,
    required this.child,
    required this.locale,
  });
  final GoRouter router;
  final Widget child;
  final Locale locale;

  @override
  ConsumerState<AiOverlay> createState() => _AiOverlayState();
}

class _AiOverlayState extends ConsumerState<AiOverlay> {
  final _wide = ValueNotifier(false);
  final _focus = FocusNode();
  final _noticeKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_sync);
    _sync();
  }

  @override
  void didUpdateWidget(AiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.router != widget.router) {
      oldWidget.router.routerDelegate.removeListener(_sync);
      widget.router.routerDelegate.addListener(_sync);
    }
    if (oldWidget.locale != widget.locale ||
        oldWidget.router != widget.router) {
      _sync();
    }
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_sync);
    _focus.dispose();
    _wide.dispose();
    super.dispose();
  }

  void _sync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = widget.router.routerDelegate.currentConfiguration.uri.path;
      final current = ref.read(aiContextProvider);
      final locale = widget.locale.languageCode;
      final role =
          ref.read(authProvider).valueOrNull?.role.toLowerCase() ?? 'public';
      if (route == current.route &&
          locale == current.locale &&
          role == current.roleMode) {
        return;
      }
      final next = route.isEmpty ? '/' : route;
      ref
          .read(aiContextProvider.notifier)
          .publish(
            AiScreenContext(route: next, locale: locale, roleMode: role),
          );
    });
  }

  void _toggle() {
    final open = ref.read(aiOpenProvider);
    ref.read(aiOpenProvider.notifier).state = !open;
    if (!open) ref.read(aiProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(authProvider).valueOrNull;
    final eligible = account != null && !account.mustChangePassword;
    final open = eligible && ref.watch(aiOpenProvider);
    ref.listen(authProvider.select((auth) => auth.valueOrNull?.user.id), (
      _,
      _,
    ) {
      ref.read(aiOpenProvider.notifier).state = false;
      _sync();
    });
    final media = MediaQuery.of(context);
    final size = media.size;
    final mobile = size.width < 640;
    final available = math.max(
      130.0,
      size.height -
          media.viewInsets.bottom -
          media.padding.top -
          media.padding.bottom,
    );
    final desiredHeight = mobile
        ? available * .88
        : _wide.value
        ? available * .84
        : math.min(620.0, available - 96);
    final bottom =
        media.viewInsets.bottom +
        media.padding.bottom +
        (open && mobile ? 0 : 24);
    final end = open && mobile ? 0.0 : 24.0;
    return CallbackShortcuts(
      bindings: {
        for (final useMeta in [false, true])
          SingleActivator(
            LogicalKeyboardKey.keyJ,
            control: !useMeta,
            meta: useMeta,
          ): () {
            if (eligible) _toggle();
          },
      },
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(key: aiCaptureBoundaryKey, child: widget.child),
            if (eligible)
              AnimatedPositionedDirectional(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                end: end,
                bottom: bottom,
                width: open
                    ? (mobile
                          ? size.width
                          : _wide.value
                          ? 560
                          : 400)
                    : 56,
                height: open ? math.max(130, desiredHeight) : 56,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  clipBehavior: open ? Clip.antiAlias : Clip.none,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(open ? 22 : 28),
                    boxShadow: open
                        ? [
                            BoxShadow(
                              color: Theme.of(
                                context,
                              ).colorScheme.shadow.withValues(alpha: .3),
                              blurRadius: 24,
                            ),
                          ]
                        : null,
                  ),
                  child: open
                      ? HeroControllerScope.none(
                          child: Navigator(
                            key: _noticeKey,
                            onGenerateRoute: (_) => PageRouteBuilder<void>(
                              pageBuilder: (context, _, _) => LayoutBuilder(
                                builder: (context, constraints) => Material(
                                  color: Theme.of(context).colorScheme.surface,
                                  child:
                                      constraints.maxHeight < 180 ||
                                          constraints.maxWidth < 240
                                      ? const SizedBox.shrink()
                                      : ValueListenableBuilder(
                                          valueListenable: _wide,
                                          builder: (context, wide, _) =>
                                              AiPanel(
                                                close: _toggle,
                                                expand: () {
                                                  setState(
                                                    () => _wide.value =
                                                        !_wide.value,
                                                  );
                                                },
                                                wide: wide,
                                              ),
                                        ),
                                ),
                              ),
                              transitionDuration: Duration.zero,
                            ),
                          ),
                        )
                      : Semantics(
                          button: true,
                          label: aiText(
                            context,
                            'Open AI assistant',
                            'فتح المساعد الذكي',
                          ),
                          child: GestureDetector(
                            onTap: _toggle,
                            child: const AiOrb(),
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
