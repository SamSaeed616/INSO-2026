import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../../core/widgets/reveal.dart';
import '../../core/widgets/science_background.dart';
import '../../core/widgets/smart_math_text.dart';
import 'hero_art.dart';
import 'hero_headline.dart';
import 'isotope_challenge.dart';
import 'mini_lab.dart';
import 'public_pages.dart';
import 'public_shell.dart';

part 'home_bento.dart';
part 'home_details.dart';
part 'home_medal.dart';
part 'home_journey.dart';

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
            vertical: 56,
            child: Column(
              spacing: 28,
              children: [
                const RotatingHeadline(),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Text(
                    tr(
                      context,
                      'INSO Forge is a bilingual preparation platform for the International Nuclear Science Olympiad: lessons that explain, a virtual lab you can touch, timed problems, and a review system that brings your mistakes back until they are fixed.',
                      'INSO Forge منصة تحضير ثنائية اللغة لأولمبياد العلوم النووية الدولي: دروس تشرح، ومختبر افتراضي تلمسه بيدك، ومسائل مؤقتة، ونظام مراجعة يعيد أخطاءك إليك حتى تصلحها.',
                    ),
                    textAlign: TextAlign.center,
                    style: t.textTheme.titleMedium?.copyWith(height: 1.65),
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    GradientAction(
                      label: tr(context, 'Start free', 'ابدأ مجانا'),
                      onPressed: () => context.go('/register'),
                    ),
                    OutlinedButton(
                      onPressed: () => context.go('/pricing'),
                      child: Text(tr(context, 'See plans', 'اطلع على الباقات')),
                    ),
                  ],
                ),
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth >= 900;
                    final why = _WhySubscribe();
                    return wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 20,
                            children: [
                              const Expanded(
                                flex: 3,
                                child: IsotopeChallenge(),
                              ),
                              Expanded(flex: 2, child: why),
                            ],
                          )
                        : Column(
                            spacing: 20,
                            children: [const IsotopeChallenge(), why],
                          );
                  },
                ),
              ],
            ),
          ),
        ),
        const _Contain(child: Reveal(child: _Benefits())),
        const _Contain(
          child: Reveal(child: SectionBand(child: _Curriculum())),
        ),
        const _Contain(child: Reveal(child: _Method())),
        const _Contain(child: Reveal(child: _Bento())),
        const _Contain(child: Reveal(child: _Medalist())),
        const _Contain(child: Reveal(child: _Blueprint())),
        _Contain(
          key: _lab,
          child: Reveal(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Text(
                  tr(
                    context,
                    'Inside the virtual lab',
                    'داخل المختبر الافتراضي',
                  ),
                  style: t.textTheme.headlineMedium,
                ),
                Text(
                  tr(
                    context,
                    'This is one of five experiments. You choose the material, set the thickness, collect counts, fit the model, and report the half-value layer with its uncertainty.',
                    'هذه واحدة من خمس تجارب. تختار المادة، وتضبط السماكة، وتجمع العدات، وتطابق النموذج، وتذكر سماكة النصف مع عدم اليقين.',
                  ),
                  style: t.textTheme.bodyLarge,
                ),
                const MiniLab(),
              ],
            ),
          ),
        ),
        const _Contain(
          child: Reveal(child: SectionBand(child: _Comparison())),
        ),
        const _Contain(child: Reveal(child: PricingTeaser())),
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
                        label: tr(context, 'Create an account', 'أنشئ حسابا'),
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
