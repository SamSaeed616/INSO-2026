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
            SectionHeader(tr(context, 'Platform overview', 'نظرة عامة على المنصة')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                MetricPill(tr(context, 'Users', 'المستخدمون'), '${summary['users']}'),
                MetricPill(tr(context, 'Published lessons', 'الدروس المنشورة'), '${count('lessons', 'published')}'),
                MetricPill(tr(context, 'Draft lessons', 'مسودات الدروس'), '${count('lessons', 'draft')}'),
                MetricPill(tr(context, 'Published problems', 'المسائل المنشورة'), '${count('problems', 'published')}'),
                MetricPill(tr(context, 'Draft problems', 'مسودات المسائل'), '${count('problems', 'draft')}'),
                MetricPill(tr(context, 'Open tickets', 'التذاكر المفتوحة'), '${summary['openTickets']}'),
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
            if (rows(summary['runs']).isEmpty) Text(tr(context, 'No runs', 'لا توجد عمليات')),
            for (final row in rows(summary['runs']))
              ListTile(
                title: Text(text(row, 'packId')),
                subtitle: Text(text(row, 'createdAt')),
                trailing: Text(text(row, 'status')),
                onTap: () => context.go('/admin/import'),
              ),
            SectionHeader(tr(context, 'Open tickets', 'التذاكر المفتوحة')),
            if (tickets.isEmpty) Text(tr(context, 'No open tickets', 'لا توجد تذاكر مفتوحة')),
            for (final ticket in tickets)
              ListTile(title: Text(text(ticket, 'subject')), subtitle: Text(text(ticket, 'trackingCode')), onTap: () => context.go('/admin/tickets')),
          ],
        );
      },
    );
  }
}
