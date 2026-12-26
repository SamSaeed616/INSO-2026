part of 'home.dart';

final _experiment = NotifierProvider<_Experiment, bool>(_Experiment.new);

class _Experiment extends Notifier<bool> {
  @override
  bool build() => false;
  void choose(bool value) => state = value;
}

class _Blueprint extends ConsumerWidget {
  const _Blueprint();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_experiment);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(context, 'Exam preparation blueprint', 'خطة التحضير للامتحان'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          children: [
            ChoiceChip(
              label: Text(tr(context, '70% Theory', '٧٠٪ نظري')),
              selected: !selected,
              onSelected: (_) => ref.read(_experiment.notifier).choose(false),
            ),
            ChoiceChip(
              label: Text(tr(context, '30% Experimental', '٣٠٪ تجريبي')),
              selected: selected,
              onSelected: (_) => ref.read(_experiment.notifier).choose(true),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 240),
          child: Text(
            selected
                ? tr(
                    context,
                    'Design the measurement, control the variables, quantify uncertainty, plot honestly, and explain what the data can — and cannot — prove.',
                    'صمم القياس، واضبط المتغيرات، وكمم عدم اليقين، وارسم بصدق، واشرح ما تستطيع البيانات إثباته وما لا تستطيع.',
                  )
                : tr(
                    context,
                    'Build the physical model first, estimate the scale, check units and limits, then calculate with confidence.',
                    'ابن النموذج الفيزيائي أولا، وقدر مرتبة الحجم، وتحقق من الوحدات والحالات الحدية، ثم احسب بثقة.',
                  ),
            key: ValueKey(selected),
          ),
        ),
      ],
    );
  }
}

class _Comparison extends StatelessWidget {
  const _Comparison();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(
            context,
            'Structured prep vs. scattered PDFs',
            'التحضير المنظم مقارنة بملفات PDF المبعثرة',
          ),
          style: t.textTheme.headlineMedium,
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) => Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final (title, description) in [
                (
                  tr(context, 'Structured prep', 'التحضير المنظم'),
                  tr(
                    context,
                    'A topic map, bilingual explanations, virtual experiments, timed practice, and a review queue that remembers what you missed.',
                    'خريطة مواضيع، وشروح ثنائية اللغة، وتجارب افتراضية، وتدريب مؤقت، وقائمة مراجعة تتذكر ما أخطأت فيه.',
                  ),
                ),
                (
                  tr(context, 'Scattered PDFs', 'ملفات PDF المبعثرة'),
                  tr(
                    context,
                    'Useful references, but you must organise the sequence, invent the practice, track the mistakes, and guess whether you are ready.',
                    'مراجع مفيدة، لكن عليك تنظيم التسلسل، وابتكار التدريب، وتتبع الأخطاء، وتخمين ما إذا كنت جاهزا.',
                  ),
                ),
              ])
                SizedBox(
                  width: c.maxWidth < 550 ? c.maxWidth : (c.maxWidth - 12) / 2,
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: t.textTheme.titleMedium),
                          const SizedBox(height: 6),
                          Text(description),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

