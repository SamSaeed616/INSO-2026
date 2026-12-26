part of 'home.dart';

class _Curriculum extends StatelessWidget {
  const _Curriculum();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final topics = [
      (
        Icons.blur_circular_outlined,
        tr(context, 'Nuclear structure', 'بنية النواة'),
        tr(
          context,
          'Binding energy, stability, models',
          'طاقة الربط والاستقرار والنماذج',
        ),
      ),
      (
        Icons.waves_outlined,
        tr(context, 'Radioactivity', 'النشاط الإشعاعي'),
        tr(
          context,
          'Decay laws, half-life, activity',
          'قوانين الاضمحلال وعمر النصف والنشاط',
        ),
      ),
      (
        Icons.radar_outlined,
        tr(context, 'Radiation & matter', 'الإشعاع والمادة'),
        tr(context, 'Attenuation, shielding, dose', 'التوهين والتدريع والجرعة'),
      ),
      (
        Icons.sensors_outlined,
        tr(context, 'Detectors', 'الكاشفات'),
        tr(context, 'Counting, efficiency, spectra', 'العد والكفاءة والأطياف'),
      ),
      (
        Icons.hub_outlined,
        tr(context, 'Reactions & fission', 'التفاعلات والانشطار'),
        tr(
          context,
          'Cross-sections, chains, energy',
          'المقاطع العرضية والسلاسل والطاقة',
        ),
      ),
      (
        Icons.biotech_outlined,
        tr(context, 'Applications', 'التطبيقات'),
        tr(context, 'Medicine, dating, industry', 'الطب والتأريخ والصناعة'),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Text(
          tr(context, 'A map of the territory', 'خريطة الطريق العلمية'),
          style: t.textTheme.headlineMedium,
        ),
        Text(
          tr(
            context,
            'Six territories, one connected story. Every topic links the equation, the experiment, and the competition question.',
            'ست مناطق علمية وقصة واحدة مترابطة. كل موضوع يربط المعادلة بالتجربة وبسؤال المسابقة.',
          ),
          style: t.textTheme.bodyLarge,
        ),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth > 940
                ? 3
                : c.maxWidth > 600
                ? 2
                : 1;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (index, topic) in topics.indexed)
                  SizedBox(
                    width: (c.maxWidth - (columns - 1) * 12) / columns,
                    child: HoverLift(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.all(18),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 14,
                            children: [
                              CircleAvatar(
                                backgroundColor: t.colorScheme.primaryContainer,
                                foregroundColor:
                                    t.colorScheme.onPrimaryContainer,
                                child: Icon(topic.$1, size: 20),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 4,
                                  children: [
                                    Text(
                                      '${index + 1}. ${topic.$2}',
                                      style: t.textTheme.titleMedium,
                                    ),
                                    Text(topic.$3),
                                  ],
                                ),
                              ),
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

class _Method extends StatelessWidget {
  const _Method();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final steps = [
      (
        '01',
        tr(context, 'Learn the model', 'تعلم النموذج'),
        tr(
          context,
          'Short, bilingual explanations that start from the physics, not the formula sheet.',
          'شروح قصيرة بلغتين تبدأ من الفيزياء، لا من ورقة القوانين.',
        ),
      ),
      (
        '02',
        tr(context, 'Touch the experiment', 'المس التجربة'),
        tr(
          context,
          'Change variables in the virtual lab and watch the data argue back.',
          'غير المتغيرات في المختبر الافتراضي وراقب البيانات وهي ترد عليك.',
        ),
      ),
      (
        '03',
        tr(context, 'Solve under pressure', 'حل تحت الضغط'),
        tr(
          context,
          'Hint ladders first, then timed exam sets with real pacing.',
          'تدرج تلميحات أولا، ثم مجموعات امتحان مؤقتة بإيقاع حقيقي.',
        ),
      ),
      (
        '04',
        tr(context, 'Review the miss', 'راجع الخطأ'),
        tr(
          context,
          'Mistakes return on schedule until the reasoning is yours.',
          'تعود الأخطاء في موعدها حتى يصبح الاستدلال ملكك.',
        ),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Text(
          tr(
            context,
            'How preparation actually works here',
            'كيف يعمل التحضير هنا فعلا',
          ),
          style: t.textTheme.headlineMedium,
        ),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth > 940
                ? 4
                : c.maxWidth > 600
                ? 2
                : 1;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (number, title, body) in steps)
                  SizedBox(
                    width: (c.maxWidth - (columns - 1) * 12) / columns,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: [
                            t.colorScheme.primaryContainer.withValues(
                              alpha: .65,
                            ),
                            t.colorScheme.surface.withValues(alpha: .9),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: t.colorScheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 10,
                          children: [
                            Text(
                              number,
                              style: t.textTheme.headlineMedium?.copyWith(
                                color: t.colorScheme.primary,
                                fontFamily: 'Space Grotesk',
                              ),
                            ),
                            Text(title, style: t.textTheme.titleMedium),
                            Text(body),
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
