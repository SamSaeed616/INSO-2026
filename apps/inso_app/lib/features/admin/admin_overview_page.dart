import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/locale.dart';
import '../auth/auth_controller.dart';
import '../student_shared/student_widgets.dart';
import 'admin_api.dart';

final _overview = FutureProvider.autoDispose((ref) async {
  final api = ref.watch(adminApiProvider);
  return (await api.overview(), await api.list(AdminResource.tickets, {'status': 'OPEN', 'limit': 5}));
});

class AdminOverviewPage extends ConsumerWidget {
  const AdminOverviewPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider).asData?.value?.role == 'EDITOR') {
      return Center(
        child: FilledButton(onPressed: () => context.go('/admin/lessons'), child: Text(tr(context, 'Open content workbench', 'فتح محرر المحتوى'))),
      );
    }
    return AsyncStateView(
      value: ref.watch(_overview),
      retry: () => ref.invalidate(_overview),
      data: (data) {
        final (summary, tickets) = data;
        Object count(String group, String status) => rows(summary[group]).where((e) => e['status'] == status).firstOrNull?['value'] ?? 0;
        final usage = object(summary['usage']);
        return ListView(
          padding: const EdgeInsetsDirectional.all(20),
          children: [
            SectionHeader(
              tr(context, 'Platform overview', 'نظرة عامة على المنصة'),
              subtitle: tr(
                context,
                'Content, learners, support, and today’s AI usage at a glance. Select a metric to open its workspace.',
                'المحتوى والطلاب والدعم واستخدام الذكاء الاصطناعي اليوم في لمحة واحدة. اختر مؤشرًا لفتح مساحة عمله.',
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () => context.go('/admin/import'),
                  icon: const Icon(Icons.upload_file_rounded),
                  label: Text(tr(context, 'Import content', 'استيراد محتوى')),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go('/admin/lessons'),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: Text(tr(context, 'Review lessons', 'مراجعة الدروس')),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go('/admin/tickets'),
                  icon: const Icon(Icons.support_agent_outlined),
                  label: Text(tr(context, 'Open tickets', 'التذاكر المفتوحة')),
                ),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(_overview),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(tr(context, 'Refresh', 'تحديث')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                MetricPill(tr(context, 'Users', 'المستخدمون'), '${summary['users']}', icon: Icons.people_outline_rounded),
                MetricPill(tr(context, 'Published lessons', 'الدروس المنشورة'), '${count('lessons', 'published')}', icon: Icons.menu_book_outlined),
                MetricPill(tr(context, 'Draft lessons', 'مسودات الدروس'), '${count('lessons', 'draft')}', icon: Icons.drafts_outlined),
                MetricPill(tr(context, 'Published problems', 'المسائل المنشورة'), '${count('problems', 'published')}', icon: Icons.calculate_outlined),
                MetricPill(tr(context, 'Draft problems', 'مسودات المسائل'), '${count('problems', 'draft')}', icon: Icons.pending_actions_outlined),
                MetricPill(tr(context, 'Open tickets', 'التذاكر المفتوحة'), '${summary['openTickets']}', icon: Icons.support_agent_outlined),
              ],
            ),
            SectionHeader(tr(context, 'AI usage today (UTC)', 'استخدام الذكاء الاصطناعي اليوم (UTC)')),
            Wrap(
              spacing: 8,
              children: [
                for (final (key, en, ar) in const [
                  ('promptTokens', 'Input tokens', 'رموز الإدخال'),
                  ('completionTokens', 'Output tokens', 'رموز الإخراج'),
                  ('costUsdMilli', 'Estimated cost (mUSD)', 'التكلفة المقدّرة (أجزاء الألف من الدولار)'),
                ])
                  MetricPill(tr(context, en, ar), text(usage, key)),
              ],
            ),
            SectionHeader(tr(context, 'Recent imports', 'عمليات الاستيراد الأخيرة')),
            if (rows(summary['runs']).isEmpty)
              EmptyScienceState(
                title: tr(context, 'No import runs yet', 'لا توجد عمليات استيراد بعد'),
                detail: tr(context, 'Import a reviewed content pack when your files are ready.', 'استورد حزمة محتوى مراجعة عندما تصبح ملفاتك جاهزة.'),
                action: tr(context, 'Import content', 'استيراد محتوى'),
                onAction: () => context.go('/admin/import'),
              ),
            for (final row in rows(summary['runs']))
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(text(row, 'packId')),
                subtitle: Text(text(row, 'createdAt')),
                trailing: Chip(label: Text(text(row, 'status'))),
                onTap: () => context.go('/admin/import'),
              ),
            SectionHeader(tr(context, 'Open tickets', 'التذاكر المفتوحة')),
            if (tickets.isEmpty)
              EmptyScienceState(
                title: tr(context, 'Inbox clear', 'لا تذاكر مفتوحة'),
                detail: tr(context, 'New support requests will appear here.', 'ستظهر طلبات الدعم الجديدة هنا.'),
              ),
            for (final ticket in tickets)
              ListTile(leading: const Icon(Icons.support_agent_outlined), title: Text(text(ticket, 'subject')), subtitle: Text(text(ticket, 'trackingCode')), trailing: const Icon(Icons.arrow_forward_rounded), onTap: () => context.go('/admin/tickets')),
          ],
        );
      },
    );
  }
}
