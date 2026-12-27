import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        'Find an answer below, or send us a support ticket and we will reply.',
        'اعثر على إجابة أدناه، أو أرسل إلينا تذكرة دعم وسنرد عليك.',
      ),
      children: [
        const SupportFaq(searchable: true),
        SectionTitle(l('Send a support ticket', 'أرسل تذكرة دعم')),
        const SupportTicketForm(),
      ],
    );
  }
}
