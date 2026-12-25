import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'public_data.dart';
import 'public_faq.dart';
import 'public_page_widgets.dart';
import 'public_ticket.dart';

export 'public_faq.dart' show SupportFaq;

class SupportPage extends ConsumerWidget {
  const SupportPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String l(String en, String ar) => local(context, en, ar);
    return MarketingPage(
      label: l('HELP CENTER', 'مركز المساعدة'),
      title: l('How can we help?', 'كيف يمكننا مساعدتك؟'),
      subtitle: l(
        'Find an answer, check the live system status, or send us a support ticket.',
        'اعثر على إجابة، أو تحقّق من حالة النظام، أو أرسل إلينا تذكرة دعم.',
      ),
      children: [
        const SupportFaq(searchable: true),
        SectionTitle(l('System status', 'حالة النظام')),
        ref
            .watch(publicHealth)
            .when(
              skipLoadingOnRefresh: false,
              loading: () => pageLoading(context),
              error: (_, _) => PageNotice(
                icon: Icons.cloud_off_outlined,
                message: l(
                  'Unable to reach the health endpoint.',
                  'تعذّر الاتصال بخدمة التحقق من الحالة.',
                ),
                retry: () => ref.invalidate(publicHealth),
              ),
              data: (health) => _HealthStatus(
                health: health,
                refresh: () => ref.invalidate(publicHealth),
              ),
            ),
        SectionTitle(l('Send a support ticket', 'أرسل تذكرة دعم')),
        const SupportTicketForm(),
      ],
    );
  }
}

class _HealthStatus extends StatelessWidget {
  const _HealthStatus({required this.health, required this.refresh});
  final PublicRow health;
  final VoidCallback refresh;
  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    final database = health['database'] == true;
    final storage = health['storage'] as Map<String, dynamic>?;
    final ai = health['ai'] as Map<String, dynamic>?;
    final latency = health['latencyMs'] as int?;
    Widget status(String name, String state, IconData icon) => Row(
      spacing: 10,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20),
        Expanded(child: Text('$name: $state')),
      ],
    );
    return PagePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          status(
            l('Database', 'قاعدة البيانات'),
            database
                ? l('Reachable', 'متاحة')
                : l('Unreachable', 'يتعذّر الاتصال بها'),
            database ? Icons.check_circle_outline : Icons.error_outline,
          ),
          for (final (name, configured) in [
            (l('Storage', 'التخزين'), storage?['configured'] as bool?),
            (
              l('AI provider', 'مزوّد الذكاء الاصطناعي'),
              ai?['configured'] as bool?,
            ),
          ])
            status(
              name,
              switch (configured) {
                true => l('Configured', 'مهيّأ'),
                false => l('Not configured', 'غير مهيّأ'),
                null => l('Unknown', 'غير معروف'),
              },
              configured == true ? Icons.settings_outlined : Icons.info_outline,
            ),
          if (latency != null)
            Text(
              l(
                'Server probe: $latency ms',
                'زمن فحص الخادم: $latency ملّي ثانية',
              ),
            ),
          Text(
            l(
              'Storage and AI indicators report configuration, not availability.',
              'تعرض مؤشرات التخزين والذكاء الاصطناعي حالة التهيئة، لا حالة التوفر.',
            ),
          ),
          OutlinedButton.icon(
            onPressed: refresh,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l('Check again', 'تحقّق مجدداً')),
          ),
        ],
      ),
    );
  }
}
