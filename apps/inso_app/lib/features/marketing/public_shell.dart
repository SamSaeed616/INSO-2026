import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/locale.dart';
import '../../core/widgets/science_background.dart';
import 'public_data.dart';
import 'site_config.dart';

part 'public_footer.dart';

const publicGradient = LinearGradient(
  colors: [Color(0xff0057ff), Color(0xff06b6d4), Color(0xff6d28d9)],
);

class PublicShell extends ConsumerWidget {
  const PublicShell({super.key, required this.child, required this.path});
  final Widget child;
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final links = [
      ('/syllabus', tr(context, 'Syllabus', 'المنهج')),
      ('/#live-lab', tr(context, 'Virtual Lab', 'المختبر الافتراضي')),
      ('/pricing', tr(context, 'Pricing', 'الأسعار')),
      ('/about', tr(context, 'About', 'عن المنصة')),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 1150;
    final language = TextButton(
      onPressed: ref.read(localeProvider.notifier).toggle,
      child: Text(tr(context, 'AR', 'EN')),
    );
    final theme = IconButton(
      tooltip: tr(context, 'Switch appearance', 'تبديل المظهر'),
      onPressed: () => ref.read(themeProvider.notifier).toggle(t.brightness),
      icon: const Icon(Icons.contrast),
    );
    return Scaffold(
      endDrawer: wide
          ? null
          : Drawer(
              child: SafeArea(
                child: ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.all(16),
                      child: Row(
                        children: [
                          const OrbitalLogo(),
                          const SizedBox(width: 10),
                          Text(AppConfig.brand, style: t.textTheme.titleLarge),
                        ],
                      ),
                    ),
                    for (final (url, label) in [
                      ...links,
                      ('/login', tr(context, 'Log in', 'تسجيل الدخول')),
                      ('/register', tr(context, 'Get started', 'ابدأ الآن')),
                    ])
                      ListTile(
                        title: Text(label),
                        onTap: () {
                          Navigator.of(context).pop();
                          context.go(url);
                        },
                      ),
                  ],
                ),
              ),
            ),
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 12,
        backgroundColor: t.scaffoldBackgroundColor.withValues(alpha: .92),
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: const SizedBox.expand(),
          ),
        ),
        title: TextButton(
          onPressed: () => context.go('/'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const OrbitalLogo(),
              const SizedBox(width: 9),
              Text(
                AppConfig.brand,
                style: t.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (wide)
            for (final (url, label) in links)
              TextButton(
                onPressed: () => context.go(url),
                style: TextButton.styleFrom(
                  foregroundColor: path == url
                      ? t.colorScheme.primary
                      : t.colorScheme.onSurfaceVariant,
                  backgroundColor: path == url
                      ? t.colorScheme.primaryContainer.withValues(alpha: .55)
                      : null,
                ),
                child: Text(label),
              ),
          language,
          theme,
          if (wide) ...[
            TextButton(
              onPressed: () => context.go('/login'),
              child: Text(tr(context, 'Log in', 'تسجيل الدخول')),
            ),
            GradientAction(
              label: tr(context, 'Get started', 'ابدأ الآن'),
              onPressed: () => context.go('/register'),
            ),
            const SizedBox(width: 16),
          ] else
            Builder(
              builder: (drawerContext) => IconButton(
                tooltip: tr(context, 'Menu', 'القائمة'),
                onPressed: () => Scaffold.of(drawerContext).openEndDrawer(),
                icon: const Icon(Icons.menu),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Consumer(
            builder: (context, ref, _) {
              final c = ref.watch(siteConfigProvider).valueOrNull;
              final announcement = c?.announcement(context) ?? '';
              return announcement.isEmpty
                  ? const SizedBox.shrink()
                  : Material(
                      color: t.colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Center(
                          child: Text(
                            announcement,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    );
            },
          ),
          Expanded(
            child: ScienceBackdrop(
              child: SingleChildScrollView(
                key: ValueKey(path),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [child, const _PublicFooter()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OrbitalLogo extends StatelessWidget {
  const OrbitalLogo({super.key});
  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size.square(34), painter: _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = Paint()
      ..shader = publicGradient.createShader(Offset.zero & size)
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke;
    for (final a in [-.62, .62]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * .93,
          height: size.height * .42,
        ),
        p,
      );
      canvas.restore();
    }
    p.style = PaintingStyle.fill;
    canvas.drawCircle(c, 3.3, p);
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}

class GradientAction extends StatelessWidget {
  const GradientAction({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xff0044ce), Color(0xff006582), Color(0xff5920a9)],
      ),
      borderRadius: BorderRadiusDirectional.all(Radius.circular(60)),
    ),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        shadowColor: Colors.transparent,
      ),
      onPressed: onPressed,
      child: Text(label),
    ),
  );
}
