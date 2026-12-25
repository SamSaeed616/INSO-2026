import 'package:flutter/material.dart';
import 'public_data.dart';
import 'public_page_widgets.dart';

int yearlySavings(PublicRow plan) {
  final monthly = plan['priceMonthlyCents'] as int;
  final annual = plan['priceAnnualCents'] as int;
  if (monthly <= 0 || annual >= 12 * monthly) return 0;
  return ((12 * monthly - annual) * 100) ~/ (12 * monthly);
}

String planPrice(BuildContext context, PublicRow plan, bool annual) {
  final cents = plan[annual ? 'priceAnnualCents' : 'priceMonthlyCents'] as int;
  if (cents == 0) return local(context, 'Free', 'مجاني');
  final format = MaterialLocalizations.of(context).formatDecimal;
  final currency = plan['currency'] as String;
  final amount = format(cents ~/ 100);
  final formatted = cents % 100 == 0
      ? amount
      : '$amount${local(context, '.', '٫')}${cents.remainder(100).toString().padLeft(2, '0')}';
  return local(
    context,
    '$currency $formatted / ${annual ? 'year' : 'month'}',
    '$formatted $currency / ${annual ? 'سنة' : 'شهر'}',
  );
}

Iterable<String> planFeatures(BuildContext context, PublicRow plan) sync* {
  for (final row in (plan['features'] as List).cast<PublicRow>()) {
    final value = (row[local(context, 'en', 'ar')] as String).trim();
    final fallback = (row[local(context, 'ar', 'en')] as String).trim();
    if (value.isNotEmpty || fallback.isNotEmpty) {
      yield value.isNotEmpty ? value : fallback;
    }
  }
}

class PricingComparison extends StatelessWidget {
  const PricingComparison({
    super.key,
    required this.plans,
    required this.annual,
  });
  final List<PublicRow> plans;
  final bool annual;
  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    final features = [
      for (final plan in plans) planFeatures(context, plan).toSet(),
    ];
    final rows = {for (final items in features) ...items};
    return PagePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          SectionTitle(l('Compare plans', 'قارن الباقات')),
          LayoutBuilder(
            builder: (context, bounds) {
              final height = ((rows.length + 2) * 60.0 + 14).clamp(
                185.0,
                410.0,
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: bounds.maxWidth < 140.0 * (plans.length + 1)
                      ? 140.0 * (plans.length + 1)
                      : bounds.maxWidth,
                  height: height,
                  child: CustomScrollView(
                    primary: false,
                    slivers: [
                      PinnedHeaderSliver(
                        child: Material(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHigh,
                          child: _ComparisonRow(
                            header: true,
                            cells: [
                              l('Plan details', 'تفاصيل الباقة'),
                              for (final plan in plans)
                                translated(context, plan, 'name'),
                            ],
                          ),
                        ),
                      ),
                      SliverList.list(
                        children: [
                          _ComparisonRow(
                            cells: [
                              l('Price', 'السعر'),
                              for (final plan in plans)
                                planPrice(context, plan, annual),
                            ],
                          ),
                          for (final feature in rows)
                            _ComparisonRow(
                              cells: [
                                feature,
                                for (final items in features)
                                  items.contains(feature)
                                      ? l('Listed', 'مدرجة')
                                      : l('Not listed', 'غير مدرجة'),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({required this.cells, this.header = false});
  final List<String> cells;
  final bool header;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          for (final (index, cell) in cells.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Semantics(
                  header: header || index == 0,
                  child: Text(
                    cell,
                    style: header || index == 0
                        ? theme.textTheme.labelLarge
                        : theme.textTheme.bodyMedium,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class BillingDetails extends StatelessWidget {
  const BillingDetails({super.key});
  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        PagePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              SectionTitle(
                l('Access codes and coupons', 'رموز الوصول والقسائم'),
              ),
              Text(
                l(
                  'If your school, coach or organizer distributes access codes, ask them which plan and duration the code covers. Sign in to the account you want to use, then redeem the code in billing when redemption is available. A valid access code does not require a payment card.',
                  'إذا كانت مدرستك أو مدرّبك أو الجهة المنظّمة توزّع رموز وصول، فاسأل عن الباقة والمدة التي يغطيها الرمز. سجّل الدخول إلى الحساب الذي تريد استخدامه واستبدل الرمز من قسم الفوترة عند إتاحة الاستبدال. لا يتطلب رمز الوصول الصالح بطاقة دفع.',
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  pageLink(context, '/login', 'Sign in', 'تسجيل الدخول'),
                  pageLink(
                    context,
                    '/support',
                    'Get help with a code',
                    'المساعدة بشأن رمز',
                  ),
                ],
              ),
            ],
          ),
        ),
        SectionTitle(l('Billing questions', 'أسئلة الفوترة')),
        PagePanel(
          child: Column(
            children: [
              ExpansionTile(
                title: Text(
                  l(
                    'How are annual savings calculated?',
                    'كيف يُحسب التوفير السنوي؟',
                  ),
                ),
                childrenPadding: const EdgeInsetsDirectional.fromSTEB(
                  16,
                  0,
                  16,
                  16,
                ),
                children: [
                  Text(
                    l(
                      'We compare the published annual price with 12 monthly payments for the same plan. Savings are rounded down to the nearest whole percent.',
                      'نقارن السعر السنوي المنشور باثنتي عشرة دفعة شهرية للباقة نفسها. نقرّب نسبة التوفير نزولاً إلى أقرب عدد صحيح.',
                    ),
                  ),
                ],
              ),
              ExpansionTile(
                title: Text(
                  l(
                    'What if my access code does not work?',
                    'ماذا لو لم يعمل رمز الوصول؟',
                  ),
                ),
                childrenPadding: const EdgeInsetsDirectional.fromSTEB(
                  16,
                  0,
                  16,
                  16,
                ),
                children: [
                  Text(
                    l(
                      'Confirm the expiry date and eligibility with the issuer. If you still need help, open a Billing & Codes ticket without sharing your full unused code.',
                      'تحقق من تاريخ الانتهاء وشروط الأهلية مع الجهة المصدرة. إذا احتجت إلى مساعدة، افتح تذكرة من فئة الفوترة والرموز دون مشاركة رمزك غير المستخدم كاملاً.',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: pageLink(
            context,
            '/refund-policy',
            'Read the refund policy',
            'اقرأ سياسة الاسترداد',
          ),
        ),
      ],
    );
  }
}
