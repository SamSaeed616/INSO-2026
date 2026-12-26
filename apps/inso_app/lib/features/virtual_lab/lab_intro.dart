import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../core/l10n/locale.dart';
import '../student_shared/student_widgets.dart';

part 'lab_apparatus.dart';

class LabIntro extends StatelessWidget {
  const LabIntro({super.key, required this.tab});
  final int tab;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final data = _copy(context, tab);
    return ForgeCard(
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 760;
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    avatar: const Icon(Icons.flag_outlined, size: 18),
                    label: Text(tr(context, 'Mission', 'المهمة')),
                  ),
                  Chip(
                    avatar: const Icon(Icons.functions, size: 18),
                    label: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Math.tex(
                        data.equation,
                        textStyle: t.textTheme.titleMedium,
                      ),
                    ),
                  ),
                ],
              ),
              Text(data.title, style: t.textTheme.headlineSmall),
              Text(data.mission, style: t.textTheme.bodyLarge),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final step in data.steps)
                    Chip(avatar: Icon(step.$1, size: 18), label: Text(step.$2)),
                ],
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: t.colorScheme.primaryContainer.withValues(alpha: .5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        color: t.colorScheme.primary,
                      ),
                      Expanded(child: Text(data.insight)),
                    ],
                  ),
                ),
              ),
            ],
          );
          final diagram = _Apparatus(tab: tab, labels: data.labels);
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 22,
                  children: [
                    Expanded(flex: 3, child: copy),
                    Expanded(flex: 2, child: diagram),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 18,
                  children: [copy, diagram],
                );
        },
      ),
    );
  }
}

typedef _LabCopy = ({
  String title,
  String mission,
  String equation,
  String insight,
  List<(IconData, String)> steps,
  List<String> labels,
});

