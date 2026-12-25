import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../../core/widgets/smart_math_text.dart';
import 'hero_art.dart';
import 'mini_lab.dart';
import 'public_pages.dart';
import 'public_shell.dart';

part 'home_bento.dart';
part 'home_details.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.jumpToLab = false});
  final bool jumpToLab;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _lab = GlobalKey();
  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _lab.currentContext;
      if (target != null && mounted) {
        Scrollable.ensureVisible(
          target,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.jumpToLab) _jump();
  }

  @override
  void didUpdateWidget(HomePage old) {
    super.didUpdateWidget(old);
    if (widget.jumpToLab && !old.jumpToLab) _jump();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrbitalField(
          child: _Contain(
            vertical: 72,
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 900;
                final copy = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr(
                        context,
                        'NUCLEAR SCIENCE  /  COMPETITION PREPARATION',
                        'العلوم النووية  /  الاستعداد للمسابقة',
                      ),
                      style: t.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr(
                        context,
                        'Understand the theory.\nThink like an experimentalist.',
                        'افهم النظرية.\nوفكّر كباحث تجريبي.',
                      ),
                      style: wide
                          ? t.textTheme.displayMedium
                          : t.textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 16),
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: publicGradient.createShader,
                      child: Text(
                        tr(
                          context,
                          '70% Theory + 30% Experimental',
                          '٧٠٪ نظري + ٣٠٪ تجريبي',
                        ),
                        style: t.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr(
                        context,
                        'Explore the bilingual workspace and test how radiation changes as it passes through different materials.',
                        'استكشف المنصّة ثنائية اللغة وجرّب كيف يتغيّر الإشعاع عند مروره عبر مواد مختلفة.',
                      ),
                      style: t.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        GradientAction(
                          label: tr(context, 'Start free', 'ابدأ مجانًا'),
                          onPressed: () => context.go('/register'),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            if (widget.jumpToLab) {
                              _jump();
                            } else {
                              context.go('/#live-lab');
                            }
                          },
                          child: Text(
                            tr(
                              context,
                              'Try the virtual lab',
                              'جرّب المختبر الافتراضي',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
                return wide
                    ? Row(
                        children: [
                          Expanded(child: copy),
                          const SizedBox(width: 40),
                          const Expanded(child: MiniLab(compact: true)),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          copy,
                          const SizedBox(height: 28),
                          const MiniLab(compact: true),
                        ],
                      );
              },
            ),
          ),
        ),
        const _Contain(child: _Bento()),
        const _Contain(child: _Blueprint()),
        _Contain(key: _lab, child: const MiniLab()),
        const _Contain(child: _Comparison()),
        const _Contain(child: PricingTeaser()),
        _Contain(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(context, 'Frequently asked questions', 'أسئلة شائعة'),
                style: t.textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const SupportFaq(),
            ],
          ),
        ),
        _Contain(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: publicGradient,
              borderRadius: BorderRadiusDirectional.circular(22),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(3),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(30),
                  child: Wrap(
                    spacing: 26,
                    runSpacing: 16,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        tr(
                          context,
                          'Ready to prepare?',
                          'هل أنت مستعد للتحضير؟',
                        ),
                        style: t.textTheme.headlineMedium,
                      ),
                      GradientAction(
                        label: tr(context, 'Create an account', 'أنشئ حسابًا'),
                        onPressed: () => context.go('/register'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Contain extends StatelessWidget {
  const _Contain({super.key, required this.child, this.vertical = 40});
  final Widget child;
  final double vertical;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1200),
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: 24,
          vertical: vertical,
        ),
        child: child,
      ),
    ),
  );
}
