import 'package:flutter/material.dart';

import '../../core/l10n/locale.dart';
import 'package:go_router/go_router.dart';

/// A 60-second inference challenge, deliberately different from the virtual
/// lab: here the student is given measured counts and must deduce the
/// half-life of an unknown isotope, then defend the answer.
class IsotopeChallenge extends StatefulWidget {
  const IsotopeChallenge({super.key});

  @override
  State<IsotopeChallenge> createState() => _IsotopeChallengeState();
}

class _IsotopeChallengeState extends State<IsotopeChallenge> {
  static const _datasets = [
    (halfLife: 10, counts: [800, 400, 200, 100]),
    (halfLife: 20, counts: [800, 565, 400, 283]),
    (halfLife: 40, counts: [800, 673, 565, 476]),
  ];
  static const _times = [0, 10, 20, 30];

  int _sample = 1;
  int? _answer;

  void _newSample() => setState(() {
    _sample = (_sample + 1) % _datasets.length;
    _answer = null;
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final data = _datasets[_sample];
    final correct = _answer == data.halfLife;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Row(
              spacing: 10,
              children: [
                CircleAvatar(
                  backgroundColor: t.colorScheme.tertiaryContainer,
                  foregroundColor: t.colorScheme.onTertiaryContainer,
                  child: const Icon(Icons.help_outline_rounded),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(context, 'Unknown isotope', 'نظير مجهول'),
                        style: t.textTheme.titleLarge,
                      ),
                      Text(
                        tr(
                          context,
                          'A detector counted this sample every 10 minutes. What is its half-life?',
                          'عد كاشف هذه العينة كل 10 دقائق. ما عمر النصف لها؟',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Measured counts as bars: the student reads the evidence.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 10,
                children: [
                  for (var i = 0; i < _times.length; i++)
                    Expanded(
                      child: Column(
                        spacing: 6,
                        children: [
                          Text(
                            '${data.counts[i]}',
                            style: t.textTheme.labelLarge?.copyWith(
                              fontFamily: 'JetBrains Mono',
                            ),
                          ),
                          AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 350),
                            height: 24 + data.counts[i] / 800 * 96,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  t.colorScheme.tertiary,
                                  t.colorScheme.primary,
                                ],
                              ),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(10),
                              ),
                            ),
                          ),
                          Text(
                            '${_times[i]} min',
                            style: t.textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in const [10, 20, 40])
                  ChoiceChip(
                    label: Text(tr(context, '$option min', '$option دقيقة')),
                    selected: _answer == option,
                    onSelected: (_) => setState(() => _answer = option),
                  ),
                TextButton.icon(
                  onPressed: _newSample,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(tr(context, 'New sample', 'عينة جديدة')),
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => context.go('/register'),
                  icon: const Icon(Icons.school_outlined),
                  label: Text(
                    tr(
                      context,
                      'New to half-life? Learn it step by step',
                      'جديد على عمر النصف؟ تعلمه خطوة خطوة',
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go('/register'),
                  icon: const Icon(Icons.emoji_events_outlined),
                  label: Text(
                    tr(
                      context,
                      'Already know it? Train for gold',
                      'تعرفه؟ تدرّب على الذهب',
                    ),
                  ),
                ),
              ],
            ),
            if (_answer != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  color:
                      (correct
                              ? t.colorScheme.primaryContainer
                              : t.colorScheme.errorContainer)
                          .withValues(alpha: .65),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      Icon(
                        correct
                            ? Icons.check_circle_rounded
                            : Icons.lightbulb_outline_rounded,
                      ),
                      Expanded(
                        child: Text(
                          correct
                              ? tr(
                                  context,
                                  'Exactly. The count fell from 800 to 400 in ${data.halfLife} minutes — that halving time is the half-life. In the full lab you fit the whole curve and quote its uncertainty.',
                                  'تماما. انخفض العد من 800 إلى 400 خلال ${data.halfLife} دقيقة، وزمن هذا الانخفاض إلى النصف هو عمر النصف. في المختبر الكامل تطابق المنحنى كله وتذكر عدم اليقين.',
                                )
                              : tr(
                                  context,
                                  'Look for the halving: when does the count first reach about 400? That time is the half-life.',
                                  'ابحث عن الانخفاض إلى النصف: متى يصل العد أول مرة إلى نحو 400؟ ذلك الزمن هو عمر النصف.',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