_LabCopy _copy(BuildContext context, int tab) {
  final steps = [
    (Icons.psychology_outlined, tr(context, 'Predict', 'توقّع')),
    (
      Icons.tune_rounded,
      tr(context, 'Change one variable', 'غيّر متغيّرًا واحدًا'),
    ),
    (Icons.show_chart_rounded, tr(context, 'Fit and inspect', 'طابِق وافحص')),
    (Icons.fact_check_outlined, tr(context, 'Explain', 'فسّر')),
  ];
  return switch (tab) {
    0 => (
      title: tr(
        context,
        'How much material stops the beam?',
        'كم مادة تلزم لإيقاف الحزمة؟',
      ),
      mission: tr(
        context,
        'Send a narrow Cs-137 gamma beam through different absorbers. Watch the count rate fall, linearise it, and extract the half-value layer from your own simulated readings.',
        'مرّر حزمة غاما ضيّقة من Cs-137 عبر مواد ماصّة مختلفة. راقب انخفاض معدل العدّ، وحوّله إلى علاقة خطّية، واستخرج سُمك نصف القيمة من قراءاتك المحاكية.',
      ),
      equation: r'I = I_0 e^{-\mu x} + B',
      insight: tr(
        context,
        'A straight line after taking ln(I − B) is the evidence that the exponential model is doing real work — not just drawing a pretty curve.',
        'استقامة الخط بعد أخذ ln(I − B) هي الدليل على أن النموذج الأسي يفسّر البيانات فعلًا، لا أنه يرسم منحنى جميلًا فقط.',
      ),
      steps: steps,
      labels: [
        tr(context, 'Source', 'المصدر'),
        tr(context, 'Absorber', 'المادة الماصّة'),
        tr(context, 'Detector', 'الكاشف'),
      ],
    ),
    1 => (
      title: tr(
        context,
        'Why does distance change everything?',
        'لماذا تغيّر المسافة كل شيء؟',
      ),
      mission: tr(
        context,
        'Move the detector, tilt it, and open the collimator. Separate true inverse-square geometry from background and alignment effects.',
        'حرّك الكاشف وأمِله وافتح الموازاة. افصل هندسة التربيع العكسي الحقيقية عن أثر الخلفية والمحاذاة.',
      ),
      equation: r'I = \frac{A}{d^2} + B',
      insight: tr(
        context,
        'Doubling the distance quarters the geometric term. If your data refuse, look for background, angle, or transmission before blaming the law.',
        'مضاعفة المسافة تخفض الحد الهندسي إلى الربع. إن رفضت بياناتك ذلك، فابحث عن الخلفية أو الزاوية أو النفاذية قبل اتهام القانون.',
      ),
      steps: steps,
      labels: [
        tr(context, 'Source', 'المصدر'),
        tr(context, 'Collimator', 'الموازاة'),
        tr(context, 'Detector', 'الكاشف'),
      ],
    ),
    2 => (
      title: tr(
        context,
        'Can you read a half-life from noisy counts?',
        'هل تستطيع قراءة عمر النصف من عدّات صاخبة؟',
      ),
      mission: tr(
        context,
        'Follow a decaying source in time bins. Subtract background, linearise the decay, and see how counting statistics limit what you can claim.',
        'تتبّع مصدرًا مضمحلًا في فواصل زمنية. اطرح الخلفية، وحوّل الاضمحلال إلى خط مستقيم، ولاحظ كيف تحدّ إحصاءات العدّ مما تستطيع ادعاءه.',
      ),
      equation: r'N = N_0 e^{-\lambda t},\quad T_{1/2} = \frac{\ln 2}{\lambda}',
      insight: tr(
        context,
        'The half-life is a property of the nucleus, not of how many nuclei you started with. The intercept moves; the slope tells the story.',
        'عمر النصف خاصية للنّواة، لا لعدد النوى الذي بدأت به. يتغيّر التقاطع، أما الميل فيروي القصة.',
      ),
      steps: steps,
      labels: [
        tr(context, 'Sample', 'العينة'),
        tr(context, 'Clock', 'الزمن'),
        tr(context, 'Detector', 'الكاشف'),
      ],
    ),
    3 => (
      title: tr(
        context,
        'How certain is your result, really?',
        'ما مدى يقين نتيجتك فعلًا؟',
      ),
      mission: tr(
        context,
        'Enter a measurement model and propagate uncertainties term by term. Find which measurement deserves your next improvement.',
        'أدخل نموذج قياس وانشر عدم اليقين حدًا بعد حد. اكتشف أي قياس يستحق تحسينك التالي.',
      ),
      equation:
          r'\sigma_f^2 = \sum_i \left(\frac{\partial f}{\partial x_i}\right)^2 \sigma_i^2',
      insight: tr(
        context,
        'The largest variance contribution is your bottleneck. Improving every measurement a little is usually worse than fixing the dominant one.',
        'أكبر مساهمة في التباين هي عنق الزجاجة. تحسين كل القياسات قليلًا أسوأ غالبًا من إصلاح القياس المهيمن.',
      ),
      steps: steps,
      labels: [
        tr(context, 'Inputs', 'المدخلات'),
        tr(context, 'Model', 'النموذج'),
        tr(context, 'Result ± σ', 'النتيجة ± σ'),
      ],
    ),
    _ => (
      title: tr(
        context,
        'Units are physics, not decoration',
        'الوحدات فيزياء، ليست زخرفة',
      ),
      mission: tr(
        context,
        'Convert quantities cleanly, reverse the conversion to check yourself, and keep CODATA constants one search away.',
        'حوّل الكميات بنظافة، واعكس التحويل للتحقق من نفسك، واجعل ثوابت CODATA على بُعد بحث واحد.',
      ),
      equation: r'1\ \mathrm{eV} = 1.602\times10^{-19}\ \mathrm{J}',
      insight: tr(
        context,
        'A unit check catches whole families of mistakes before arithmetic begins. Treat it as the first line of every solution.',
        'فحص الوحدات يلتقط عائلات كاملة من الأخطاء قبل بدء الحساب. اجعله السطر الأول في كل حل.',
      ),
      steps: steps,
      labels: [
        tr(context, 'Value', 'القيمة'),
        tr(context, 'Convert', 'حوّل'),
        tr(context, 'Check', 'تحقّق'),
      ],
    ),
  };
}
