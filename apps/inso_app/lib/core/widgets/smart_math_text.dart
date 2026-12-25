import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

class SmartMathText extends StatelessWidget {
  const SmartMathText(this.text, {super.key});
  final String text;
  static final _math = RegExp(
    r'(?<!\\)\$\$([\s\S]+?)\$\$|(?<!\\)\$([^$\n]+?)\$',
  );

  @override
  Widget build(BuildContext context) {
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
