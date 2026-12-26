part of 'home.dart';

final _mathDemo = NotifierProvider<_MathDemo, bool>(_MathDemo.new);

class _MathDemo extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
}

class _Bento extends ConsumerWidget {
  const _Bento();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    final ar = ref.watch(_mathDemo);
    final cards = [
      (
        Icons.science_outlined,
        const Color(0xff0891b2),
        tr(context, 'Virtual experiments', 'تجارب افتراضية'),
        Text(
          tr(
            context,
            'Change one variable at a time, collect simulated readings, fit the model, and learn what the residuals are telling you.',
            'غير متغيرا واحدا في كل مرة، واجمع قراءات محاكية، وطابق النموذج، وتعلم ما تخبرك به البواقي.',
          ),
        ),
      ),
      (
        Icons.stairs_outlined,
        const Color(0xff2563eb),
        tr(context, 'Problems with a hint ladder', 'مسائل بتدرج تلميحات'),
        Text(
          tr(
            context,
            'Attempt first. Reveal a cue only when you need it, then compare your reasoning with a worked path.',
            'حاول أولا، واكشف تلميحا عند الحاجة فقط، ثم قارن استدلالك بمسار حل مفصل.',
          ),
        ),
      ),
      (
        Icons.functions,
        const Color(0xff7c3aed),
        tr(context, 'Bilingual math', 'رياضيات ثنائية اللغة'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Directionality(
              textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
              child: SmartMathText(
                ar
                    ? r'نظير اليورانيوم $^{235}_{92}\text{U}$.'
                    : r'Uranium isotope $^{235}_{92}\text{U}$.',
              ),
            ),
            TextButton(
              onPressed: ref.read(_mathDemo.notifier).toggle,
              child: Text(ar ? 'English' : 'العربية'),
            ),
          ],
        ),
      ),
      (
        Icons.history,
        const Color(0xff059669),
        tr(
          context,
          'Mistake review that sticks',
          'مراجعة أخطاء تثبت في الذاكرة',
        ),
        Text(
          tr(
            context,
            'Turn every slip into a scheduled second attempt, so weak points return before the exam does.',
            'حول كل هفوة إلى محاولة ثانية مجدولة، لتعود نقاط الضعف إليك قبل أن يعود الامتحان.',
          ),
        ),
      ),
      (
        Icons.timer_outlined,
        const Color(0xffd97706),
        tr(context, 'Timed exam training', 'تدريب امتحان مؤقت'),
        Text(
          tr(
            context,
            'Build pacing, stamina, and calm decision-making under realistic time pressure.',
            'ابن إيقاع الحل والقدرة على الاستمرار واتخاذ القرار بهدوء تحت ضغط زمني واقعي.',
          ),
        ),
      ),
      (
        Icons.auto_awesome_outlined,
        const Color(0xff6d28d9),
        tr(context, 'Guidance when you are stuck', 'إرشاد حين تتعثر'),
        Text(
          tr(
            context,
            'Optional Socratic guidance that asks the next useful question instead of handing you the final line.',
            'إرشاد سقراطي اختياري يطرح السؤال المفيد التالي بدل أن يسلمك السطر الأخير.',
          ),
        ),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(
            context,
            'Everything a serious candidate needs, in one place',
            'كل ما يحتاجه المرشح الجاد، في مكان واحد',
          ),
          style: t.textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Text(
            tr(
              context,
              'No scattered tabs, no guessing what to study next. Learn the idea, test it in the lab, solve under pressure, review the miss, and repeat with intent.',
              'لا تبويبات مبعثرة ولا حيرة فيما تدرسه بعد ذلك. تعلم الفكرة، واختبرها في المختبر، وحل تحت الضغط، وراجع الخطأ، ثم كرر بقصد واضح.',
            ),
            style: t.textTheme.bodyLarge,
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth > 940
                ? 3
                : box.maxWidth > 610
                ? 2
                : 1;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (icon, color, title, body) in cards)
                  SizedBox(
                    width: (box.maxWidth - (columns - 1) * 12) / columns,
                    child: HoverLift(
                      child: Card(
                        margin: EdgeInsets.zero,
                        color: Color.alphaBlend(
                          color.withValues(alpha: .08),
                          t.colorScheme.surface,
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(icon, color: t.colorScheme.primary),
                              const SizedBox(height: 10),
                              Text(title, style: t.textTheme.titleMedium),
                              const SizedBox(height: 6),
                              body,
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
    );
  }
}
