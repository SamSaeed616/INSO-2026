import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import 'public_page_widgets.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    String l(String en, String ar) => local(context, en, ar);
    final pillars = [
      (
        Icons.question_answer_outlined,
        l('Socratic scaffolding', 'التدرج السقراطي'),
        l(
          'Work from a useful question to your own explanation rather than skipping to the answer.',
          'انطلق من سؤال مفيد إلى تفسيرك الخاص بدل القفز إلى الإجابة.',
        ),
      ),
      (
        Icons.science_outlined,
        l('Uncertainty first', 'عدم اليقين أولا'),
        l(
          'Treat uncertainty, units and assumptions as part of every experimental result.',
          'تعامل مع عدم اليقين والوحدات والفرضيات بوصفها جزءا من كل نتيجة تجريبية.',
        ),
      ),
      (
        Icons.psychology_outlined,
        l('Active recall', 'الاسترجاع النشط'),
        l(
          'Revisit mistakes and retrieve the reasoning before looking at your notes.',
          'عد إلى أخطائك واسترجع خطوات التفكير قبل النظر في ملاحظاتك.',
        ),
      ),
      (
        Icons.translate_rounded,
        l('Bilingual by design', 'ثنائية اللغة من الأساس'),
        l(
          'Read in Arabic or English while keeping mathematical notation clear in both directions.',
          'اقرأ بالعربية أو الإنجليزية مع وضوح الرموز الرياضية في كلا الاتجاهين.',
        ),
      ),
    ];
    return MarketingPage(
      label: l('ABOUT INSO FORGE', 'عن INSO Forge'),
      title: l(
        'Learn to reason like a nuclear scientist',
        'تعلم التفكير كعالم نووي',
      ),
      subtitle: l(
        'Olympiad preparation should build the habits of inquiry, measurement and explanation, not just recognition of familiar questions.',
        'الإعداد للأولمبياد يبني مهارات الاستقصاء والقياس والتفسير، لا مجرد التعرف إلى الأسئلة المألوفة.',
      ),
      children: [
        SectionTitle(
          l('Four pillars of our approach', 'الركائز الأربع لمنهجنا'),
        ),
        PageGrid(
          maxColumns: 2,
          children: [
            for (final (icon, title, body) in pillars)
              PagePanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Icon(icon, color: Theme.of(context).colorScheme.primary),
                    SectionTitle(title),
                    Text(body),
                  ],
                ),
              ),
          ],
        ),
        const _ExamWeights(),
        SectionTitle(
          l('Built from competition experience', 'بنيت من خبرة المسابقة'),
        ),
        PagePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                spacing: 12,
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xffb45309),
                    foregroundColor: Colors.white,
                    child: Icon(Icons.emoji_events),
                  ),
                  Expanded(
                    child: Text(
                      l(
                        'The platform’s author is a bronze medalist from last year’s International Nuclear Science Olympiad.',
                        'مؤلف المنصة حائز على الميدالية البرونزية في أولمبياد العلوم النووية الدولي في العام الماضي.',
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              Text(
                l(
                  'INSO Forge is an independent preparation platform created to pass that experience on. It is not an official INSO programme and is not presented as one; its promise is simpler and more personal — a clear path, honest practice, and feedback you can act on.',
                  'INSO Forge منصة تحضير مستقلة أنشئت لنقل تلك الخبرة إلى الطلاب. ليست برنامجا رسميا تابعا للأولمبياد ولا تقدم على أنها كذلك؛ وعدها أبسط وأكثر قربا: مسار واضح، وتدريب صادق، وملاحظات تستطيع البناء عليها.',
                ),
              ),
            ],
          ),
        ),
        SectionTitle(l('Platform roadmap', 'خارطة طريق المنصة')),
        PagePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              for (final (index, item) in AppConfig.roadmap.indexed)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    CircleAvatar(radius: 14, child: Text('${index + 1}')),
                    Expanded(child: Text(l(item.en, item.ar))),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExamWeights extends StatelessWidget {
  const _ExamWeights();
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xff191919) : const Color(0xffffffff);
    final theory = dark ? const Color(0xff338ced) : const Color(0xff257de0);
    final lab = dark ? const Color(0xffe76624) : const Color(0xfff47230);
    final items = [
      (theory, local(context, 'Theory', 'النظري'), 70),
      (lab, local(context, 'Experimental', 'التجريبي'), 30),
    ];
    return PagePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          SectionTitle(local(context, 'Exam blueprint', 'هيكل الاختبار')),
          DecoratedBox(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: ExcludeSemantics(
                child: CustomPaint(
                  size: const Size(double.infinity, 18),
                  painter: _WeightPainter(
                    theory,
                    lab,
                    Directionality.of(context),
                  ),
                ),
              ),
            ),
          ),
          for (final (color, name, weight) in items)
            Row(
              spacing: 10,
              children: [
                ExcludeSemantics(
                  child: Icon(Icons.square_rounded, size: 14, color: color),
                ),
                Expanded(child: Text(name)),
                Text(local(context, '$weight%', '$weight٪')),
              ],
            ),
        ],
      ),
    );
  }
}

class _WeightPainter extends CustomPainter {
  const _WeightPainter(this.theory, this.lab, this.direction);
  final Color theory, lab;
  final TextDirection direction;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 2) return;
    if (direction == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final split = (size.width - 2) * .7;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, split, size.height),
        const Radius.circular(4),
      ),
      Paint()..color = theory,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(split + 2, 0, size.width - split - 2, size.height),
        const Radius.circular(4),
      ),
      Paint()..color = lab,
    );
  }

  @override
  bool shouldRepaint(_WeightPainter oldDelegate) =>
      theory != oldDelegate.theory ||
      lab != oldDelegate.lab ||
      direction != oldDelegate.direction;
}
