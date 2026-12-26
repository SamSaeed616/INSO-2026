part of 'lab_intro.dart';

class _Apparatus extends StatelessWidget {
  const _Apparatus({required this.tab, required this.labels});
  final int tab;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          spacing: 8,
          children: [
            SizedBox(
              height: 150,
              child: CustomPaint(
                painter: _ApparatusPainter(
                  tab,
                  t.colorScheme.primary,
                  t.colorScheme.secondary,
                  t.colorScheme.tertiary,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                children: [
                  for (final label in labels)
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: t.textTheme.labelLarge,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApparatusPainter extends CustomPainter {
  const _ApparatusPainter(
    this.tab,
    this.primary,
    this.secondary,
    this.tertiary,
  );
  final int tab;
  final Color primary, secondary, tertiary;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * .52;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    // Bench
    canvas.drawLine(
      Offset(12, size.height - 18),
      Offset(size.width - 12, size.height - 18),
      stroke..color = primary.withValues(alpha: .35),
    );
    // Source
    final source = Offset(size.width * .16, y);
    canvas.drawCircle(
      source,
      24,
      Paint()..color = primary.withValues(alpha: .16),
    );
    canvas.drawCircle(source, 9, Paint()..color = primary);
    for (var i = 0; i < 3; i++) {
      final a = i * math.pi * 2 / 3 + .5;
      canvas.drawOval(
        Rect.fromCenter(center: source, width: 44, height: 18),
        stroke..color = primary.withValues(alpha: .75),
      );
      canvas.save();
      canvas.translate(source.dx, source.dy);
      canvas.rotate(a);
      canvas.restore();
    }
    // Beam
    for (final dy in [-18.0, 0.0, 18.0]) {
      canvas.drawLine(
        Offset(source.dx + 26, y + dy * .35),
        Offset(size.width * .82, y + dy),
        stroke
          ..color = secondary.withValues(alpha: dy == 0 ? .9 : .45)
          ..strokeWidth = dy == 0 ? 2.4 : 1.4,
      );
    }
    // Middle element varies by lab.
    final mid = Rect.fromCenter(
      center: Offset(size.width * .5, y),
      width: tab == 3 || tab == 4 ? 74 : 34,
      height: 92,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(mid, const Radius.circular(12)),
      Paint()..color = tertiary.withValues(alpha: .22),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(mid, const Radius.circular(12)),
      stroke
        ..color = tertiary
        ..strokeWidth = 2,
    );
    if (tab == 0) {
      for (var i = 1; i < 4; i++) {
        final x = mid.left + mid.width * i / 4;
        canvas.drawLine(
          Offset(x, mid.top + 8),
          Offset(x, mid.bottom - 8),
          stroke..color = tertiary.withValues(alpha: .6),
        );
      }
    } else if (tab == 2) {
      final path = Path()..moveTo(mid.left + 8, mid.top + 14);
      for (var i = 1; i <= 12; i++) {
        final x = mid.left + 8 + (mid.width - 16) * i / 12;
        path.lineTo(x, mid.bottom - 12 - 58 * math.exp(-i / 4));
      }
      canvas.drawPath(path, stroke..color = tertiary);
    }
    // Detector
    final detector = Rect.fromCenter(
      center: Offset(size.width * .86, y),
      width: 42,
      height: 104,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(detector, const Radius.circular(14)),
      Paint()..color = secondary.withValues(alpha: .18),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(detector, const Radius.circular(14)),
      stroke
        ..color = secondary
        ..strokeWidth = 2,
    );
    canvas.drawCircle(detector.center, 7, Paint()..color = secondary);
  }

  @override
  bool shouldRepaint(covariant _ApparatusPainter old) =>
      tab != old.tab || primary != old.primary || secondary != old.secondary;
}
