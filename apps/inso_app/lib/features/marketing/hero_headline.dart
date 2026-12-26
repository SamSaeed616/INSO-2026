import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/locale.dart';

/// Large centred headline that rotates through concrete promises, the way a
/// human would pitch the platform to a student standing in front of them.
class RotatingHeadline extends StatefulWidget {
  const RotatingHeadline({super.key});

  @override
  State<RotatingHeadline> createState() => _RotatingHeadlineState();
}

class _RotatingHeadlineState extends State<RotatingHeadline> {
  int _index = 0;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _timer = Timer.periodic(const Duration(milliseconds: 3600), (_) {
        if (mounted) setState(() => _index = (_index + 1) % 6);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final lines = [
      tr(
        context,
        'You will not face the exam alone.',
        'لن تواجه الامتحان وحدك.',
      ),
      tr(
        context,
        'Every equation, tied to an experiment.',
        'كل معادلة مربوطة بتجربة.',
      ),
      tr(
        context,
        'Your mistakes become your study plan.',
        'أخطاؤك تصبح خطة مذاكرتك.',
      ),
      tr(
        context,
        'Built by a medalist. Made for the next one.',
        'بناها حائز على ميدالية، لمن سيحمل التالية.',
      ),
      tr(
        context,
        'Train like the gold is already yours to lose.',
        'تدرّب كأن الذهب صار لك، وعليك أن تحافظ عليه.',
      ),
      tr(
        context,
        'One platform. Every skill the olympiad tests.',
        'منصة واحدة. كل مهارة يختبرها الأولمبياد.',
      ),
    ];
    return Column(
      spacing: 18,
      children: [
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 450),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .18),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: Text(
            lines[_index],
            key: ValueKey(_index),
            textAlign: TextAlign.center,
            style: t.textTheme.displayMedium?.copyWith(height: 1.3),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            for (var i = 0; i < lines.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: i == _index ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _index
                      ? t.colorScheme.primary
                      : t.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
