import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../auth/auth_controller.dart';
import '../student_shared/shell/command_palette.dart';
import '../student_shared/student_api.dart';
import '../student_shared/student_widgets.dart';

final activityProvider = FutureProvider.autoDispose<Json>(
  (ref) => ref.watch(studentApiProvider).analytics(),
);

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value?.user;
    final summary = ref.watch(summaryProvider);
    final activity = ref.watch(activityProvider);
    return StudentPage(
      route: '/app',
      title: tr(context, 'Student dashboard', 'لوحة الطالب'),
      children: [
        Container(
          padding: const EdgeInsetsDirectional.all(24),
          decoration: const BoxDecoration(
            gradient: forgeGradient,
            borderRadius: BorderRadiusDirectional.all(Radius.circular(20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  context,
                  'Welcome, ${user?.name ?? ''}',
                  'أهلًا، ${user?.name ?? ''}',
                ),
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(color: Colors.white),
              ),
              Text(
                tr(
                  context,
                  'Your nuclear science workspace',
                  'مساحة دراستك للعلوم النووية',
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  MetricPill(
                    tr(context, 'Study minutes', 'دقائق الدراسة'),
                    summary.asData?.value['studyMinutes']?.toString() ?? '—',
                  ),
                  MetricPill(tr(context, 'Streak', 'التتابع'), '—'),
                ],
              ),
            ],
          ),
        ),
        SectionHeader(
          tr(context, 'Virtual lab quick launch', 'تشغيل المختبرات'),
          subtitle: tr(
            context,
            'Interactive simulations · no course data required',
            'محاكاة تفاعلية · لا تتطلب بيانات دراسية',
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth >= 900
                ? 3
                : c.maxWidth >= 560
                ? 2
                : 1;
            const descriptions = [
              ('Shielding and half-value layer', 'التدريع وسماكة النصف'),
              ('Distance and background', 'المسافة والخلفية'),
              ('Decay curves and fitting', 'منحنيات الاضمحلال والمطابقة'),
              ('Error propagation', 'انتشار الخطأ'),
              ('Constants and conversions', 'الثوابت والتحويلات'),
            ];
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (var i = 0; i < 5; i++)
                  SizedBox(
                    width: (c.maxWidth - 16 * (columns - 1)) / columns,
                    child: ForgeCard(
                      onTap: () => context.go('/app/lab?tab=$i'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          LabGlyph(index: i),
                          LabBadge(i + 1),
                          Text(
                            labName(context, i),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            tr(context, descriptions[i].$1, descriptions[i].$2),
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text(
                            tr(context, 'Open experiment', 'افتح التجربة'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        SectionHeader(tr(context, 'Study indicators', 'مؤشرات الدراسة')),
        AsyncStateView(
          value: summary,
          retry: () => ref.invalidate(summaryProvider),
          data: (data) {
            final max = number(data['maxScore']);
            final ratio = max > 0
                ? (number(data['selfScore']) / max).clamp(0.0, 1.0).toDouble()
                : null;
            return ForgeCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      MetricPill(
                        tr(context, 'Completed lessons', 'الدروس المكتملة'),
                        '${number(data['completedLessons'])}',
                      ),
                      MetricPill(
                        tr(context, 'Due reviews', 'المراجعات المستحقة'),
                        '${number(data['dueReviews'])}',
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => context.go('/app/review'),
                    child: Text(tr(context, 'Open reviews', 'فتح المراجعات')),
                  ),
                  if (ratio != null) ...[
                    Text(
                      tr(
                        context,
                        'Self-assessed practice score',
                        'نتيجة التدريب بالتقييم الذاتي',
                      ),
                    ),
                    SizedBox(
                      height: 82,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 28,
                          sections: [
                            PieChartSectionData(
                              value: ratio * 100,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? const Color(0xff6699f6)
                                  : const Color(0xff2357c9),
                              radius: 10,
                              showTitle: false,
                            ),
                            PieChartSectionData(
                              value: (1 - ratio) * 100,
                              color: Theme.of(
                                context,
                              ).colorScheme.outlineVariant,
                              radius: 10,
                              showTitle: false,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      '${(ratio * 100).toStringAsFixed(1)}%',
                      style: tabular,
                    ),
                  ] else
                    Text(
                      tr(
                        context,
                        'No scored practice yet',
                        'لا توجد نتائج تدريب بعد',
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        SectionHeader(tr(context, 'Recent activity', 'النشاط الأخير')),
        AsyncStateView(
          value: activity,
          retry: () => ref.invalidate(activityProvider),
          data: (data) {
            final all = <({String date, String label})>[
              for (final row in rows(data['progress']))
                (
                  date: text(row, 'updatedAt'),
                  label: tr(context, 'Lesson progress', 'تقدّم الدرس'),
                ),
              for (final row in rows(data['attempts']))
                (
                  date: text(row, 'createdAt'),
                  label: tr(context, 'Problem attempt', 'محاولة حل'),
                ),
              for (final row in rows(data['exams']))
                (
                  date: text(row, 'submittedAt'),
                  label: tr(context, 'Exam submitted', 'اختبار مُسلّم'),
                ),
              for (final row in rows(data['events']))
                (
                  date: text(row, 'createdAt'),
                  label: tr(context, 'Study session', 'جلسة دراسة'),
                ),
            ]..sort((a, b) => b.date.compareTo(a.date));
            return all.isEmpty
                ? EmptyScienceState(
                    title: tr(context, 'No activity yet', 'لا يوجد نشاط بعد'),
                    action: tr(context, 'Explore labs', 'استكشف المختبرات'),
                    onAction: () => context.go('/app/lab'),
                  )
                : ForgeCard(
                    child: Column(
                      children: [
                        for (final item in all.take(5))
                          ListTile(
                            title: Text(item.label),
                            subtitle: Text(
                              item.date.split('T').first,
                              style: tabular,
                            ),
                          ),
                      ],
                    ),
                  );
          },
        ),
      ],
    );
  }
}
