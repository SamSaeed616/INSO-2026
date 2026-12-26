import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'public_data.dart';
import 'public_page_widgets.dart';
import 'public_pricing_details.dart';
import 'public_pricing_preview.dart';

class PricingPage extends ConsumerStatefulWidget {
  const PricingPage({super.key});
  @override
  ConsumerState<PricingPage> createState() => _PricingPageState();
}

class _PricingPageState extends ConsumerState<PricingPage> {
  bool annual = false;
  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    return MarketingPage(
      label: l('PLANS & ACCESS', 'الباقات والوصول'),
      title: l('Invest in the way you prepare', 'استثمر في طريقة استعدادك'),
      subtitle: l(
        'Start free, upgrade when the exam gets serious. Every plan keeps the bilingual lab and the medalist-built path at its centre.',
        'ابدأ مجانا، وارتق حين يصبح الامتحان جديا. كل باقة تبقي المختبر ثنائي اللغة والمسار الذي بناه الحائز على البرونزية في قلب التجربة.',
      ),
      children: [
        ref
            .watch(publicPlans)
            .when(
              loading: () => pageLoading(context),
              error: (_, _) => PageNotice(
                icon: Icons.cloud_off_outlined,
                message: l(
                  'Live pricing is unavailable. Preview tiers are not purchase offers.',
                  'الأسعار الفعلية غير متاحة. الباقات الاستعراضية ليست عروضا للشراء.',
                ),
                retry: () => ref.invalidate(publicPlans),
              ),
              data: (plans) => plans.isEmpty
                  ? const PreviewPlans()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 20,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: SegmentedButton<bool>(
                            segments: [
                              ButtonSegment(
                                value: false,
                                label: Text(l('Monthly', 'شهري')),
                              ),
                              ButtonSegment(
                                value: true,
                                label: Text(l('Annual', 'سنوي')),
                              ),
                            ],
                            selected: {annual},
                            onSelectionChanged: (value) =>
                                setState(() => annual = value.single),
                          ),
                        ),
                        _PlanGrid(plans: plans, annual: annual),
                        PricingComparison(plans: plans, annual: annual),
                      ],
                    ),
            ),
        const BillingDetails(),
      ],
    );
  }
}

class PricingTeaser extends ConsumerWidget {
  const PricingTeaser({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      SectionTitle(local(context, 'Plans & access', 'الباقات والوصول')),
      ref
          .watch(publicPlans)
          .when(
            loading: () => pageLoading(context),
            error: (_, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                PageNotice(
                  icon: Icons.cloud_off_outlined,
                  message: local(
                    context,
                    'Live pricing could not be loaded.',
                    'تعذر تحميل الأسعار الفعلية.',
                  ),
                  retry: () => ref.invalidate(publicPlans),
                ),
                const PreviewPlans(),
              ],
            ),
            data: (plans) => plans.isEmpty
                ? const PreviewPlans()
                : _PlanGrid(
                    plans: plans.take(3).toList(),
                    annual: false,
                    teaser: true,
                  ),
          ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: pageLink(
          context,
          '/pricing',
          'View pricing and access options',
          'عرض الأسعار وخيارات الوصول',
        ),
      ),
    ],
  );
}

class _PlanGrid extends StatelessWidget {
  const _PlanGrid({
    required this.plans,
    required this.annual,
    this.teaser = false,
  });
  final List<PublicRow> plans;
  final bool annual, teaser;
  @override
  Widget build(BuildContext context) => PageGrid(
    children: [
      for (final plan in plans)
        _PlanCard(plan: plan, annual: annual, teaser: teaser),
    ],
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.annual,
    required this.teaser,
  });
  final PublicRow plan;
  final bool annual, teaser;
  @override
  Widget build(BuildContext context) {
    final savings = yearlySavings(plan);
    final description = translated(context, plan, 'description');
    return PagePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          SectionTitle(translated(context, plan, 'name')),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            child: Text(
              planPrice(context, plan, annual),
              key: ValueKey(annual),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (annual && savings > 0)
            Text(
              local(
                context,
                'Save $savings% vs. monthly billing',
                'وفر $savings٪ مقارنة بالفوترة الشهرية',
              ),
            ),
          if (description.isNotEmpty) Text(description),
          if (!teaser)
            for (final feature in planFeatures(context, plan))
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  Expanded(child: Text(feature)),
                ],
              ),
        ],
      ),
    );
  }
}
