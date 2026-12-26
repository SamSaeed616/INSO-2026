import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/reveal.dart';
import 'public_page_widgets.dart';

class PreviewPlans extends StatefulWidget {
  const PreviewPlans({super.key});
  @override
  State<PreviewPlans> createState() => PreviewPlansState();
}

class PreviewPlansState extends State<PreviewPlans> {
  bool annual = true;

  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    final t = Theme.of(context);
    final plans = [
      (
        icon: Icons.explore_outlined,
        name: l('Free Trial', 'التجربة المجانية'),
        tagline: l(
          'A taste of the platform, with sample content only.',
          'تذوق المنصة بمحتوى نموذجي فقط.',
        ),
        monthly: 0,
        annual: 0,
        featured: false,
        cta: l('Start free', 'ابدأ مجانا'),
        features: [
          l('Sample lessons and problems', 'دروس ومسائل نموذجية'),
          l('Syllabus map', 'خريطة المنهج'),
          l('Arabic and English interface', 'واجهة بالعربية والإنجليزية'),
          l('No AI guidance or full documents', 'بدون إرشاد ذكي أو مستندات كاملة'),
        ],
      ),
      (
        icon: Icons.emoji_events_outlined,
        name: l('Pro Competitor', 'المنافس المحترف'),
        tagline: l(
          'The full preparation system for serious candidates.',
          'نظام التحضير الكامل للمرشحين الجادين.',
        ),
        monthly: 20,
        annual: 200,
        featured: true,
        cta: l('Create your account', 'أنشئ حسابك'),
        features: [
          l('Full bilingual lessons and problems', 'دروس ومسائل كاملة بلغتين'),
          l(
            'All five virtual labs with saved sessions',
            'المختبرات الافتراضية الخمسة مع حفظ الجلسات',
          ),
          l(
            'Hint ladders and worked reasoning',
            'تدرج تلميحات واستدلال مفصل',
          ),
          l(
            'Timed exam training and diagnostics',
            'تدريب امتحانات مؤقت وتشخيص',
          ),
          l(
            'Mistake review on a spaced schedule',
            'مراجعة أخطاء بجدولة متباعدة',
          ),
          l('Full lessons, documents, and AI guidance', 'دروس ومستندات كاملة وإرشاد ذكي'),
        ],
      ),
      (
        icon: Icons.groups_outlined,
        name: l('All-Inclusive', 'الشاملة'),
        tagline: l(
          'Everything in the platform, without limits.',
          'كل شيء في المنصة، بلا حدود.',
        ),
        monthly: 100,
        annual: 1000,
        featured: false,
        cta: l('Create your account', 'أنشئ حسابك'),
        features: [
          l('Everything in Pro Competitor', 'كل مزايا المنافس المحترف'),
          l('Unlimited AI guidance and vision', 'إرشاد ذكي وبصري بلا حدود'),
          l('Full document library and downloads', 'مكتبة مستندات كاملة وتنزيلات'),
          l('Personal diagnostics and priority support', 'تشخيص شخصي ودعم ذو أولوية'),
        ],
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l('Monthly', 'شهري'))),
                ButtonSegment(
                  value: true,
                  label: Text(l('Annual · 2 months free', 'سنوي · شهران مجانا')),
                ),
              ],
              selected: {annual},
              onSelectionChanged: (value) =>
                  setState(() => annual = value.single),
            ),
            Text(
              l(
                'Launch pricing preview — final checkout opens with published plans.',
                'معاينة أسعار الإطلاق — يفتح الدفع النهائي مع نشر الباقات.',
              ),
              style: t.textTheme.bodySmall,
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth > 940
                ? 3
                : c.maxWidth > 620
                ? 2
                : 1;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              crossAxisAlignment: WrapCrossAlignment.start,
              children: [
                for (final plan in plans)
                  SizedBox(
                    width: (c.maxWidth - (columns - 1) * 14) / columns,
                    child: HoverLift(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: plan.featured
                                ? [
                                    t.colorScheme.primaryContainer,
                                    t.colorScheme.tertiaryContainer.withValues(
                                      alpha: .75,
                                    ),
                                  ]
                                : [
                                    t.colorScheme.surface,
                                    t.colorScheme.surfaceContainerLow,
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: plan.featured
                                ? t.colorScheme.primary
                                : t.colorScheme.outlineVariant,
                            width: plan.featured ? 1.6 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: t.colorScheme.shadow.withValues(
                                alpha: plan.featured ? .18 : .07,
                              ),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 14,
                            children: [
                              Row(
                                spacing: 10,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: plan.featured
                                        ? t.colorScheme.primary
                                        : t.colorScheme.primaryContainer,
                                    foregroundColor: plan.featured
                                        ? t.colorScheme.onPrimary
                                        : t.colorScheme.onPrimaryContainer,
                                    child: Icon(plan.icon),
                                  ),
                                  Expanded(
                                    child: Text(
                                      plan.name,
                                      style: t.textTheme.titleLarge,
                                    ),
                                  ),
                                  if (plan.featured)
                                    Chip(
                                      label: Text(
                                        l('Most chosen', 'الأكثر اختيارا'),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                ],
                              ),
                              Text(plan.tagline, style: t.textTheme.bodyLarge),
                              AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 220),
                                child: Row(
                                  key: ValueKey(annual),
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  spacing: 6,
                                  children: [
                                    Text(
                                      (annual ? plan.annual : plan.monthly) == 0
                                          ? l('Free', 'مجاني')
                                          : '\$${annual ? plan.annual : plan.monthly}',
                                      style: t.textTheme.displaySmall?.copyWith(
                                        fontFamily:
                                            (annual
                                                    ? plan.annual
                                                    : plan.monthly) ==
                                                0
                                            ? null
                                            : 'Space Grotesk',
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if ((annual ? plan.annual : plan.monthly) >
                                        0)
                                      Padding(
                                        padding:
                                            const EdgeInsetsDirectional.only(
                                              bottom: 8,
                                            ),
                                        child: Text(
                                          annual
                                              ? l('/ year', '/ سنة')
                                              : l('/ month', '/ شهر'),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const Divider(),
                              for (final feature in plan.features)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 9,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 19,
                                      color: t.colorScheme.primary,
                                    ),
                                    Expanded(child: Text(feature)),
                                  ],
                                ),
                              SizedBox(
                                width: double.infinity,
                                child: plan.featured
                                    ? FilledButton(
                                        onPressed: () =>
                                            context.go('/register'),
                                        child: Text(plan.cta),
                                      )
                                    : OutlinedButton(
                                        onPressed: () => context.go(
                                          plan.monthly == 0
                                              ? '/register'
                                              : '/support',
                                        ),
                                        child: Text(plan.cta),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
