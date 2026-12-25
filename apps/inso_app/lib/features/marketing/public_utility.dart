import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'public_page_widgets.dart';

enum LegalDocument { terms, privacy, refundPolicy }

class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.document});
  final LegalDocument document;
  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    final (title, sections) = switch (document) {
      LegalDocument.privacy => (
        l('Privacy policy', 'سياسة الخصوصية'),
        [
          (
            l('Account and support data', 'بيانات الحساب والدعم'),
            l(
              'We use your account and learning activity to provide the service. If you contact support, we use the information you submit to investigate and respond.',
              'نستخدم بيانات حسابك ونشاطك التعليمي لتقديم الخدمة. إذا تواصلت مع الدعم، نستخدم المعلومات التي ترسلها للتحقق من المشكلة والرد عليك.',
            ),
          ),
          (
            l('AI and screen capture', 'الذكاء الاصطناعي والتقاط الشاشة'),
            l(
              'Screen capture requires your explicit consent. Review any capture before sending it and redact names, messages, credentials and other sensitive details. Only share content you have permission to share. Submitted context may be processed by the configured AI provider.',
              'يتطلب التقاط الشاشة موافقتك الصريحة. راجع اللقطة قبل إرسالها واحجب الأسماء والرسائل وبيانات الاعتماد وغيرها من المعلومات الحساسة. لا تشارك سوى المحتوى الذي يُسمح لك بمشاركته. قد يعالج مزوّد الذكاء الاصطناعي المهيأ السياق الذي ترسله.',
            ),
          ),
          (
            l('Export or delete your data', 'تصدير بياناتك أو حذفها'),
            l(
              'Use the support form to request access, an export, or deletion. We may need to verify that you own the account before processing the request.',
              'استخدم نموذج الدعم لطلب الوصول إلى بياناتك أو تصديرها أو حذفها. قد نحتاج إلى التحقق من ملكيتك للحساب قبل معالجة الطلب.',
            ),
          ),
        ],
      ),
      LegalDocument.terms => (
        l('Terms of use', 'شروط الاستخدام'),
        [
          (
            l('Educational use', 'الاستخدام التعليمي'),
            l(
              'INSO Forge is a preparation platform, not a competition organizer or a guarantee of results. Virtual labs and AI guidance are learning aids, not instructions for real-world experiments.',
              'INSO Forge منصة للإعداد وليست جهة منظّمة للمسابقة ولا تضمن النتائج. المختبرات الافتراضية وإرشادات الذكاء الاصطناعي وسائل تعليمية وليست تعليمات لإجراء تجارب فعلية.',
            ),
          ),
          (
            l('Responsible access', 'الاستخدام المسؤول'),
            l(
              'Keep your account credentials private. Do not disrupt the service, misuse access codes or upload content you lack permission to share.',
              'حافظ على سرية بيانات اعتماد حسابك. لا تعطّل الخدمة ولا تسئ استخدام رموز الوصول ولا ترفع محتوى لا تملك إذناً بمشاركته.',
            ),
          ),
        ],
      ),
      LegalDocument.refundPolicy => (
        l('Refund policy', 'سياسة الاسترداد'),
        [
          (
            l('Before payment', 'قبل الدفع'),
            l(
              'Review the price, billing period and purchase terms shown by the seller. Preview tiers are not an offer to purchase.',
              'راجع السعر ودورة الفوترة وشروط الشراء التي يعرضها البائع. الباقات الاستعراضية ليست عرضاً للشراء.',
            ),
          ),
          (
            l('Request a review', 'طلب المراجعة'),
            l(
              'Contact the seller listed on your receipt. For a payment made through INSO Forge, use Billing & Codes in the support form and include the purchase date and receipt reference. Never include your full card number or an unused access code.',
              'تواصل مع البائع المذكور في إيصالك. إذا دفعت عبر INSO Forge، فاختر الفوترة والرموز في نموذج الدعم واذكر تاريخ الشراء ومرجع الإيصال. لا ترسل رقم بطاقتك الكامل أو رمز وصول غير مستخدم.',
            ),
          ),
          (
            l('Applicable rights', 'الحقوق المعمول بها'),
            l(
              'Any rights you have under applicable consumer-protection law still apply.',
              'تظل الحقوق المكفولة لك بموجب قوانين حماية المستهلك المعمول بها سارية.',
            ),
          ),
        ],
      ),
    };
    return MarketingPage(
      maxWidth: 760,
      label: l('LEGAL', 'قانوني'),
      title: title,
      subtitle: l(
        'Terms and policies for using INSO Forge.',
        'شروط وسياسات استخدام INSO Forge.',
      ),
      children: [
        for (final (heading, body) in sections)
          PagePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [SectionTitle(heading), Text(body)],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: pageLink(
            context,
            '/support',
            'Contact support',
            'تواصل مع الدعم',
          ),
        ),
      ],
    );
  }
}

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});
  @override
  Widget build(BuildContext context) => _UtilityPage(
    label: '404',
    icon: Icons.explore_outlined,
    title: local(context, 'Page not found', 'الصفحة غير موجودة'),
    subtitle: local(
      context,
      'This link might be out of date or the page may have moved.',
      'قد يكون الرابط قديماً أو ربما انتقلت الصفحة إلى عنوان آخر.',
    ),
  );
}

class MaintenancePage extends StatelessWidget {
  const MaintenancePage({super.key});
  @override
  Widget build(BuildContext context) => _UtilityPage(
    label: local(context, 'MAINTENANCE', 'صيانة'),
    icon: Icons.build_circle_outlined,
    title: local(
      context,
      'INSO Forge is under maintenance',
      'منصة INSO Forge قيد الصيانة',
    ),
    subtitle: local(
      context,
      'Some parts of the platform are temporarily unavailable. Please check back in a little while.',
      'بعض أجزاء المنصة غير متاحة مؤقتاً. يُرجى المحاولة بعد قليل.',
    ),
  );
}

class PublicErrorPage extends StatelessWidget {
  const PublicErrorPage({super.key});
  @override
  Widget build(BuildContext context) => _UtilityPage(
    label: local(context, 'ERROR', 'خطأ'),
    icon: Icons.error_outline,
    title: local(context, 'Something went wrong', 'حدث خطأ'),
    subtitle: local(
      context,
      'We could not open this page. Try returning home or contact support if the issue persists.',
      'تعذّر فتح هذه الصفحة. جرّب العودة إلى الرئيسية أو تواصل مع الدعم إذا استمرت المشكلة.',
    ),
  );
}

class _UtilityPage extends StatelessWidget {
  const _UtilityPage({
    required this.label,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final String label, title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => MarketingPage(
    maxWidth: 760,
    label: label,
    title: title,
    subtitle: subtitle,
    children: [
      PagePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: Text(
                    local(context, 'Back to home', 'العودة إلى الرئيسية'),
                  ),
                ),
                pageLink(
                  context,
                  '/support',
                  'Contact support',
                  'تواصل مع الدعم',
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}
