import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

class SmartMathText extends StatelessWidget {
  const SmartMathText(this.text, {super.key});
  final String text;
  static final _math = RegExp(
    r'(?<!\\)\$\$([\s\S]+?)\$\$|(?<!\\)\$([^$\n]+?)\$',
  );

  static final _callout = RegExp(
    r'^>\s*\[!(IDEA|TRAP|LAB|CHECK|GOLD|فكرة|فخ|مختبر|تحقق|ذهب)\]\s*',
  );

  @override
  Widget build(BuildContext context) {
    final match = _callout.firstMatch(text.trimLeft());
    if (match != null) {
      final kind = match[1]!;
      final t = Theme.of(context);
      final (icon, color) = switch (kind) {
        'TRAP' || 'فخ' => (Icons.warning_amber_rounded, t.colorScheme.error),
        'LAB' || 'مختبر' => (Icons.science_outlined, t.colorScheme.secondary),
        'CHECK' || 'تحقق' => (
          Icons.fact_check_outlined,
          t.colorScheme.tertiary,
        ),
        'GOLD' || 'ذهب' => (
          Icons.emoji_events_outlined,
          const Color(0xffb8860b),
        ),
        _ => (Icons.lightbulb_outline_rounded, t.colorScheme.primary),
      };
      return Container(
        margin: const EdgeInsetsDirectional.symmetric(vertical: 6),
        padding: const EdgeInsetsDirectional.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(16),
          border: BorderDirectional(
            start: BorderSide(color: color, width: 4),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(icon, color: color),
            Expanded(child: SmartMathText(text.trimLeft().substring(match.end))),
          ],
        ),
      );
    }
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final span in _math.allMatches(text)) {
      if (offset < span.start) {
        spans.add(TextSpan(text: text.substring(offset, span.start)));
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Math.tex(
              span[1] ?? span[2]!,
              mathStyle: span[1] == null ? MathStyle.text : MathStyle.display,
              textScaleFactor: span[1] == null ? 1.25 : 1.45,
              onErrorFallback: (_) => Text(span[0]!),
            ),
          ),
        ),
      );
      offset = span.end;
    }
    if (offset < text.length) spans.add(TextSpan(text: text.substring(offset)));
    return Text.rich(TextSpan(children: spans));
  }
}
