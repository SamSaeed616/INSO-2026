import 'package:flutter/material.dart';
import 'public_page_widgets.dart';

const supportCategories = <String, (String, String)>{
  'getting-started': ('Getting Started', 'البدء'),
  'virtual-lab': ('Virtual Lab', 'المختبر الافتراضي'),
  'ai-assistant': ('AI Assistant', 'مساعد الذكاء الاصطناعي'),
  'account-security': ('Account & Security', 'الحساب والأمان'),
  'billing-codes': ('Billing & Codes', 'الفوترة والرموز'),
  'technical': ('Technical', 'الدعم التقني'),
  'other': ('Other', 'أخرى'),
};

const _entries = <(String, String, String, String, String)>[
  (
    'getting-started',
    'Where should I start?',
    'من أين أبدأ؟',
    'Open the syllabus to see the topic hierarchy and published lesson and problem counts. If nothing is listed, content has not been published yet.',
    'افتح المنهج للاطلاع على تسلسل الموضوعات وأعداد الدروس والمسائل المنشورة. إذا كانت القائمة فارغة، فهذا يعني أن المحتوى لم ينشر بعد.',
  ),
  (
    'getting-started',
    'Can I study in Arabic or English?',
    'هل يمكنني الدراسة بالعربية أو الإنجليزية؟',
    'Use the language switcher to change the interface. If a published item has not been translated, the available language is shown.',
    'استخدم مبدل اللغة لتغيير الواجهة. إذا لم تترجم مادة منشورة، تظهر باللغة المتوفرة.',
  ),
  (
    'virtual-lab',
    'Do I need equipment for the lab preview?',
    'هل أحتاج إلى معدات لمعاينة المختبر؟',
    'No. The attenuation preview is a simulation you can explore on the home page. It does not generate measurements from physical equipment.',
    'لا. معاينة التوهين محاكاة يمكنك تجربتها في الصفحة الرئيسية، ولا تنتج قياسات من أجهزة حقيقية.',
  ),
  (
    'ai-assistant',
    'Should I share a screenshot with AI?',
    'هل أشارك لقطة شاشة مع الذكاء الاصطناعي؟',
    'Screen capture requires your explicit consent. Share only what the question needs, and remove private details before sending. Check important answers independently.',
    'يتطلب التقاط الشاشة موافقتك الصريحة. شارك فقط ما يحتاجه السؤال واحجب التفاصيل الخاصة قبل الإرسال. تحقق من الإجابات المهمة بصورة مستقلة.',
  ),
  (
    'account-security',
    'I forgot my password. What now?',
    'نسيت كلمة المرور، ماذا أفعل؟',
    'Use the password reset link on the sign-in page. If a message does not arrive, check spam and confirm that you entered your account email.',
    'استخدم رابط إعادة تعيين كلمة المرور في صفحة تسجيل الدخول. إذا لم تصلك رسالة، فتحقق من البريد غير المرغوب فيه ومن صحة عنوان حسابك.',
  ),
  (
    'billing-codes',
    'Can I use an access code without a card?',
    'هل يمكنني استخدام رمز وصول دون بطاقة؟',
    'A valid access code can grant access without a payment card. Ask the issuer about eligibility and expiration. Do not share your unused code in a ticket.',
    'يمكن لرمز وصول صالح أن يمنحك الوصول دون بطاقة دفع. اسأل الجهة المصدرة عن الأهلية وتاريخ الانتهاء. لا تشارك رمزك غير المستخدم ضمن تذكرة.',
  ),
  (
    'technical',
    'What should I include in a technical ticket?',
    'ماذا أذكر في تذكرة الدعم التقني؟',
    'Include the page, what you expected, what happened, and steps to repeat it. An optional PNG, JPEG or WebP screenshot must be under 5 MB. Hide personal information first.',
    'اذكر الصفحة وما توقعته وما حدث وخطوات تكراره. يمكن إرفاق لقطة PNG أو JPEG أو WebP بحجم أقل من 5 ميغابايت. احجب البيانات الشخصية أولا.',
  ),
  (
    'getting-started',
    'I am a beginner. Is this for me?',
    'انا مبتدئ. هل هذا مناسب لي؟',
    'Yes. Start with the syllabus map and the free trial, then move to full lessons when the ideas feel familiar. Every level has a next step.',
    'نعم. ابدأ بخريطة المنهج والتجربة المجانية، ثم انتقل الى الدروس الكاملة عندما تصبح الافكار مألوفة. لكل مستوى خطوة تالية.',
  ),
  (
    'getting-started',
    'What does the subscription unlock?',
    'ماذا يفتح الاشتراك؟',
    'Detailed explanations, the full document library, all five virtual labs, timed exam training, mistake review, and AI guidance.',
    'الشرح المفصل، ومكتبة المستندات الكاملة، والمختبرات الافتراضية الخمسة، وتدريب الامتحانات المؤقت، ومراجعة الاخطاء، والارشاد الذكي.',
  ),
  (
    'virtual-lab',
    'How is the virtual lab different from the home challenge?',
    'ما الفرق بين المختبر الافتراضي وتحدي الصفحة الرئيسية؟',
    'The challenge asks you to deduce an answer from data. The lab lets you run the experiment yourself, fit the model, and report uncertainty.',
    'التحدي يطلب منك استنتاج اجابة من البيانات. المختبر يتيح لك تنفيذ التجربة بنفسك ومطابقة النموذج وذكر عدم اليقين.',
  ),
  (
    'billing-codes',
    'Which plan should I choose?',
    'اي باقة اختار؟',
    'Pro Competitor covers serious preparation. All-Inclusive removes limits on AI guidance, documents, and support.',
    'المنافس المحترف يغطي التحضير الجاد. الشاملة تزيل حدود الارشاد الذكي والمستندات والدعم.',
  ),
];

