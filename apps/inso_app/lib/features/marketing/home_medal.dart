part of 'home.dart';

class _Medalist extends StatelessWidget {
  const _Medalist();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final points = [
      (
        Icons.route_outlined,
        tr(context, 'Experience, turned into a path', 'خبرة تحولت إلى مسار'),
        tr(
          context,
          'The order of topics, the traps worth practising, and the experimental habits that matter are shaped by first-hand competition experience.',
          'ترتيب المواضيع، والمزالق التي تستحق التدريب، والعادات التجريبية المهمة، كلها مستندة إلى خبرة مباشرة في المسابقة.',
        ),
      ),
      (
        Icons.psychology_outlined,
        tr(context, 'Reason before recall', 'الاستدلال قبل الحفظ'),
        tr(
          context,
          'You learn to model, estimate, check units, and defend an answer — the skills that still work when a question looks unfamiliar.',
          'تتعلم النمذجة والتقدير والتحقق من الوحدات والدفاع عن إجابتك — وهي مهارات تبقى نافعة حين يبدو السؤال غير مألوف.',
        ),
      ),
      (
        Icons.handshake_outlined,
        tr(context, 'Independent and transparent', 'مستقلة وشفافة'),
        tr(
          context,
          'INSO Forge is an independent preparation platform created to share that experience. It is not an official INSO programme, so you always know exactly what you are joining.',
          'INSO Forge منصة تحضير مستقلة أنشئت لمشاركة تلك الخبرة، وليست برنامجا رسميا تابعا للأولمبياد، لتعرف دائما وبوضوح ما الذي تنضم إليه.',
        ),
      ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            t.colorScheme.primaryContainer.withValues(alpha: .72),
            t.colorScheme.tertiaryContainer.withValues(alpha: .55),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: t.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 18,
          children: [
            Wrap(
              spacing: 14,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xffb45309),
                  foregroundColor: Colors.white,
                  child: const Icon(Icons.emoji_events, size: 30),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(
                          context,
                          'Created by a bronze medalist at last year’s International Nuclear Science Olympiad',
                          'من إعداد حائز على الميدالية البرونزية في أولمبياد العلوم النووية الدولي في العام الماضي',
                        ),
                        style: t.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr(
                          context,
                          'Not a pile of files. A preparation system built by someone who has sat the exam, felt the pressure, and knows where marks are won.',
                          'ليست كومة ملفات، بل نظام تحضير بناه من خاض الامتحان فعلا، وعرف ضغطه، ويدرك أين تنتزع العلامات.',
                        ),
                        style: t.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            LayoutBuilder(
              builder: (context, c) {
                final columns = c.maxWidth > 900
                    ? 3
                    : c.maxWidth > 580
                    ? 2
                    : 1;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final (icon, title, body) in points)
                      SizedBox(
                        width: (c.maxWidth - (columns - 1) * 12) / columns,
                        child: HoverLift(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 8,
                                children: [
                                  Icon(icon, color: t.colorScheme.primary),
                                  Text(title, style: t.textTheme.titleMedium),
                                  Text(body),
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
        ),
      ),
    );
  }
}

class _WhySubscribe extends StatelessWidget {
  const _WhySubscribe();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final reasons = [
      (
        Icons.menu_book_outlined,
        tr(context, 'Explanations, not summaries', 'شرح، لا ملخصات'),
        tr(
          context,
          'Detailed bilingual lessons that show why each step works.',
          'دروس مفصلة بلغتين تبين لماذا تنجح كل خطوة.',
        ),
      ),
      (
        Icons.science_outlined,
        tr(context, 'A lab before the real lab', 'مختبر قبل المختبر الحقيقي'),
        tr(
          context,
          'Five experiments with real fitting and uncertainty.',
          'خمس تجارب بمطابقة حقيقية وعدم يقين.',
        ),
      ),
      (
        Icons.timer_outlined,
        tr(context, 'Exam pressure, practised', 'ضغط الامتحان، متدرب عليه'),
        tr(
          context,
          'Timed sets with diagnostics on every miss.',
          'مجموعات مؤقتة مع تشخيص لكل خطأ.',
        ),
      ),
      (
        Icons.smart_toy_outlined,
        tr(context, 'AI guidance when stuck', 'إرشاد ذكي عند التعثر'),
        tr(
          context,
          'Socratic hints that make you think, not copy.',
          'تلميحات تجعلك تفكر، لا تنسخ.',
        ),
      ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            t.colorScheme.primaryContainer.withValues(alpha: .8),
            t.colorScheme.surface.withValues(alpha: .92),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: t.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Text(
              tr(context, 'Why students subscribe', 'لماذا يشترك الطلاب'),
              style: t.textTheme.titleLarge,
            ),
            for (final (icon, title, body) in reasons)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  CircleAvatar(
                    backgroundColor: t.colorScheme.surface,
                    foregroundColor: t.colorScheme.primary,
                    child: Icon(icon, size: 20),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(title, style: t.textTheme.titleSmall),
                        Text(body),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final items = <(IconData, String, String, String, String)>[
      (
        Icons.route_outlined,
        'A path, not a pile of PDFs',
        'مسار واضح، لا كومة ملفات',
        'You always know what to study next, in the order the olympiad builds on itself.',
        'تعرف دائماً ما الخطوة التالية، بالترتيب الذي يبني فيه الأولمبياد على نفسه.',
      ),
      (
        Icons.science_outlined,
        'Experiments before the real lab',
        'تجارب قبل المختبر الحقيقي',
        'Five virtual labs where you measure, fit, and defend your result with uncertainty.',
        'خمسة مختبرات افتراضية تقيس فيها وتطابق وتدافع عن نتيجتك مع عدم اليقين.',
      ),
      (
        Icons.timer_outlined,
        'Exam pressure, practised weekly',
        'ضغط الامتحان، تتدرب عليه أسبوعياً',
        'Timed sets scored like the real thing, so the clock stops being the enemy.',
        'مجموعات مؤقتة تصحح كالامتحان الحقيقي، حتى تتوقف الساعة عن كونها العدو.',
      ),
      (
        Icons.psychology_outlined,
        'Hints that teach, not answers',
        'تلميحات تعلم، لا أجوبة جاهزة',
        'Stuck? AI guidance asks the next right question until the idea clicks.',
        'علقت؟ الإرشاد الذكي يسألك السؤال الصحيح التالي حتى تتضح الفكرة.',
      ),
      (
        Icons.replay_circle_filled_outlined,
        'Mistakes that come back fixed',
        'أخطاء تعود إليك مصلحة',
        'Every error is scheduled for review until you solve it cold, without help.',
        'كل خطأ يجدول للمراجعة حتى تحله وحدك، دون مساعدة.',
      ),
      (
        Icons.emoji_events_outlined,
        'Built by a medalist, for gold',
        'بناها حائز على ميدالية، من أجل الذهب',
        'The training system of a 2025 INSO bronze medalist, aimed at your highest medal.',
        'نظام تدريب حائز على برونزية أولمبياد 2025، موجه نحو أعلى ميدالية لك.',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        Text(
          tr(
            context,
            'What you get when you create your account',
            'ماذا تحصل عليه عندما تنشئ حسابك',
          ),
          style: t.textTheme.headlineMedium,
        ),
        Text(
          tr(
            context,
            'Not promises on a poster. A working system: lessons that explain, labs that measure, exams that pressure, and review that repairs.',
            'ليست وعوداً على ملصق. نظام يعمل فعلاً: دروس تشرح، ومختبرات تقيس، وامتحانات تضغط، ومراجعة تصلح.',
          ),
          style: t.textTheme.bodyLarge?.copyWith(height: 1.65),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth >= 980
                ? 3
                : c.maxWidth >= 620
                ? 2
                : 1;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final item in items)
                  SizedBox(
                    width: (c.maxWidth - 16 * (columns - 1)) / columns,
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 12,
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: t.colorScheme.primaryContainer,
                              child: Icon(
                                item.$1,
                                color: t.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            Text(
                              tr(context, item.$2, item.$3),
                              style: t.textTheme.titleLarge,
                            ),
                            Text(
                              tr(context, item.$4, item.$5),
                              style: t.textTheme.bodyLarge?.copyWith(
                                height: 1.6,
                              ),
                            ),
                          ],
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
