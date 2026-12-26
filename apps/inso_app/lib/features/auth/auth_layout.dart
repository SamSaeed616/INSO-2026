import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/locale.dart';

class AuthLayout extends ConsumerWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.description,
    required this.child,
  });
  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: TextButton.icon(
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.science_outlined),
          label: const Text(AppConfig.brand),
        ),
        actions: [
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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final split = viewport.maxWidth >= 840;
            final panel = Container(
              constraints: const BoxConstraints(maxWidth: 496),
              padding: EdgeInsets.all(split ? 36 : 24),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: palette.outlineVariant),
              ),
              child: Theme(
                data: theme.copyWith(
                  inputDecorationTheme: InputDecorationThemeData(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    errorMaxLines: 3,
                    helperMaxLines: 2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      tr(context, 'ACCOUNT ACCESS', 'الوصول إلى الحساب'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.primary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.headlineMedium),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 28),
                    child,
                  ],
                ),
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: split ? 32 : 16,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, viewport.maxHeight - 48),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: split
                        ? Row(
                            children: [
                              const Expanded(child: _OrbitPanel()),
                              const SizedBox(width: 32),
                              Expanded(child: Center(child: panel)),
                            ],
                          )
                        : panel,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AuthNotice extends StatelessWidget {
  const AuthNotice(
    this.message, {
    super.key,
    this.error = false,
    this.live = true,
  });
  final String message;
  final bool error;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: live,
      child: Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: error ? palette.errorContainer : palette.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error ? Icons.info_outline : Icons.check_circle_outline,
              size: 20,
              color: error
                  ? palette.onErrorContainer
                  : palette.onSecondaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: error
                      ? palette.onErrorContainer
                      : palette.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrbitPanel extends StatefulWidget {
  const _OrbitPanel();

  @override
  State<_OrbitPanel> createState() => _OrbitPanelState();
}

class _OrbitPanelState extends State<_OrbitPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 28),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff0b1220), Color(0xff101a2e), Color(0xff171426)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                context,
                'INSO FORGE / NUCLEAR SCIENCE',
                'INSO FORGE / العلوم النووية',
              ),
              style: theme.textTheme.labelMedium?.copyWith(
                color: const Color(0xffc9d8ff),
                letterSpacing: 1,
              ),
            ),
            ExcludeSemantics(
              child: RepaintBoundary(
                child: SizedBox(
                  height: 248,
                  width: double.infinity,
                  child: CustomPaint(painter: _OrbitPainter(_clock)),
                ),
              ),
            ),
            Text(
              tr(
                context,
                'Train for the olympiad, one deliberate step at a time.',
                'استعدّ للأولمبياد، خطوة مدروسة بعد أخرى.',
              ),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              tr(
                context,
                'Lessons, virtual experiments, timed practice, and mistake review in Arabic and English — created by a bronze medalist at last year’s International Nuclear Science Olympiad.',
                'دروس وتجارب افتراضية وتدريب مؤقّت ومراجعة أخطاء بالعربية والإنجليزية — من إعداد حائز على برونزية أولمبياد العلوم النووية الدولي في العام الماضي.',
              ),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: const Color(0xffdae4ff),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              tr(
                context,
                'An independent preparation platform, not an official INSO programme.',
                'منصة تحضير مستقلة، وليست برنامجًا رسميًا تابعًا للأولمبياد.',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xffaebfe8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.clock) : super(repaint: clock);
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final midpoint = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) * .43;
    canvas.drawCircle(
      midpoint,
      radius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x77709cff), Color(0x002d56ff)],
        ).createShader(Rect.fromCircle(center: midpoint, radius: radius)),
    );
    canvas.save();
    canvas.translate(midpoint.dx, midpoint.dy);
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.rotate(i * math.pi / 3);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: radius * 2,
          height: radius * .7,
        ),
        Paint()
          ..color = const Color(0x99adc5ff)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      final angle = (clock.value + i / 3) * 2 * math.pi;
      final dot = Offset(
        math.cos(angle) * radius,
        math.sin(angle) * radius * .35,
      );
      canvas.drawCircle(
        dot,
        9,
        Paint()
          ..color = const Color(0x667acfff)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawCircle(dot, 4, Paint()..color = const Color(0xffc1e9ff));
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, 7, Paint()..color = Colors.white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      clock != oldDelegate.clock;
}