String _searchKey(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[\u0640\u064b-\u065f\u0670]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .trim();

class SupportFaq extends StatefulWidget {
  const SupportFaq({super.key, this.searchable = false});
  final bool searchable;
  @override
  State<SupportFaq> createState() => _SupportFaqState();
}

class _SupportFaqState extends State<SupportFaq> {
  String? category;
  String query = '';

  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    final terms = _searchKey(
      query,
    ).split(RegExp(r'\s+')).where((term) => term.isNotEmpty);
    final entries = _entries.where((entry) {
      final (group, qEn, qAr, aEn, aAr) = entry;
      if (!widget.searchable) {
        return group == 'getting-started' ||
            group == 'virtual-lab' ||
            group == 'billing-codes';
      }
      if (category != null && group != category) return false;
      final (cEn, cAr) = supportCategories[group]!;
      final text = _searchKey('$qEn $qAr $aEn $aAr $cEn $cAr');
      return terms.every(text.contains);
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        SectionTitle(l('Frequently asked questions', 'الأسئلة الشائعة')),
        if (widget.searchable) ...[
          TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.search),
              labelText: l('Search questions', 'ابحث في الأسئلة'),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(l('All topics', 'كل الموضوعات')),
                selected: category == null,
                onSelected: (_) => setState(() => category = null),
              ),
              for (final MapEntry(key: key, value: (en, ar))
                  in supportCategories.entries)
                if (key != 'other')
                  ChoiceChip(
                    label: Text(l(en, ar)),
                    selected: category == key,
                    onSelected: (selected) =>
                        setState(() => category = selected ? key : null),
                  ),
            ],
          ),
        ],
        if (entries.isEmpty)
          PageNotice(
            icon: Icons.search_off_rounded,
            message: l(
              'No answers match your search. Try another term or send a support ticket.',
              'لا توجد إجابات تطابق بحثك. جرب عبارة أخرى أو أرسل تذكرة دعم.',
            ),
          )
        else
          PagePanel(
            child: Column(
              children: [
                for (final entry in entries)
                  ExpansionTile(
                    key: ValueKey(entry.$2),
                    title: Text(l(entry.$2, entry.$3)),
                    expandedAlignment: AlignmentDirectional.centerStart.resolve(
                      Directionality.of(context),
                    ),
                    childrenPadding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      0,
                      16,
                      16,
                    ),
                    children: [Text(l(entry.$4, entry.$5))],
                  ),
              ],
            ),
          ),
        if (!widget.searchable)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: pageLink(
              context,
              '/support',
              'Visit the help center',
              'زر مركز المساعدة',
            ),
          ),
      ],
    );
  }
}
