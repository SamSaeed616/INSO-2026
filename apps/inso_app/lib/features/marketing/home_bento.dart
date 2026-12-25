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
        tr(context, 'Virtual lab', 'المختبر الافتراضي'),
        Text(
          tr(
            context,
            'Change the absorber and compare simulated counts.',
            'غيّر المادّة الماصّة وقارن العدّات المحاكية.',
          ),
        ),
      ),
      (
        Icons.stairs_outlined,
        const Color(0xff2563eb),
        tr(context, 'Hint ladder · planned', 'تدرّج التلميحات · مخطّط'),
        Text(
          tr(
            context,
            'Start with a cue, then a method, then a worked explanation.',
            'ابدأ بإشارة، ثمّ طريقة، ثمّ شرح مفصّل.',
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
        tr(context, 'Mistake vault · planned', 'سجلّ الأخطاء · مخطّط'),
        Text(
          tr(
            context,
            'Revisit mistakes at spaced intervals rather than rereading everything.',
            'راجِع الأخطاء على فترات متباعدة بدل إعادة قراءة كلّ شيء.',
          ),
        ),
      ),
      (
        Icons.timer_outlined,
        const Color(0xffd97706),
        tr(context, 'Exam simulator · planned', 'محاكي الامتحان · مخطّط'),
        Text(
          tr(
            context,
            'Practice time management before the real exam.',
            'تدرّب على إدارة الوقت قبل الامتحان.',
          ),
        ),
      ),
      (
        Icons.auto_awesome_outlined,
        const Color(0xff6d28d9),
        tr(context, 'AI tutor · planned', 'المساعد الذكي · مخطّط'),
        Text(
          tr(
            context,
            'Optional Socratic guidance. Screen capture is not active on these pages.',
            'إرشاد سقراطي اختياري. التقاط الشاشة غير مفعّل في هذه الصفحات.',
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
            'A more deliberate way to prepare',
            'طريقة أكثر تنظيمًا للتحضير',
          ),
          style: t.textTheme.headlineMedium,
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
              ],
            );
          },
        ),
      ],
    );
  }
}
